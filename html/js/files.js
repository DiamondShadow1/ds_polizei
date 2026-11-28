/* Dateiablage: Ordner mit Lese-/Schreibrechten nach Dienstgrad, Textdokumente */
const Files = {
    tree: null,       // { folders, canManage, grades, myGrade }

    async loadTree(quiet = true) {
        const t = await api('filesTree', {}, quiet);
        if (t) { this.tree = t; Bus.emit('files'); }
        return t;
    },

    gradeLabel(g) {
        const r = (this.tree && this.tree.grades || []).find(x => Number(x.grade) === Number(g));
        return r ? `${r.label} (${g})` : `Rang ${g}`;
    },

    folderIcon(f, size = '') {
        return `<span class="fold ${size}" style="--fc:${esc(f.color || '#5c6b7f')}"><i class="${esc(f.icon || 'fa-solid fa-folder')}"></i>${f.canWrite ? '' : '<b class="fold-lock" title="Schreibgeschützt"><i class="fa-solid fa-lock"></i></b>'}</span>`;
    },

    // Dialog zum Anlegen/Bearbeiten eines Ordners (Führung)
    async editFolder(container, f) {
        const grades = (this.tree && this.tree.grades.length ? this.tree.grades : [{ grade: 0, label: 'Alle' }])
            .map(g => ({ value: g.grade, label: `ab ${g.label} (${g.grade})` }));
        const icons = [
            ['fa-solid fa-folder', 'Ordner'], ['fa-solid fa-book', 'Buch'], ['fa-solid fa-file-lines', 'Dokument'], ['fa-solid fa-scale-balanced', 'Recht'],
            ['fa-solid fa-tower-broadcast', 'Funk'], ['fa-solid fa-user-shield', 'Führung'], ['fa-solid fa-graduation-cap', 'Ausbildung'],
            ['fa-solid fa-car-side', 'Fahrzeuge'], ['fa-solid fa-gun', 'Waffen'], ['fa-solid fa-user-secret', 'Ermittlungen'], ['fa-solid fa-inbox', 'Ablage'],
        ].map(([value, label]) => ({ value, label }));
        const colors = [['#1d56a3', 'Blau'], ['#0e7c86', 'Türkis'], ['#6b4fbb', 'Violett'], ['#c27c0e', 'Orange'], ['#c73a3f', 'Rot'], ['#2f8f4e', 'Grün'], ['#5c6b7f', 'Grau']]
            .map(([value, label]) => ({ value, label }));
        const d = await dialog(container, {
            title: f ? `Ordner „${f.name}“ bearbeiten` : 'Neuer Ordner', confirm: 'Speichern',
            fields: [
                { key: 'name', label: 'Name', required: true, value: f ? f.name : '' },
                { key: 'icon', label: 'Symbol', type: 'select', options: icons, value: f ? f.icon : 'fa-solid fa-folder' },
                { key: 'color', label: 'Farbe', type: 'select', options: colors, value: f ? f.color : '#1d56a3' },
                { key: 'readGrade', label: 'Sichtbar', type: 'select', options: grades, value: f ? f.readGrade : 0 },
                { key: 'writeGrade', label: 'Beschreibbar (darunter: schreibgeschützt)', type: 'select', options: grades, value: f ? f.writeGrade : 0 },
            ],
        });
        if (!d) return null;
        if (f) d.id = f.id;
        const res = await api('folderSave', d);
        if (res) { toast('Dateiablage', f ? 'Ordner gespeichert.' : `Ordner „${d.name}“ angelegt.`, 'success'); await this.loadTree(); }
        return res;
    },

    async deleteFolder(container, f) {
        const ok = await dialog(container, { title: `Ordner „${f.name}“ löschen?`, text: `Der Ordner und alle ${f.count || 0} Dokumente darin werden endgültig gelöscht.`, confirm: 'Löschen', danger: true });
        if (!ok) return false;
        const res = await api('folderDelete', { id: f.id });
        if (res) { toast('Dateiablage', 'Ordner gelöscht.', 'success'); await this.loadTree(); }
        return !!res;
    },
};

