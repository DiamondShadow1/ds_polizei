/* Fenster-Manager: Fenster, Taskleiste, Desktop-Symbole, Startmenü */
const WM = {
    apps: {},
    order: [],
    wins: [],
    z: 10,
    seq: 0,

    register(app) { this.apps[app.id] = app; this.order.push(app.id); },

    visibleApps() {
        return this.order.map(id => this.apps[id]).filter(a => !a.visible || a.visible());
    },

    open(appId, args) {
        const app = this.apps[appId];
        if (!app) return;
        if (app.single !== false) {
            const ex = this.wins.find(w => w.appId === appId);
            if (ex) { ex.restore(); ex.focus(); if (args && ex.onArgs) ex.onArgs(args); return ex; }
        }
        return this.create(app, args);
    },

    create(app, args) {
        const area = document.getElementById('windows');
        const W = area.clientWidth, H = area.clientHeight;
        const w = Math.min(app.w || 980, W - 40), hgt = Math.min(app.h || 620, H - 30);
        const off = (this.wins.length % 6) * 28;
        const el = h(`<div class="win">
            <div class="win-bar">
                <div class="ic" style="background:${app.color}"><i class="${app.icon}"></i></div>
                <div class="win-title">${esc(app.title)}</div>
                <div class="win-ctl">
                    <button class="m" title="Minimieren"><i class="fa-solid fa-minus"></i></button>
                    <button class="mx" title="Maximieren"><i class="fa-regular fa-square"></i></button>
                    <button class="x" title="Schließen"><i class="fa-solid fa-xmark"></i></button>
                </div>
            </div>
            <div class="win-body"></div>
            <div class="win-resize"></div>
        </div>`);
        el.style.left = Math.max(10, (W - w) / 2 + off - 60) + 'px';
        el.style.top = Math.max(8, (H - hgt) / 2 + off - 40) + 'px';
        el.style.width = w + 'px';
        el.style.height = hgt + 'px';
        if (S.mode === 'console' && app.maxOnConsole) el.classList.add('max');
        area.appendChild(el);

        const win = {
            id: ++this.seq, appId: app.id, app, el,
            body: el.querySelector('.win-body'),
            cleanup: [],
            on(ev, fn) { this.cleanup.push(Bus.on(ev, fn)); },
            interval(fn, ms) { const t = setInterval(fn, ms); this.cleanup.push(() => clearInterval(t)); },
            setTitle(t) { el.querySelector('.win-title').textContent = t; },
            focus: () => WM.focus(win),
            close: () => WM.close(win),
            restore() { el.classList.remove('min'); },
        };
        this.wins.push(win);

        // Leiste: ziehen, Doppelklick maximiert
        const bar = el.querySelector('.win-bar');
        bar.addEventListener('mousedown', e => {
            if (e.target.closest('.win-ctl')) return;
            win.focus();
            if (el.classList.contains('max')) return;
            const sx = e.clientX - el.offsetLeft, sy = e.clientY - el.offsetTop;
            const move = ev => {
                el.style.left = Math.min(Math.max(ev.clientX - sx, -w + 120), area.clientWidth - 120) + 'px';
                el.style.top = Math.min(Math.max(ev.clientY - sy, 0), area.clientHeight - 40) + 'px';
            };
            const up = () => { document.removeEventListener('mousemove', move); document.removeEventListener('mouseup', up); };
            document.addEventListener('mousemove', move);
            document.addEventListener('mouseup', up);
        });
        bar.addEventListener('dblclick', e => { if (!e.target.closest('.win-ctl')) el.classList.toggle('max'); });
        el.querySelector('.m').onclick = () => { el.classList.add('min'); this.renderTasks(); };
        el.querySelector('.mx').onclick = () => el.classList.toggle('max');
        el.querySelector('.x').onclick = () => win.close();
        el.addEventListener('mousedown', () => win.focus(), true);

        el.querySelector('.win-resize').addEventListener('mousedown', e => {
            e.stopPropagation();
            const sw = el.offsetWidth, sh = el.offsetHeight, sx = e.clientX, sy = e.clientY;
            const move = ev => { el.style.width = Math.max(420, sw + ev.clientX - sx) + 'px'; el.style.height = Math.max(260, sh + ev.clientY - sy) + 'px'; Bus.emit('resize'); };
            const up = () => { document.removeEventListener('mousemove', move); document.removeEventListener('mouseup', up); };
            document.addEventListener('mousemove', move);
            document.addEventListener('mouseup', up);
        });

        this.focus(win);
        try { app.render(win.body, win, args); } catch (e) { console.error(e); win.body.innerHTML = `<div class="empty">Fehler beim Laden: ${esc(e.message)}</div>`; }
        this.renderTasks();
        return win;
    },

    focus(win) {
        this.wins.forEach(w => w.el.classList.remove('focus'));
        win.el.style.zIndex = ++this.z;
        win.el.classList.add('focus');
        win.el.classList.remove('min');
        this.active = win;
        this.renderTasks();
    },

    close(win) {
        win.cleanup.forEach(fn => { try { fn(); } catch (e) {} });
        win.el.remove();
        this.wins = this.wins.filter(w => w !== win);
        this.renderTasks();
    },

    closeAll() { this.wins.slice().forEach(w => this.close(w)); },

    // Dock: alle Programme, laufende mit Punkt, aktives mit Balken
    renderTasks() {
        const box = document.getElementById('taskApps');
        if (!box) return;
        box.innerHTML = '';
        const pinned = this.pinned();
        const apps = this.visibleApps().filter(a => a.dock !== false && (pinned.includes(a.id) || this.wins.some(w => w.appId === a.id)));
        apps.forEach(app => {
            const wins = this.wins.filter(w => w.appId === app.id);
            const w = wins[0];
            const visible = w && !w.el.classList.contains('min');
            const active = w && this.active === w && visible;
            const badge = app.badge ? app.badge() : 0;
            const b = h(`<button class="dock-app ${w ? 'run' : ''} ${active ? 'active' : ''}"><div class="ic" style="background:${app.color}"><i class="${app.icon}"></i></div>${badge ? `<span class="badge">${badge > 99 ? '99+' : badge}</span>` : ''}<span class="tip">${esc(app.title)}</span></button>`);
            b.onclick = () => {
                if (!w) return this.open(app.id);
                if (active) { w.el.classList.add('min'); this.active = null; this.renderTasks(); }
                else this.focus(w);
            };
            if (w) w.task = b;
            box.appendChild(b);
        });
    },

    renderIcons() { this.renderTasks(); },

    // Angeheftete Programme im Dock (alle anderen erscheinen nur, solange sie geöffnet sind)
    DOCK_DEFAULT: ['leitstelle', 'livemap', 'chat', 'personen', 'fahrzeuge', 'akten', 'fahndung', 'beweise', 'dateien'],
    pinned() { try { const p = JSON.parse(localStorage.getItem('dsp_dock') || 'null'); return Array.isArray(p) ? p : this.DOCK_DEFAULT; } catch (e) { return this.DOCK_DEFAULT; } },
    setPinned(list) { try { localStorage.setItem('dsp_dock', JSON.stringify(list)); } catch (e) {} this.renderTasks(); },

    // Programmübersicht mit Suche
    toggleStart(force) {
        const m = document.getElementById('startmenu');
        const btn = document.getElementById('startBtn');
        const show = force ?? m.classList.contains('hidden');
        m.classList.toggle('hidden', !show);
        btn.classList.toggle('on', show);
        if (!show) return;
        m.innerHTML = `<div class="sm-head"><div class="sm-avatar">${esc(initials(S.me.name))}</div>
            <div><div class="sm-name">${esc(S.me.name)}</div><div class="sm-rank">${esc(S.me.gradeLabel || '')}${S.me.callsign ? ' – ' + esc(S.me.callsign) : ''}</div></div>
            <input class="inp sm-search" placeholder="Programm suchen"></div>
            <div class="sm-grid"></div>
            <div class="sm-foot"><button class="btn danger small" data-off><i class="fa-solid fa-power-off"></i>MDT schließen</button></div>`;
        const grid = m.querySelector('.sm-grid');
        const draw = q => {
            grid.innerHTML = '';
            this.visibleApps().filter(a => !q || a.title.toLowerCase().includes(q)).forEach(app => {
                const it = h(`<button class="sm-item"><div class="ic" style="background:${app.color}"><i class="${app.icon}"></i></div>${esc(app.title)}</button>`);
                it.onclick = () => { this.toggleStart(false); this.open(app.id); };
                grid.appendChild(it);
            });
        };
        const search = m.querySelector('.sm-search');
        search.oninput = () => draw(search.value.trim().toLowerCase());
        search.onkeydown = e => { if (e.key === 'Enter') { const first = grid.querySelector('.sm-item'); if (first) first.click(); } };
        m.querySelector('[data-off]').onclick = () => closeMDT();
        draw('');
        setTimeout(() => search.focus(), 30);
    },
};
