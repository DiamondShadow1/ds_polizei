/* Desktop-Symbole: Programme und Ordner der Dateiablage, verschiebbar, mit Kontextmenü */
const Desk = {
    KEY: 'dsp_desk_v1',     // { pos: { id: [spalte, zeile] }, hidden: [appId] }
    CW: 102, CH: 100,       // Rastergröße
    sel: null,

    st() { try { return JSON.parse(pref(this.KEY) || '{}'); } catch (e) { return {}; } },
    save(st) { setPref(this.KEY, JSON.stringify(st)); },
    box() { return document.getElementById('deskIcons'); },

    items() {
        const st = this.st(), hidden = st.hidden || [];
        const apps = WM.visibleApps().filter(a => a.desk !== false && !hidden.includes(a.id)).map(a => ({
            id: 'app:' + a.id, kind: 'app', app: a, title: a.title,
            icon: `<span class="di-app" style="background:${a.color}"><i class="${a.icon}"></i></span>`,
        }));
        const folders = (Files.tree ? Files.tree.folders : []).map(f => ({
            id: 'dir:' + f.id, kind: 'dir', folder: f, title: f.name, icon: Files.folderIcon(f, 'desk'),
        }));
        return apps.concat(folders);
    },

    grid() {
        const b = this.box();
        return { cols: Math.max(1, Math.floor(b.clientWidth / this.CW)), rows: Math.max(1, Math.floor(b.clientHeight / this.CH)) };
    },

    // Feste Plätze aus dem Speicher, alles andere spaltenweise in freie Zellen
    layout(items) {
        const { cols, rows } = this.grid(), pos = this.st().pos || {}, used = {}, out = {};
        const key = (c, r) => c + ':' + r;
        items.forEach(it => {
            const p = pos[it.id];
            if (p && p[0] < cols && p[1] < rows && !used[key(p[0], p[1])]) { out[it.id] = p; used[key(p[0], p[1])] = true; }
        });
        let c = 0, r = 0;
        items.forEach(it => {
            if (out[it.id]) return;
            while (used[key(c, r)] && c < cols) { r++; if (r >= rows) { r = 0; c++; } }
            out[it.id] = [Math.min(c, cols - 1), r];
            used[key(c, r)] = true;
        });
        return out;
    },

    render() {
        const b = this.box();
        if (!b || !S.open) return;
        const items = this.items(), lay = this.layout(items);
        b.innerHTML = '';
        items.forEach(it => {
            const [c, r] = lay[it.id];
            const badge = it.kind === 'app' && it.app.badge ? it.app.badge() : 0;
            const el = h(`<div class="di ${this.sel === it.id ? 'sel' : ''}" data-id="${esc(it.id)}" tabindex="-1" title="${esc(it.title)}${it.kind === 'dir' && !it.folder.canWrite ? ' (schreibgeschützt)' : ''}">
                <div class="di-ic">${it.icon}${badge ? `<span class="badge">${badge > 99 ? '99+' : badge}</span>` : ''}</div>
                <div class="di-label">${esc(it.title)}</div></div>`);
            el.style.left = (c * this.CW) + 'px';
            el.style.top = (r * this.CH) + 'px';
            this.bind(el, it);
            b.appendChild(el);
        });
    },

    select(id) {
        this.sel = id;
        this.box().querySelectorAll('.di').forEach(e => e.classList.toggle('sel', e.dataset.id === id));
    },

    open(it) {
        if (it.kind === 'app') WM.open(it.app.id);
        else WM.open('dateien', { folder: it.folder.id });
    },

    bind(el, it) {
        el.addEventListener('mousedown', e => {
            if (e.button !== 0) return;
            e.stopPropagation();
            this.hideMenu();
            this.select(it.id);
            const sx = e.clientX, sy = e.clientY, ox = el.offsetLeft, oy = el.offsetTop;
            let drag = false;
            const move = ev => {
                const dx = ev.clientX - sx, dy = ev.clientY - sy;
                if (!drag && Math.abs(dx) + Math.abs(dy) < 5) return;
                drag = true;
                el.classList.add('drag');
                el.style.left = (ox + dx) + 'px';
                el.style.top = (oy + dy) + 'px';
            };
            const up = () => {
                document.removeEventListener('mousemove', move);
                document.removeEventListener('mouseup', up);
                if (drag) this.drop(it, el);
            };
            document.addEventListener('mousemove', move);
            document.addEventListener('mouseup', up);
        });
        el.addEventListener('dblclick', e => { e.stopPropagation(); this.open(it); });
        el.addEventListener('contextmenu', e => { e.preventDefault(); e.stopPropagation(); this.select(it.id); this.iconMenu(e, it); });
    },

    // Auf Rasterzelle einrasten, belegte Zelle tauscht den Platz
    drop(it, el) {
        const { cols, rows } = this.grid();
        const c = Math.max(0, Math.min(cols - 1, Math.round(el.offsetLeft / this.CW)));
        const r = Math.max(0, Math.min(rows - 1, Math.round(el.offsetTop / this.CH)));
        const st = this.st(), lay = this.layout(this.items());
        st.pos = st.pos || {};
        const from = lay[it.id];
        const other = Object.keys(lay).find(id => id !== it.id && lay[id][0] === c && lay[id][1] === r);
        Object.keys(lay).forEach(id => { st.pos[id] = lay[id]; });
        st.pos[it.id] = [c, r];
        if (other) st.pos[other] = from;
        this.save(st);
        this.render();
    },

    menu(e, entries) {
        const m = document.getElementById('deskMenu');
        m.innerHTML = '';
        entries.filter(Boolean).forEach(en => {
            if (en === '-') { m.appendChild(h('<div class="dm-sep"></div>')); return; }
            const b = h(`<button class="${en.danger ? 'danger' : ''}" ${en.disabled ? 'disabled' : ''}><i class="${en.icon}"></i>${esc(en.label)}</button>`);
            b.onclick = ev => { ev.stopPropagation(); this.hideMenu(); en.run(); };
            m.appendChild(b);
        });
        const desk = document.getElementById('desktop').getBoundingClientRect();
        m.classList.remove('hidden');
        const x = Math.min(e.clientX - desk.left, desk.width - m.offsetWidth - 6);
        const y = Math.min(e.clientY - desk.top, desk.height - m.offsetHeight - 6);
        m.style.left = x + 'px';
        m.style.top = y + 'px';
    },
    hideMenu() { const m = document.getElementById('deskMenu'); if (m) m.classList.add('hidden'); },

    iconMenu(e, it) {
        const desk = document.getElementById('desktop');
        const canManage = Files.tree && Files.tree.canManage;
        if (it.kind === 'app') {
            this.menu(e, [
                { icon: 'fa-solid fa-up-right-from-square', label: 'Öffnen', run: () => this.open(it) },
                WM.pinned().includes(it.app.id)
                    ? { icon: 'fa-solid fa-thumbtack-slash', label: 'Vom Dock lösen', run: () => WM.setPinned(WM.pinned().filter(x => x !== it.app.id)) }
                    : { icon: 'fa-solid fa-thumbtack', label: 'Im Dock anheften', run: () => WM.setPinned([...WM.pinned(), it.app.id]) },
                '-',
                { icon: 'fa-regular fa-eye-slash', label: 'Vom Desktop entfernen', run: () => { const st = this.st(); st.hidden = [...new Set([...(st.hidden || []), it.app.id])]; this.save(st); this.render(); } },
            ]);
        } else {
            const f = it.folder;
            this.menu(e, [
                { icon: 'fa-solid fa-folder-open', label: 'Öffnen', run: () => this.open(it) },
                f.canWrite ? { icon: 'fa-solid fa-file-circle-plus', label: 'Neues Dokument', run: () => { const w = WM.open('dateien', { folder: f.id }); setTimeout(() => { const nb = w && w.body.querySelector('[data-new]'); if (nb) nb.click(); }, 350); } }
                    : { icon: 'fa-solid fa-lock', label: 'Schreibgeschützt', disabled: true, run: () => {} },
                canManage ? '-' : null,
                canManage ? { icon: 'fa-solid fa-sliders', label: 'Rechte & Aussehen …', run: () => Files.editFolder(desk, f) } : null,
                canManage ? { icon: 'fa-solid fa-trash', label: 'Ordner löschen', danger: true, run: () => Files.deleteFolder(desk, f) } : null,
            ]);
        }
    },

    deskMenu(e) {
        const desk = document.getElementById('desktop');
        const st = this.st(), canManage = Files.tree && Files.tree.canManage;
        this.menu(e, [
            canManage ? { icon: 'fa-solid fa-folder-plus', label: 'Neuer Ordner …', run: () => Files.editFolder(desk, null) } : null,
            { icon: 'fa-solid fa-table-cells', label: 'Symbole automatisch anordnen', run: () => { const s = this.st(); delete s.pos; this.save(s); this.render(); } },
            (st.hidden || []).length ? { icon: 'fa-regular fa-eye', label: `Ausgeblendete Programme zeigen (${st.hidden.length})`, run: () => { const s = this.st(); s.hidden = []; this.save(s); this.render(); } } : null,
            { icon: 'fa-solid fa-rotate', label: 'Aktualisieren', run: () => Files.loadTree().then(() => this.render()) },
            '-',
            { icon: 'fa-solid fa-image', label: 'Hintergrund ändern …', run: () => WM.open('einstellungen') },
        ]);
    },

    init() {
        this.render();
        Files.loadTree().then(() => this.render());
    },
};

