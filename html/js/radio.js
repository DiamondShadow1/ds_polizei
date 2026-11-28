/* Handfunkgerät (TETRA-Bauform): FMS-Status über Zifferntasten, Kanalwahl, Notrufknopf */
const Radio = {
    st: { on: false, open: false, channel: 1, channelName: '', volume: 50, status: 6 },
    entry: null,          // Kanal-Direkteingabe nach "*"
    flashTimer: null,

    init() {
        const keys = document.getElementById('rKeys');
        const layout = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'];
        layout.forEach(k => {
            const b = h(`<button data-k="${k}"><b>${k}</b><small></small></button>`);
            b.onclick = () => this.key(k);
            keys.appendChild(b);
        });
        document.querySelectorAll('#radio [data-r]').forEach(b => b.onclick = () => this.nav(b.dataset.r));
        document.getElementById('rEmergency').onclick = () => this.send('status', { value: 0 });
        document.getElementById('rKnob').addEventListener('wheel', e => { e.preventDefault(); this.nav(e.deltaY < 0 ? 'ch+' : 'ch-'); }, { passive: false });
        const tick = () => { document.getElementById('lcdClock').textContent = new Date().toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' }); };
        tick();
        setInterval(tick, 1000);
    },

    labelKeys() {
        document.querySelectorAll('#rKeys button').forEach(b => {
            const k = b.dataset.k;
            const small = b.querySelector('small');
            if (k === '*') small.textContent = 'Kanal';
            else if (k === '#') small.textContent = 'OK';
            else if (S.fms[k]) small.textContent = S.fms[k].short;
            b.classList.toggle('cur', Number(k) === this.st.status && /\d/.test(k));
        });
    },

    send(action, extra = {}) { post('radio', { action, ...extra }); },

    key(k) {
        if (!this.st.on) return this.flash('AUS', 'Ein/Aus-Taste drücken', 1500);
        if (k === '*') { this.entry = ''; this.render(); return; }
        if (this.entry !== null) {
            if (k === '#') {
                const ch = Number(this.entry);
                this.entry = null;
                if (ch > 0) this.send('channel', { value: ch });
                this.render();
            } else if (/\d/.test(k) && this.entry.length < 3) { this.entry += k; this.render(); }
            return;
        }
        if (/\d/.test(k)) this.send('status', { value: Number(k) });
    },

    nav(a) {
        if (a === 'power') return this.send('power');
        if (a === 'close') return this.send('close');
        if (a === 'ch+') return this.send('channel', { delta: 1 });
        if (a === 'ch-') return this.send('channel', { delta: -1 });
        if (a === 'vol+') return this.send('volume', { delta: 10 });
        if (a === 'vol-') return this.send('volume', { delta: -10 });
    },

    flash(text, sub, ms = 2500) {
        const f = document.getElementById('lcdFlash');
        document.getElementById('lcdFlashText').textContent = text;
        document.getElementById('lcdFlashSub').textContent = sub || '';
        f.classList.remove('hidden');
        clearTimeout(this.flashTimer);
        this.flashTimer = setTimeout(() => f.classList.add('hidden'), ms);
        const hud = document.getElementById('radioHud');
        if (!this.st.open && this.st.on) { hud.classList.add('ping'); setTimeout(() => hud.classList.remove('ping'), ms); }
    },

    update(st) {
        const prevOpen = this.st.open;
        this.st = Object.assign(this.st, st);
        if (!st.open && prevOpen) this.entry = null;
        this.render();
    },

    render() {
        const st = this.st;
        document.getElementById('radio').classList.toggle('hidden', !st.open);
        document.getElementById('rLcd').classList.toggle('off', !st.on);
        const f = fmsInfo(st.status);
        document.getElementById('lcdCh').textContent = st.on ? (this.entry !== null ? (this.entry || '_') : st.channel) : '';
        document.getElementById('lcdName').textContent = st.on ? (this.entry !== null ? 'Kanal eingeben, # bestätigt' : st.channelName) : '';
        document.getElementById('lcdStatus').innerHTML = st.on ? (st.onDuty ? `<span class="lcd-fms">${esc(st.status)}</span>${esc(f.short)}${st.callsign ? `<span class="lcd-cs">${esc(st.callsign)}</span>` : ''}` : 'nicht angemeldet') : '';
        document.getElementById('lcdVol').innerHTML = st.on ? `<i class="fa-solid fa-volume-high"></i> ${Math.round(st.volume / 10)}` : '';
        this.labelKeys();

        const hud = document.getElementById('radioHud');
        hud.classList.toggle('hidden', !st.on || st.open);
        document.getElementById('hudCh').textContent = `${st.channel} ${st.channelName || ''}`;
        const hs = document.getElementById('hudStatus');
        hs.textContent = st.onDuty ? st.status : '';
        hs.style.background = st.onDuty ? f.color : 'transparent';
    },

    keydown(e) {
        if (!this.st.open) return false;
        if (e.target.matches && e.target.matches('input, textarea')) return false;
        if (/^[0-9]$/.test(e.key)) { this.key(e.key); return true; }
        if (e.key === '*' || e.key === 'Multiply') { this.key('*'); return true; }
        if (e.key === '#' || e.key === 'Enter') { this.key('#'); return true; }
        if (e.key === 'ArrowRight') { this.nav('ch+'); return true; }
        if (e.key === 'ArrowLeft') { this.nav('ch-'); return true; }
        if (e.key === 'ArrowUp') { this.nav('vol+'); return true; }
        if (e.key === 'ArrowDown') { this.nav('vol-'); return true; }
        if (e.key === 'Escape' || e.key === 'Backspace') {
            if (this.entry !== null) { this.entry = null; this.render(); } else this.nav('close');
            return true;
        }
        return false;
    },
};
