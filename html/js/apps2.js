/* Weitere Programme: Waffenregister, Gewahrsamsbuch, Personalverwaltung, Notizblock */

/* ================================================================ WAFFENREGISTER */
WM.register({
    id: 'waffen', title: 'Waffenregister', icon: 'fa-solid fa-gun', color: '#55657d', w: 1040, h: 660,
    render(body, win, args) {
        body.innerHTML = `<div class="col">
            <div class="side-head" style="background:var(--surface-2)"><input class="inp" placeholder="Seriennummer, Besitzer oder „registriert auf“" style="max-width:520px"><button class="btn primary" data-go><i class="fa-solid fa-magnifying-glass"></i>Abfragen</button></div>
            <div class="main" data-res><div class="empty" style="margin-top:60px"><i class="fa-solid fa-gun"></i>Seriennummer aus einem Ballistik-Gutachten oder den Namen einer Person eingeben.<br>Das Register durchsucht Inventare, Lager und verknüpft Hülsen aus der Spurensicherung.</div></div>
        </div>`;
        const input = body.querySelector('input'), res = body.querySelector('[data-res]');
        async function go() {
            const q = input.value.trim();
            if (q.length < 3) return toast('Waffenregister', 'Mindestens 3 Zeichen eingeben.', 'warning');
            res.innerHTML = '<div class="empty">Register wird abgefragt …</div>';
            const list = await api('weaponSearch', { query: q });
            if (!list) { res.innerHTML = ''; return; }
            if (!list.length) { res.innerHTML = '<div class="empty"><i class="fa-solid fa-circle-question"></i>Kein Eintrag im Waffenregister.</div>'; return; }
            res.innerHTML = `<h3 class="h" style="margin-top:0">Treffer <span class="count">${list.length}</span></h3>
                <table class="tbl"><tr><th>Waffe</th><th>Seriennummer</th><th>Registriert auf</th><th>Aktuell bei</th><th>Hülsen</th></tr>
                ${list.map((w, i) => `<tr>
                    <td><b>${esc(w.label)}</b><div class="row-sub">${esc(w.caliber)}</div></td>
                    <td>${w.serial ? `<b>${esc(w.serial)}</b>` : '<span class="tag red">ohne Nummer</span>'}</td>
                    <td>${esc(w.registered || '–')}${w.pd ? `<div style="margin-top:4px"><span class="tag ${w.pd.status === 'verloren' ? 'red' : w.pd.status === 'zurueck' ? 'green' : 'blue'}">Dienstwaffe ${esc(S.org.short || '')}${w.pd.status === 'verloren' ? ' · VERLOREN' : w.pd.status === 'zurueck' ? ' · in der Waffenkammer' : ''}</span></div>` : ''}</td>
                    <td>${w.holderId ? `<a href="#" data-p="${esc(w.holderId)}" style="color:var(--accent);font-weight:600">${esc(w.holder)}</a>` : esc(w.place || '–')}${w.pd && w.pd.status === 'ausgegeben' ? `<div class="row-sub">ausgegeben an <b>${esc(w.pd.callsign || '')} ${esc(w.pd.name || '')}</b> seit ${fmtDate(w.pd.since)}</div>` : ''}${w.pd && w.pd.status === 'verloren' ? `<div class="row-sub">verloren gemeldet ${fmtDate(w.pd.back)} – zuletzt bei ${esc(w.pd.name || '')}</div>` : ''}</td>
                    <td>${w.casings && w.casings.length ? w.casings.map(c => `<a href="#" class="tag amber" data-ev="${esc(c.id)}" style="margin:0 4px 4px 0">${esc(c.id)}</a>`).join('') : '<span class="row-sub">keine</span>'}</td>
                </tr>`).join('')}</table>
                ${list.some(w => w.pd && w.pd.status === 'verloren' && w.holderId) ? '<div class="alertbar" style="margin-top:14px"><i class="fa-solid fa-triangle-exclamation"></i>Eine als verloren gemeldete Dienstwaffe ist bei einer Person aufgetaucht!</div>' : ''}
                ${list.some(w => w.casings && w.casings.length) ? '<div class="alertbar amber" style="margin-top:14px"><i class="fa-solid fa-link"></i>Mit mindestens einer dieser Waffen wurde geschossen – Hülsen liegen in der Asservatenkammer.</div>' : ''}`;
            res.querySelectorAll('[data-p]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('personen', { identifier: a.dataset.p }); });
            res.querySelectorAll('[data-ev]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('beweise', { id: a.dataset.ev }); });
        }
        body.querySelector('[data-go]').onclick = go;
        input.onkeydown = e => { if (e.key === 'Enter') go(); };
        win.onArgs = a => { if (a.query) { input.value = a.query; go(); } };
        if (args) win.onArgs(args);
        setTimeout(() => input.focus(), 50);
    },
});

/* ================================================================ GEWAHRSAMSBUCH */
WM.register({
    id: 'gewahrsam', title: 'Gewahrsamsbuch', icon: 'fa-solid fa-door-closed', color: '#7a4b9e', w: 1080, h: 700,
    render(body, win) {
        body.innerHTML = '<div class="main" data-m></div>';
        const main = body.querySelector('[data-m]');
        let data = { active: [], recent: [], now: now() };

        function left(e) {
            if (!e.ende_geplant) return 'ohne Frist';
            const s = e.ende_geplant - now();
            return s > 0 ? `noch ${fmtDuration(s)}` : 'Frist abgelaufen';
        }
        function draw() {
            const cells = (S.extra && S.extra.cells) || [];
            const byCell = {};
            data.active.forEach(e => { byCell[e.zelle] = e; });
            main.innerHTML = `
                <div style="display:flex;align-items:center;gap:12px;margin-bottom:14px"><h2 class="h" style="margin:0">Zellen</h2><span class="lead">${data.active.length} von ${cells.length} belegt</span>
                    <button class="btn primary" data-new style="margin-left:auto"><i class="fa-solid fa-user-lock"></i>Person einliefern</button></div>
                <div class="cells">${cells.map(c => {
                    const e = byCell[c];
                    return `<div class="cell ${e ? 'busy' : ''}"><b>${esc(c)}</b>${e ? `<span>${esc(e.name)}</span><br><span class="countdown" data-left="${e.id}">${left(e)}</span>` : '<span>frei</span>'}</div>`;
                }).join('')}</div>
                <h3 class="h">Im Gewahrsam <span class="count">${data.active.length}</span></h3>
                ${data.active.length ? `<table class="tbl"><tr><th>Person</th><th>Zelle</th><th>Grund</th><th>Seit</th><th>Frist</th><th></th></tr>${data.active.map(e => `
                    <tr><td><a href="#" data-p="${esc(e.identifier)}" style="color:var(--accent);font-weight:600">${esc(e.name)}</a></td><td>${esc(e.zelle)}</td><td>${esc(e.grund || '–')}</td>
                    <td>${fmtTime(e.beginn)} Uhr<div class="row-sub">${esc(e.erstellt_von || '')}</div></td><td class="countdown" data-left="${e.id}">${left(e)}</td>
                    <td><button class="btn small" data-rel="${e.id}"><i class="fa-solid fa-door-open"></i>Entlassen</button></td></tr>`).join('')}</table>` : '<p class="lead">Niemand im Gewahrsam.</p>'}
                <h3 class="h">Zuletzt entlassen</h3>
                ${data.recent.length ? `<table class="tbl"><tr><th>Person</th><th>Zelle</th><th>Grund</th><th>Von</th><th>Bis</th></tr>${data.recent.map(e => `
                    <tr><td>${esc(e.name)}</td><td>${esc(e.zelle)}</td><td>${esc(e.grund || '–')}</td><td>${fmtDate(e.beginn)}</td><td>${fmtDate(e.entlassen)}</td></tr>`).join('')}</table>` : '<p class="lead">Noch keine Einträge.</p>'}`;
            main.querySelectorAll('[data-p]').forEach(a => a.onclick = ev => { ev.preventDefault(); WM.open('personen', { identifier: a.dataset.p }); });
            main.querySelectorAll('[data-rel]').forEach(b => b.onclick = async () => { if (await api('custodyRelease', { id: Number(b.dataset.rel) })) { toast('Gewahrsam', 'Person entlassen.', 'success'); load(); } });
            main.querySelector('[data-new]').onclick = () => admit(cells, byCell);
        }
        function admit(cells, byCell) {
            const free = cells.filter(c => !byCell[c]);
            const back = h(`<div class="modal-back"><div class="modal"><h4>Person einliefern</h4>
                <div class="field"><label>Person</label><div class="suggest"><input class="inp" placeholder="Name suchen"></div><div data-picked style="margin-top:6px"></div></div>
                <div class="grid2"><div class="field"><label>Zelle</label><select class="sel-inp" data-z>${(free.length ? free : cells).map(c => `<option>${esc(c)}</option>`).join('')}</select></div>
                <div class="field"><label>Dauer in Minuten (0 = ohne Frist)</label><input class="inp" type="number" min="0" max="1440" value="30" data-min></div></div>
                <div class="field"><label>Grund</label><textarea class="txt" rows="3" data-g style="min-height:80px"></textarea></div>
                <div class="btns" style="justify-content:flex-end"><button class="btn" data-x>Abbrechen</button><button class="btn primary" data-ok><i class="fa-solid fa-user-lock"></i>Einliefern</button></div></div></div>`);
            let person = null;
            personPicker(back.querySelector('.suggest input'), p => { person = p; back.querySelector('[data-picked]').innerHTML = `<span class="chip">${esc(p.name)}</span>`; });
            back.querySelector('[data-x]').onclick = () => back.remove();
            back.querySelector('[data-ok]').onclick = async () => {
                if (!person) return toast('Gewahrsam', 'Bitte zuerst die Person auswählen.', 'warning');
                const ok = await api('custodyCreate', { identifier: person.identifier, name: person.name, zelle: back.querySelector('[data-z]').value, minuten: Number(back.querySelector('[data-min]').value), grund: back.querySelector('[data-g]').value });
                if (ok) { back.remove(); toast('Gewahrsam', `${person.name} eingeliefert.`, 'success'); load(); }
            };
            body.appendChild(back);
        }
        async function load() { data = await api('custodyList') || data; draw(); }
        win.interval(() => main.querySelectorAll('[data-left]').forEach(el => {
            const e = data.active.find(x => String(x.id) === el.dataset.left);
            if (e) el.textContent = left(e);
        }), 1000);
        load();
    },
});

/* ================================================================ PERSONAL */
WM.register({
    id: 'personal', title: 'Personalverwaltung', icon: 'fa-solid fa-users-gear', color: '#3c6e71', w: 1120, h: 720,
    render(body, win) {
        body.innerHTML = '<div class="main" data-m><div class="empty">Lade Personal …</div></div>';
        const main = body.querySelector('[data-m]');
        async function load() {
            const d = await api('staffList');
            if (!d) return;
            const inDuty = d.staff.filter(s => s.onDuty).length;
            main.innerHTML = `
                <div style="display:flex;align-items:flex-end;gap:12px;margin-bottom:6px"><h2 class="h" style="margin:0">Personal</h2>
                    ${d.canManage ? '<button class="btn primary" data-hire style="margin-left:auto"><i class="fa-solid fa-user-plus"></i>Einstellen</button>' : ''}</div>
                <div class="stat-line" style="margin-top:6px"><div><b>${d.staff.length}</b>Beamte</div><div><b>${inDuty}</b>jetzt im Dienst</div><div><b>${d.staff.filter(s => s.online).length}</b>online</div></div>
                <table class="tbl" style="margin-top:12px"><tr><th>Name</th><th>Rufname</th><th>Dienstgrad</th><th>Dienst (30 Tage)</th><th>Zuletzt im Dienst</th><th></th></tr>
                ${d.staff.map(s => `<tr>
                    <td><b>${esc(s.name)}</b> ${s.onDuty ? '<span class="tag green">im Dienst</span>' : s.online ? '<span class="tag">online</span>' : ''}</td>
                    <td>${esc(s.callsign || '–')}</td>
                    <td>${d.canManage && s.grade < d.myGrade && s.identifier !== S.me.identifier
                        ? `<select class="sel-inp" data-grade="${esc(s.identifier)}" style="height:32px;width:auto;min-width:190px">${d.grades.filter(g => g.grade < d.myGrade).map(g => `<option value="${g.grade}" ${g.grade === s.grade ? 'selected' : ''}>${esc(g.label)}</option>`).join('')}</select>`
                        : `<span class="staff-rank">${esc(s.gradeLabel)}</span>`}</td>
                    <td>${fmtMinutes(s.minutes30)}</td>
                    <td>${s.lastDuty ? fmtDate(s.lastDuty) : '–'}</td>
                    <td>${d.canManage && s.grade < d.myGrade ? `<button class="btn small danger" data-fire="${esc(s.identifier)}" data-name="${esc(s.name)}">Entlassen</button>` : ''}</td>
                </tr>`).join('')}</table>
                ${d.canManage ? '' : '<p class="lead" style="margin-top:14px">Änderungen am Personal kann nur die Behördenleitung vornehmen.</p>'}`;
            main.querySelectorAll('[data-grade]').forEach(sel => sel.onchange = async () => {
                if (await api('staffSetGrade', { identifier: sel.dataset.grade, grade: Number(sel.value) })) { toast('Personal', 'Dienstgrad geändert.', 'success'); load(); } else load();
            });
            main.querySelectorAll('[data-fire]').forEach(b => b.onclick = async () => {
                if (!await dialog(body, { title: 'Beamten entlassen?', text: `${b.dataset.name} wird aus dem Polizeidienst entlassen.`, confirm: 'Entlassen', danger: true })) return;
                if (await api('staffFire', { identifier: b.dataset.fire })) { toast('Personal', `${b.dataset.name} entlassen.`, 'success'); load(); }
            });
            const hire = main.querySelector('[data-hire]');
            if (hire) hire.onclick = () => {
                const back = h(`<div class="modal-back"><div class="modal"><h4>Neue Person einstellen</h4>
                    <div class="field"><label>Person</label><div class="suggest"><input class="inp" placeholder="Name suchen"></div><div data-picked style="margin-top:6px"></div></div>
                    <p class="lead" style="margin-bottom:14px">Die Person beginnt im niedrigsten Dienstgrad.</p>
                    <div class="btns" style="justify-content:flex-end"><button class="btn" data-x>Abbrechen</button><button class="btn primary" data-ok>Einstellen</button></div></div></div>`);
                let person = null;
                personPicker(back.querySelector('.suggest input'), p => { person = p; back.querySelector('[data-picked]').innerHTML = `<span class="chip">${esc(p.name)}</span>`; });
                back.querySelector('[data-x]').onclick = () => back.remove();
                back.querySelector('[data-ok]').onclick = async () => {
                    if (!person) return toast('Personal', 'Bitte eine Person auswählen.', 'warning');
                    if (await api('staffHire', { identifier: person.identifier })) { back.remove(); toast('Personal', `${person.name} eingestellt.`, 'success'); load(); }
                };
                body.appendChild(back);
            };
        }
        load();
    },
});

/* ================================================================ NOTIZBLOCK */
WM.register({
    id: 'notizen', title: 'Notizblock', icon: 'fa-solid fa-note-sticky', color: '#b8860b', w: 560, h: 600,
    render(body) {
        body.innerHTML = '<div class="col"><textarea class="notes-pad" placeholder="Eigene Notizen für die Schicht – werden nur auf deinem Gerät gespeichert."></textarea></div>';
        const ta = body.querySelector('textarea');
        ta.value = pref('dsp_notes');
        ta.addEventListener('input', debounce(() => setPref('dsp_notes', ta.value), 300));
        setTimeout(() => ta.focus(), 50);
    },
});
