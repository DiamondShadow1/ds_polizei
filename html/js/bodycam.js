/* Bodycam: Live-Übersicht, Aufnahmen abspielen, Live-Rahmen und Anzeige beim Beamten */
const BC = {
    live: null,
    liveTimer: null,

    // Schalter in der Taskleiste des MDT
    tray() {
        const b = document.getElementById('trayBodycam');
        if (!b) return;
        const d = S.bodycam || {};
        b.classList.toggle('hidden', d.enabled === false);
        b.classList.toggle('on', !!d.on);
        b.querySelector('span').textContent = d.on ? (d.recording ? 'REC' : 'Bodycam an') : 'Bodycam aus';
        b.title = d.on ? 'Bodycam ausschalten' : 'Bodycam einschalten';
    },

    message(d) {
        if (d.type === 'self') {
            S.bodycam = d;
            BC.tray();
            document.getElementById('bcSelf').classList.toggle('hidden', !d.on);
            document.getElementById('bcWatch').classList.toggle('hidden', !d.watched);
            document.querySelector('#bcSelf span').textContent = d.recording ? 'BODYCAM REC' : 'BODYCAM';
        } else if (d.type === 'list') {
            Bus.emit('bodycamList');
        } else if (d.type === 'liveStart') {
            this.live = d;
            document.getElementById('device').classList.add('hidden');
            document.getElementById('bcLive').classList.remove('hidden');
            document.getElementById('bcLiveWho').innerHTML = `${esc(d.callsign)}<small>${esc(d.name)}</small>`;
            clearInterval(this.liveTimer);
            const tick = () => {
                const t = new Date();
                document.getElementById('bcLiveTime').textContent = `${pad(t.getDate())}.${pad(t.getMonth() + 1)}.${t.getFullYear()}  ${pad(t.getHours())}:${pad(t.getMinutes())}:${pad(t.getSeconds())}`;
            };
            tick();
            this.liveTimer = setInterval(tick, 1000);
        } else if (d.type === 'liveEnd') {
            this.live = null;
            clearInterval(this.liveTimer);
            document.getElementById('bcLive').classList.add('hidden');
            if (S.open) document.getElementById('device').classList.remove('hidden');
        }
    },

    keydown(e) {
        if (!this.live) return false;
        if (e.key === 'Escape' || e.key === 'Backspace') post('bcLiveCtl', { action: 'stop' });
        else if (e.key === 'ArrowRight') post('bcLiveCtl', { action: 'next' });
        else if (e.key === 'ArrowLeft') post('bcLiveCtl', { action: 'prev' });
        return true;
    },
};

/* Bildspeicher fürs Abspielen */
const BCFrames = {
    cache: new Map(),
    async get(id, idx) {
        const key = id + ':' + idx;
        if (this.cache.has(key)) return this.cache.get(key);
        const p = post('bcFrame', { id, idx }).then(r => (r && r.data) || null);
        this.cache.set(key, p);
        while (this.cache.size > 60) this.cache.delete(this.cache.keys().next().value);
        return p;
    },
};