WM.register({
    id: 'dateien', title: 'Dateiablage', icon: 'fa-solid fa-folder-open', color: '#c27c0e', w: 1000, h: 640,
    render(body, win, args) {
        body.innerHTML = `<div class="split fx">
            <div class="side">
                <div class="side-head fx-head"><b>Ordner</b><button class="btn small" data-newf title="Neuer Ordner"><i class="fa-solid fa-folder-plus"></i></button></div>
                <div class="list fx-folders"></div>
                <div class="fx-legend"><span><i class="fa-solid fa-pen"></i>beschreibbar</span><span><i class="fa-solid fa-lock"></i>schreibgeschützt</span></div>
            </div>
            <div class="main fx-main"><div class="empty" style="margin-top:80px"><i class="fa-solid fa-folder-open"></i>Wähle links einen Ordner.</div></div>
        </div>`;
        const folderList = body.querySelector('.fx-folders'), main = body.querySelector('.fx-main');
        const newBtn = body.querySelector('[data-newf]');
        let current = null, doc = null;

        function drawFolders() {
            const t = Files.tree;
            newBtn.classList.toggle('hidden', !(t && t.canManage));
            if (!t) { folderList.innerHTML = '<div class="empty">Lade …</div>'; return; }
            folderList.innerHTML = t.folders.length ? '' : '<div class="empty">Keine Ordner vorhanden.</div>';
            t.folders.forEach(f => {
                const row = h(`<div class="row fx-frow ${current === f.id ? 'sel' : ''}">${Files.folderIcon(f, 'sm')}<div class="row-main"><div class="row-title">${esc(f.name)}</div>
                    <div class="row-sub">${f.count || 0} Dokument${f.count === 1 ? '' : 'e'} · ${f.canWrite ? 'beschreibbar' : 'nur lesen'}</div></div></div>`);
                row.onclick = () => openFolder(f.id);
                folderList.appendChild(row);
            });
        }

        async function openFolder(id) {
            current = id; doc = null;
            drawFolders();
            const d = await api('filesList', { folder: id });
            if (!d || current !== id) return;
            const f = d.folder, t = Files.tree || {};
            win.setTitle(`Dateiablage – ${f.name}`);
            main.innerHTML = `
                <div class="fx-top">
                    ${Files.folderIcon(f, 'lg')}
                    <div class="fx-title"><h2 class="h" style="margin:0">${esc(f.name)}</h2>
                        <div class="lead">Sichtbar ${esc(Files.gradeLabel(f.readGrade).replace(/^/, 'ab '))} · Schreiben ${esc(Files.gradeLabel(f.writeGrade).replace(/^/, 'ab '))}</div></div>
                    <div class="btns">
                        ${t.canManage ? '<button class="btn" data-edit><i class="fa-solid fa-sliders"></i>Rechte</button><button class="btn danger" data-delf title="Ordner löschen"><i class="fa-solid fa-trash"></i></button>' : ''}
                        <button class="btn primary" data-new ${f.canWrite ? '' : 'disabled'}><i class="fa-solid fa-file-circle-plus"></i>Neues Dokument</button>
                    </div>
                </div>
                ${f.canWrite ? '' : `<div class="alertbar amber fx-ro"><i class="fa-solid fa-lock"></i>Schreibgeschützt – du kannst die Dokumente lesen, aber nicht ändern. Schreiben ab ${esc(Files.gradeLabel(f.writeGrade))}.</div>`}
                ${d.files.length ? `<table class="tbl fx-files"><tr><th>Name</th><th>Zuletzt geändert</th><th>von</th><th style="text-align:right">Größe</th></tr>
                    ${d.files.map(x => `<tr class="click" data-file="${x.id}"><td><i class="fa-regular fa-file-lines" style="color:var(--ink-3);margin-right:8px"></i><b>${esc(x.name)}</b></td>
                        <td>${fmtDate(x.geaendert_am)}</td><td>${esc(x.geaendert_von || '–')}</td><td style="text-align:right;color:var(--ink-3)">${(x.groesse || 0).toLocaleString('de-DE')} Zeichen</td></tr>`).join('')}</table>`
                    : `<div class="empty" style="margin-top:50px"><i class="fa-regular fa-folder-open"></i>Dieser Ordner ist leer.</div>`}`;
            main.querySelectorAll('[data-file]').forEach(r => r.onclick = () => openDoc(Number(r.dataset.file)));
            const nb = main.querySelector('[data-new]');
            if (nb && f.canWrite) nb.onclick = () => editDoc({ folder: f, name: '', inhalt: '' });
            const eb = main.querySelector('[data-edit]');
            if (eb) eb.onclick = async () => { if (await Files.editFolder(body, f)) openFolder(f.id); };
            const db = main.querySelector('[data-delf]');
            if (db) db.onclick = async () => {
                if (await Files.deleteFolder(body, f)) { current = null; win.setTitle('Dateiablage'); main.innerHTML = '<div class="empty" style="margin-top:80px"><i class="fa-solid fa-folder-open"></i>Wähle links einen Ordner.</div>'; }
            };
        }

        async function openDoc(id) {
            const d = await api('fileGet', { id });
            if (!d) return;
            editDoc(d);
        }

        function editDoc(d) {
            doc = d;
            const f = d.folder, ro = !f.canWrite;
            main.innerHTML = `
                <div class="fx-doc-bar">
                    <button class="btn" data-back><i class="fa-solid fa-arrow-left"></i>${esc(f.name)}</button>
                    <input class="inp fx-name" value="${esc(d.name)}" placeholder="Dateiname" ${ro ? 'readonly' : ''} maxlength="80">
                    ${ro ? '<span class="tag fx-rotag"><i class="fa-solid fa-lock"></i> Nur lesen</span>'
                        : `${d.id ? '<button class="btn danger" data-del title="Löschen"><i class="fa-solid fa-trash"></i></button>' : ''}<button class="btn primary" data-save><i class="fa-solid fa-floppy-disk"></i>Speichern</button>`}
                </div>
                <div class="fx-paper ${ro ? 'ro' : ''}"><textarea class="fx-text" spellcheck="false" ${ro ? 'readonly' : ''} placeholder="Text …">${esc(d.inhalt || '')}</textarea></div>
                <div class="fx-meta">${d.id ? `Angelegt von ${esc(d.erstellt_von || '–')} am ${fmtDate(d.erstellt_am)} · zuletzt geändert von ${esc(d.geaendert_von || '–')} am ${fmtDate(d.geaendert_am)}` : 'Neues Dokument – wird beim Speichern mit deinem Namen angelegt.'}</div>`;
            main.querySelector('[data-back]').onclick = () => openFolder(f.id);
            const sv = main.querySelector('[data-save]');
            if (sv) sv.onclick = async () => {
                const payload = { name: main.querySelector('.fx-name').value.trim(), inhalt: main.querySelector('.fx-text').value };
                if (!payload.name) { main.querySelector('.fx-name').focus(); return toast('Dateiablage', 'Bitte einen Dateinamen angeben.', 'warning'); }
                if (d.id) payload.id = d.id; else payload.folder = f.id;
                const res = await api('fileSave', payload);
                if (res) { toast('Dateiablage', 'Gespeichert.', 'success'); Files.loadTree(); openDoc(res.id); }
            };
            const del = main.querySelector('[data-del]');
            if (del) del.onclick = async () => {
                const ok = await dialog(body, { title: `„${d.name}“ löschen?`, text: 'Das Dokument wird endgültig gelöscht.', confirm: 'Löschen', danger: true });
                if (ok && await api('fileDelete', { id: d.id })) { toast('Dateiablage', 'Dokument gelöscht.', 'success'); Files.loadTree(); openFolder(f.id); }
            };
            if (!ro) setTimeout(() => (d.id ? main.querySelector('.fx-text') : main.querySelector('.fx-name')).focus(), 30);
        }

        newBtn.onclick = async () => { const r = await Files.editFolder(body, null); if (r && r.id) openFolder(r.id); };
        win.on('files', drawFolders);
        win.onArgs = a => { if (a && a.folder) openFolder(Number(a.folder)); };
        drawFolders();
        Files.loadTree(false).then(() => { if (args && args.folder) win.onArgs(args); });
    },
});