Bus.on('files', () => Desk.render());
window.addEventListener('resize', debounce(() => Desk.render(), 150));
WM.renderIcons = function () { this.renderTasks(); Desk.render(); };

(function bindDesktop() {
    const desk = document.getElementById('desktop');
    desk.addEventListener('contextmenu', e => {
        if (e.target.closest('.win') || e.target.closest('#startmenu') || e.target.closest('.lage') || e.target.closest('.board-widget')) return;
        e.preventDefault();
        Desk.deskMenu(e);
    });
    desk.addEventListener('mousedown', e => {
        if (!e.target.closest('#deskMenu')) Desk.hideMenu();
        if (!e.target.closest('.di') && !e.target.closest('.win')) Desk.select(null);
    });
    document.addEventListener('keydown', e => {
        if (!S.open || !Desk.sel || document.activeElement && /INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)) return;
        if (e.key === 'Enter') { const it = Desk.items().find(i => i.id === Desk.sel); if (it) Desk.open(it); }
    });
    // Zähler (z. B. ungelesene Chat-Nachrichten) auf den Symbolen aktuell halten, ohne neu zu zeichnen
    setInterval(() => {
        if (!S.open) return;
        Desk.box().querySelectorAll('.di').forEach(el => {
            const id = el.dataset.id;
            if (!id.startsWith('app:')) return;
            const app = WM.apps[id.slice(4)], n = app && app.badge ? app.badge() : 0;
            let bd = el.querySelector('.badge');
            if (!n) { if (bd) bd.remove(); return; }
            if (!bd) { bd = h('<span class="badge"></span>'); el.querySelector('.di-ic').appendChild(bd); }
            bd.textContent = n > 99 ? '99+' : n;
        });
    }, 2000);
})();