WM.register({
    id: 'bodycam', title: 'Bodycam', icon: 'fa-solid fa-video', color: '#c2263b', w: 1240, h: 800,
    render(body, win, args) {
        const cfg = (S.extra && S.extra.bodycam) || {};
        body.innerHTML = `<div class="col">
            <div class="tabs"><button class="tab on" data-t="live"><i class="fa-solid fa-tower-broadcast"></i> Live</button><button class="tab" data-t="rec"><i class="fa-solid fa-film"></i> Aufnahmen</button></div>
            <div class="split" data-pane="live"><div class="main" data-live></div></div>
            <div class="split hidden" data-pane="rec">
                <div class="side"><div class="side-head"><input class="inp" placeholder="Beamter, Rufname oder Aufnahme"><button class="btn" data-r title="Aktualisieren"><i class="fa-solid fa-rotate"></i></button></div><div class="list" data-list></div></div>
                <div class="main" data-player></div>
            </div>
        </div>`;
        const tabs = body.querySelectorAll('.tab');
        const show = t => {
            tabs.forEach(b => b.classList.toggle('on', b.dataset.t === t));
            body.querySelectorAll('[data-pane]').forEach(p => p.classList.toggle('hidden', p.dataset.pane !== t));
            if (t === 'rec') refreshList(); else refreshLive();
        };
        tabs.forEach(b => b.onclick = () => show(b.dataset.t));

        /* ---------- Live */
        const liveBox = body.querySelector('[data-live]');
        async function refreshLive() {
            const list = await api('bodycamActive', {}, true) || [];
            liveBox.innerHTML = `<h2 class="h">Aktive Bodycams</h2>
                <p class="lead" style="margin-bottom:16px">${cfg.canLive ? 'Klick auf eine Kamera, um live zuzusehen. Mit den Pfeiltasten wechselst du zwischen den Kameras, Esc beendet die Übertragung.' : 'Live zusehen kann nur die Leitstelle (am Leitstellen-PC) oder die Dienstgruppenleitung.'}</p>
                ${list.length ? '<div class="bc-live-grid"></div>' : '<div class="empty"><i class="fa-solid fa-video-slash"></i>Gerade trägt niemand eine eingeschaltete Bodycam.</div>'}
                ${!cfg.record ? '<div class="alertbar amber" style="margin-top:18px"><i class="fa-solid fa-circle-info"></i>Aufnahmen werden nicht gespeichert – dafür muss die Resource screenshot-basic laufen. Live-Zugriff funktioniert trotzdem.</div>' : ''}`;
            const grid = liveBox.querySelector('.bc-live-grid');
            list.forEach(u => {
                const c = h(`<button class="bc-live-card"><span class="live"><i></i>${u.recording ? 'LIVE + AUFNAHME' : 'LIVE'}</span><b>${esc(u.callsign)}</b><span class="lead">${esc(u.name)}</span><span class="row-sub">an seit ${fmtTime(u.since)} Uhr${u.status !== undefined && u.status !== null ? ', Status ' + u.status : ''}</span></button>`);
                c.disabled = !cfg.canLive || u.src === S.me.src;
                c.onclick = async () => {
                    const res = await post('bcLive', { src: u.src });
                    if (!res || !res.ok) toast('Bodycam', (res && res.error) || 'Live-Zugriff nicht möglich.', 'error');
                };
                grid.appendChild(c);
            });
        }
        win.on('bodycamList', () => { if (!body.querySelector('[data-pane="live"]').classList.contains('hidden')) refreshLive(); });

        /* ---------- Aufnahmen */
        const listBox = body.querySelector('[data-list]'), player = body.querySelector('[data-player]'), search = body.querySelector('.side-head input');
        let current = null, playTimer = null;
        const stopPlay = () => { clearTimeout(playTimer); playTimer = null; };
        win.cleanup.push(stopPlay);

        async function refreshList() {
            const rows = await api('bodycamList', { query: search.value.trim() }) || [];
            listBox.innerHTML = rows.length ? '' : '<div class="empty"><i class="fa-solid fa-film"></i>Noch keine Aufnahmen.</div>';
            rows.forEach(r => {
                const dur = (r.ende || now()) - r.start;
                const row = h(`<div class="row ${current && current.id === r.id ? 'sel' : ''}"><i class="fa-solid fa-video" style="color:${r.ende ? 'var(--ink-3)' : 'var(--red)'}"></i>
                    <div class="row-main"><div class="row-title">${esc(r.callsign || r.name)} – ${fmtDate(r.start)}</div><div class="row-sub">${esc(r.id)}, ${fmtDuration(dur)}, ${r.n || 0} Bilder</div></div>
                    ${r.shots ? `<span class="tag red"><i class="fa-solid fa-gun"></i>${r.shots}</span>` : ''}${!r.ende ? '<span class="tag red">läuft</span>' : ''}</div>`);
                row.onclick = () => { listBox.querySelectorAll('.row').forEach(x => x.classList.remove('sel')); row.classList.add('sel'); open(r.id); };
                listBox.appendChild(row);
            });
        }
        search.addEventListener('input', debounce(refreshList, 300));
        body.querySelector('[data-r]').onclick = refreshList;

        async function open(id) {
            stopPlay();
            const r = await api('bodycamGet', { id });
            if (!r) return;
            current = r;
            const n = r.frames.length;
            const dur = n ? r.frames[n - 1] : 0;
            player.innerHTML = `
                <h2 class="h">${esc(r.callsign || r.name)} <span class="lead" style="font-family:var(--font);font-size:15px;font-weight:500">${esc(r.id)}</span></h2>
                <div class="lead" style="margin-bottom:14px">${esc(r.name)}, ${fmtDate(r.start)}${r.live ? ', Aufnahme läuft noch' : ''}</div>
                <div class="bc-stage"><img alt=""><div class="bc-vignette"></div>
                    <div class="bc-osd"><span class="rec"><i></i>REC</span><span data-osd-time></span></div>
                    <div class="bc-osd-bottom"><span>${esc(S.org.short || '')} ${esc(r.callsign || '')}</span><span data-osd-street></span></div>
                    <div class="bc-empty ${n ? 'hidden' : ''}">${n ? '' : 'Diese Aufnahme enthält keine Bilder.'}</div>
                </div>
                <div class="bc-controls">
                    <button class="btn" data-prev title="Bild zurück"><i class="fa-solid fa-backward-step"></i></button>
                    <button class="btn primary" data-play title="Abspielen"><i class="fa-solid fa-play"></i></button>
                    <button class="btn" data-next title="Bild vor"><i class="fa-solid fa-forward-step"></i></button>
                    <div class="bc-track"><input type="range" min="0" max="${Math.max(0, n - 1)}" value="0" data-seek><div data-marks></div></div>
                    <select class="sel-inp" data-speed style="width:80px;height:36px"><option value="1">1×</option><option value="4">4×</option><option value="10">10×</option></select>
                    <span class="bc-time" data-time>00:00:00</span>
                </div>
                ${r.markers.length ? `<h3 class="h">Markierungen <span class="count">${r.markers.length}</span></h3>
                    <table class="tbl">${r.markers.map(m => `<tr class="click" data-jump="${m[0]}"><td style="width:100px">${fmtDuration(m[0])}</td><td>${m[1] === 'shot' ? '<span class="tag red"><i class="fa-solid fa-gun"></i>Schussabgabe</span>' : '<span class="tag amber">Markierung</span>'}</td><td>${esc(m[2] || '')}</td></tr>`).join('')}</table>` : ''}
                <div class="btns" style="margin-top:16px">
                    <button class="btn" data-akte><i class="fa-solid fa-folder-plus"></i>In neue Akte übernehmen</button>
                    ${cfg.canDelete ? '<button class="btn danger" data-del><i class="fa-solid fa-trash"></i>Aufnahme löschen</button>' : ''}
                </div>`;

            const img = player.querySelector('.bc-stage img'), seek = player.querySelector('[data-seek]');
            const marks = player.querySelector('[data-marks]');
            if (dur > 0) r.markers.forEach(m => {
                const mk = h(`<span class="bc-mark ${m[1] === 'shot' ? 'shot' : ''}" style="left:${(m[0] / dur) * 100}%" title="${fmtDuration(m[0])} ${esc(m[2] || '')}"></span>`);
                mk.onclick = () => jumpTo(m[0]);
                marks.appendChild(mk);
            });
            let idx = 0;
            const streetAt = t => { let s = ''; for (const x of r.streets) { if (x[0] <= t) s = x[1]; else break; } return s; };
            async function showFrame(i) {
                if (!n) return;
                idx = Math.max(0, Math.min(n - 1, i));
                seek.value = idx;
                const t = r.frames[idx];
                player.querySelector('[data-time]').textContent = `${fmtDuration(t)} / ${fmtDuration(dur)}`;
                const d = new Date((r.start + t) * 1000);
                player.querySelector('[data-osd-time]').textContent = `${pad(d.getDate())}.${pad(d.getMonth() + 1)}.${d.getFullYear()} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
                player.querySelector('[data-osd-street]').textContent = streetAt(t);
                const want = idx;
                const data = await BCFrames.get(r.id, idx + 1);
                if (want === idx && current === r) {
                    if (data) img.src = data;
                    // die nächsten Bilder schon vorladen
                    for (let k = 1; k <= 3; k++) if (idx + k < n) BCFrames.get(r.id, idx + 1 + k);
                }
            }
            function jumpTo(t) { let i = 0; while (i < n - 1 && r.frames[i + 1] <= t) i++; showFrame(i); }
            const playBtn = player.querySelector('[data-play]');
            const setPlaying = on => { playBtn.innerHTML = `<i class="fa-solid fa-${on ? 'pause' : 'play'}"></i>`; };
            async function step() {
                if (idx >= n - 1) { stopPlay(); setPlaying(false); return; }
                await showFrame(idx + 1);
                const gap = idx < n - 1 ? (r.frames[idx + 1] - r.frames[idx]) * 1000 : 1000;
                const speed = Number(player.querySelector('[data-speed]').value) || 1;
                playTimer = setTimeout(step, Math.max(120, gap / speed));
            }
            playBtn.onclick = () => {
                if (playTimer) { stopPlay(); setPlaying(false); }
                else { setPlaying(true); playTimer = setTimeout(step, 10); }
            };
            player.querySelector('[data-prev]').onclick = () => { stopPlay(); setPlaying(false); showFrame(idx - 1); };
            player.querySelector('[data-next]').onclick = () => { stopPlay(); setPlaying(false); showFrame(idx + 1); };
            seek.oninput = () => showFrame(Number(seek.value));
            player.querySelectorAll('[data-jump]').forEach(tr => tr.onclick = () => jumpTo(Number(tr.dataset.jump)));
            player.querySelector('[data-akte]').onclick = () => {
                const w = WM.open('akten', {});
                setTimeout(() => {
                    const ta = w.body.querySelector('[data-f="inhalt"]');
                    if (ta) ta.value += `${ta.value ? '\n\n' : ''}Bodycam-Aufnahme ${r.id} (${r.callsign || r.name}, ${fmtDate(r.start)}), Stelle ${fmtDuration(r.frames[idx] || 0)}`;
                }, 150);
            };
            const del = player.querySelector('[data-del]');
            if (del) del.onclick = async () => {
                if (!await dialog(body, { title: 'Aufnahme löschen?', text: `${r.id} wird mit allen Bildern endgültig gelöscht.`, confirm: 'Endgültig löschen', danger: true })) return;
                if (await api('bodycamDelete', { id: r.id })) { toast('Bodycam', 'Aufnahme gelöscht.', 'success'); player.innerHTML = ''; current = null; refreshList(); }
            };
            showFrame(0);
        }

        player.innerHTML = '<div class="empty" style="margin-top:90px"><i class="fa-solid fa-film"></i>Aufnahme links auswählen.</div>';
        win.onArgs = a => { if (a.id) { show('rec'); open(a.id); } };
        refreshLive();
        if (args) win.onArgs(args);
    },
});

document.addEventListener('DOMContentLoaded', () => {
    const b = document.getElementById('trayBodycam');
    if (b) b.onclick = () => post('bodycamToggle');
    BC.tray();
});
