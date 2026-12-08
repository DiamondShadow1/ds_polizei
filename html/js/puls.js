/* Pulsmessgerät: Vitalmonitor mit EKG- und Pulswelle (außerhalb des MDT) */
const Pulse = {
    el: () => document.getElementById('pulseMon'),
    r: null, total: 45, left: 45, sound: true, raf: 0, audio: null,
    ecg: null, pleth: null, phase: 0, plPhase: 0, last: 0, hrShown: 0, nextAlarm: 0,

    build() {
        const el = this.el();
        el.innerHTML = `
            <div class="pm-head">
                <span class="pm-brand"><i class="fa-solid fa-heart-pulse"></i>VITALMONITOR</span>
                <span class="pm-state" data-st>MESSUNG</span>
                <span class="pm-time" data-time>0:45</span>
            </div>
            <div class="pm-row pm-ecg">
                <div class="pm-wave"><span class="pm-lead">II</span><canvas width="300" height="78"></canvas></div>
                <div class="pm-val"><span class="lbl">HF <i class="fa-solid fa-heart" data-heart></i></span><b data-hr>--</b><small>/min</small></div>
            </div>
            <div class="pm-row pm-pleth">
                <div class="pm-wave"><span class="pm-lead">Pleth</span><canvas width="300" height="58"></canvas></div>
                <div class="pm-val"><span class="lbl">SpO<sub>2</sub></span><b data-spo2>--</b><small>%</small></div>
            </div>
            <div class="pm-grid">
                <div class="pm-nibp"><span>NIBP <em>mmHg</em></span><b data-bp>--/--</b></div>
                <div class="pm-resp"><span>AF <em>/min</em></span><b data-rr>--</b></div>
                <div class="pm-temp"><span>Temp <em>°C</em></span><b data-temp>--</b></div>
            </div>
            <div class="pm-status"><div data-rhythm></div><div data-consc></div></div>
            <div class="pm-hints" data-hints></div>
            <div class="pm-keys"><span data-savekey><kbd>E</kbd>In Akte vermerken</span><span><kbd>⌫</kbd>Abnehmen</span></div>`;
        this.ecg = el.querySelector('.pm-ecg canvas').getContext('2d');
        this.pleth = el.querySelector('.pm-pleth canvas').getContext('2d');
        this.ecg.x = 0; this.pleth.x = 0; this.ecg.py = null; this.pleth.py = null;
    },

    message(d) {
        const el = this.el();
        if (d.show === false) return this.hide();
        if (d.show) {
            this.build();
            this.total = d.total || 45;
            this.sound = d.sound !== false;
            el.querySelector('[data-savekey]').classList.toggle('hidden', !d.canSave);
            el.classList.remove('hidden', 'out');
            this.phase = 0; this.plPhase = 0; this.last = performance.now(); this.hrShown = 0;
            cancelAnimationFrame(this.raf);
            this.raf = requestAnimationFrame(t => this.frame(t));
        }
        if (d.saved) {
            const k = el.querySelector('[data-savekey]');
            if (k) k.innerHTML = '<i class="fa-solid fa-check"></i>In der Akte vermerkt';
        }
        if (d.reading) this.set(d.reading);
    },

    hide() {
        const el = this.el();
        el.classList.add('out');
        cancelAnimationFrame(this.raf);
        setTimeout(() => el.classList.add('hidden'), 260);
        this.r = null;
    },

    set(r) {
        this.r = r;
        const el = this.el(), q = s => el.querySelector(s);
        const dead = r.hr === 0;
        q('[data-hr]').textContent = dead ? '0' : r.hr;
        q('[data-spo2]').textContent = dead ? '--' : r.spo2;
        q('[data-bp]').textContent = dead ? '--/--' : `${r.sys}/${r.dia}`;
        q('[data-rr]').textContent = dead ? '0' : r.rr;
        q('[data-temp]').textContent = (r.temp || 0).toFixed(1);
        q('[data-rhythm]').textContent = r.rhythm || '';
        q('[data-consc]').textContent = r.conscious || '';
        q('[data-hints]').innerHTML = (r.hints || []).map(t => `<div><i class="fa-solid fa-triangle-exclamation"></i>${esc(t)}</div>`).join('');
        const st = q('[data-st]');
        st.textContent = r.level === 'crit' ? 'ALARM' : (r.level === 'warn' ? 'WARNUNG' : 'MESSUNG');
        el.classList.toggle('crit', r.level === 'crit');
        el.classList.toggle('warn', r.level === 'warn');
        el.classList.toggle('dead', dead);
        this.left = r.left ?? this.left;
        this.drawTime();
    },

    drawTime() {
        const t = this.el().querySelector('[data-time]');
        if (t) t.textContent = `${Math.floor(this.left / 60)}:${String(Math.max(0, Math.floor(this.left % 60))).padStart(2, '0')}`;
    },

    // Synthetische EKG-Kurve (P, QRS, T) für eine Phase 0..1
    ecgAt(p) {
        const g = (c, w, a) => a * Math.exp(-((p - c) ** 2) / (2 * w * w));
        return g(0.14, 0.025, 0.13) + g(0.235, 0.007, -0.14) + g(0.26, 0.009, 1) + g(0.285, 0.009, -0.28) + g(0.48, 0.045, 0.3);
    },
    plethAt(p) {
        const rise = p < 0.28 ? Math.sin((p / 0.28) * Math.PI / 2) : 0;
        const fall = p >= 0.28 ? Math.exp(-(p - 0.28) * 3.2) * (1 + 0.16 * Math.exp(-((p - 0.55) ** 2) / 0.003)) : 0;
        return (p < 0.28 ? rise : fall);
    },

    beep(freq, dur, vol) {
        if (!this.sound) return;
        try {
            this.audio = this.audio || new (window.AudioContext || window.webkitAudioContext)();
            const a = this.audio, o = a.createOscillator(), g = a.createGain();
            o.type = 'sine'; o.frequency.value = freq;
            g.gain.setValueAtTime(vol, a.currentTime);
            g.gain.exponentialRampToValueAtTime(0.0001, a.currentTime + dur);
            o.connect(g); g.connect(a.destination);
            o.start(); o.stop(a.currentTime + dur + 0.02);
        } catch (e) { /* kein Ton */ }
    },

    trace(ctx, y, color, speed, dt) {
        const W = ctx.canvas.width, H = ctx.canvas.height;
        const nx = ctx.x + speed * dt;
        ctx.clearRect(ctx.x, 0, Math.min(16, W - ctx.x) + speed * dt, H);
        if (nx >= W) { ctx.clearRect(0, 0, 16, H); }
        ctx.strokeStyle = color; ctx.lineWidth = 2.2; ctx.lineJoin = 'round';
        ctx.shadowColor = color; ctx.shadowBlur = 8;
        ctx.beginPath();
        ctx.moveTo(ctx.x, ctx.py ?? y);
        ctx.lineTo(Math.min(nx, W), y);
        ctx.stroke();
        ctx.py = y;
        ctx.x = nx;
        if (ctx.x >= W) { ctx.x = 0; ctx.py = null; }
    },

    frame(t) {
        const dt = Math.min(0.05, (t - this.last) / 1000);
        this.last = t;
        const r = this.r;
        if (r) {
            const hr = r.hr || 0;
            this.hrShown += (hr - this.hrShown) * Math.min(1, dt * 2);
            const bps = this.hrShown / 60;
            const prev = this.phase;
            this.phase = hr > 0 ? (this.phase + dt * bps) % 1 : 0;
            if (hr > 0 && this.phase < prev) {   // neuer Herzschlag
                const heart = this.el().querySelector('[data-heart]');
                if (heart) { heart.classList.remove('beat'); void heart.offsetWidth; heart.classList.add('beat'); }
                this.beep(r.level === 'crit' ? 980 : 880, 0.07, 0.035);
            }
            this.plPhase = hr > 0 ? (this.phase + 0.78) % 1 : 0;
            const eh = this.ecg.canvas.height, ph = this.pleth.canvas.height;
            const noise = (Math.random() - 0.5) * 1.4;
            const ey = hr > 0 ? eh * 0.66 - this.ecgAt(this.phase) * eh * 0.56 + noise : eh * 0.62 + noise * 0.4;
            const amp = hr > 0 ? Math.max(0.25, Math.min(1, ((r.spo2 || 0) - 70) / 28)) : 0;
            const py = ph * 0.86 - this.plethAt(this.plPhase) * ph * 0.7 * amp + noise * 0.3;
            this.trace(this.ecg, ey, '#3dff8a', 120, dt);
            this.trace(this.pleth, py, '#39d7ff', 120, dt);
            if (hr === 0 && t > this.nextAlarm) { this.nextAlarm = t + 3500; this.beep(660, 1.1, 0.03); }
            this.left = Math.max(0, this.left - dt);
            if (Math.floor(this.left * 4) % 2 === 0) this.drawTime();
        }
        this.raf = requestAnimationFrame(n => this.frame(n));
    },
};
