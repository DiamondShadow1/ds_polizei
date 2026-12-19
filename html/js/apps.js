/* MDT-Programme: Personen, Fahrzeuge, Akten, Fahndung, Bußgeld, Beweismittel, Dienstzeiten, Einstellungen */

/* ================================================================ PERSONEN */
WM.register({
    id: 'personen', title: 'Personenauskunft', icon: 'fa-solid fa-id-card', color: '#1d56a3', w: 1060, h: 680,
    render(body, win, args) {
        body.innerHTML = `<div class="split">
            <div class="side"><div class="side-head"><input class="inp" placeholder="Name oder Geburtsdatum suchen"><button class="btn" data-near title="Person vor mir überprüfen (Ausweiskontrolle)"><i class="fa-solid fa-person-circle-question"></i></button></div><div class="list"><div class="empty"><i class="fa-solid fa-magnifying-glass"></i>Mindestens zwei Zeichen eingeben, um im Melderegister zu suchen.</div></div></div>
            <div class="main"><div class="empty" style="margin-top:80px"><i class="fa-regular fa-id-card"></i>Person aus der Liste wählen.</div></div>
        </div>`;
        const input = body.querySelector('.side-head input'), list = body.querySelector('.list'), main = body.querySelector('.main');
        let current = null;

        const search = debounce(async () => {
            const q = input.value.trim();
            if (q.length < 2) return;
            const rows = await api('searchPersons', { query: q }) || [];
            list.innerHTML = rows.length ? '' : '<div class="empty">Keine Treffer im Melderegister.</div>';
            rows.forEach(r => {
                const row = h(`<div class="row ${current === r.identifier ? 'sel' : ''}">
                    <div class="row-main"><div class="row-title">${esc(r.name)}</div><div class="row-sub">geb. ${esc(r.dateofbirth || '–')}</div></div>
                    ${r.haftbefehle > 0 ? '<span class="tag red">Haftbefehl</span>' : ''}${r.gefaehrlich ? '<span class="tag amber"><i class="fa-solid fa-triangle-exclamation"></i></span>' : ''}
                </div>`);
                row.onclick = () => { list.querySelectorAll('.row').forEach(x => x.classList.remove('sel')); row.classList.add('sel'); load(r.identifier); };
                list.appendChild(row);
            });
        }, 300);
        input.addEventListener('input', search);
        body.querySelector('[data-near]').onclick = async () => {
            const n = await post('nearbyPerson');
            if (!n || n.none) return toast('Ausweiskontrolle', 'Niemand direkt vor dir. Stell dich näher an die Person (max. 3 m).', 'warning');
            const p = await api('identifyPlayer', { target: n.target });
            if (p) load(p.identifier);
        };

        async function load(id) {
            current = id;
            main.innerHTML = '<div class="empty">Lade Akte …</div>';
            const p = await api('getPerson', { identifier: id });
            if (!p) { main.innerHTML = '<div class="empty">Person konnte nicht geladen werden.</div>'; return; }
            win.setTitle('Personenauskunft – ' + p.name);
            const activeW = p.warrants.filter(w => w.aktiv == 1);
            const openFines = p.fines.filter(f => f.bezahlt == 0);
            main.innerHTML = `
                ${activeW.length ? `<div class="alertbar"><i class="fa-solid fa-handcuffs"></i>${activeW.length} aktive${activeW.length > 1 ? '' : 'r'} Haftbefehl${activeW.length > 1 ? 'e' : ''} – Person festnehmen</div>` : ''}
                ${p.dangerous ? '<div class="alertbar amber"><i class="fa-solid fa-triangle-exclamation"></i>Eigensicherung beachten: als gewaltbereit/bewaffnet vermerkt</div>' : ''}
                <div class="person-head">
                    <div class="mug" style="${p.photo ? `background-image:url('${esc(p.photo)}')` : ''}">${p.photo ? '' : '<i class="fa-solid fa-user"></i>'}</div>
                    <div style="flex:1">
                        <h2 class="h">${esc(p.name)}</h2>
                        <div class="lead">geboren am ${esc(p.dateofbirth || '–')}</div>
                        <div class="afis-line">${p.afis ? `<span class="tag blue" title="Erfasst von ${esc(p.afis.erfasst_von || '–')}"><i class="fa-solid fa-fingerprint"></i>AFIS erfasst · ${fmtDate(p.afis.erfasst_am)}${p.afis.anzahl > 1 ? ` · ${p.afis.anzahl}×` : ''}</span>` : '<span class="tag"><i class="fa-solid fa-fingerprint"></i>nicht im AFIS</span>'}</div>
                        <div class="btns" style="margin-top:14px">
                            <button class="btn primary" data-a="warrant"><i class="fa-solid fa-gavel"></i>Haftbefehl</button>
                            <button class="btn" data-a="fine"><i class="fa-solid fa-receipt"></i>Bußgeld</button>
                            <button class="btn" data-a="record"><i class="fa-solid fa-folder-plus"></i>Akte anlegen</button>
                            <button class="btn" data-a="bolo"><i class="fa-solid fa-bullhorn"></i>Zur Fahndung</button>
                        </div>
                    </div>
                </div>
                <div class="kv">
                    <div>Geschlecht</div><div>${p.sex === 'm' ? 'männlich' : p.sex === 'f' ? 'weiblich' : esc(p.sex || '–')}</div>
                    <div>Größe</div><div>${p.height ? esc(p.height) + ' cm' : '–'}</div>
                    <div>Telefon</div><div>${esc(p.phone || '–')}</div>
                    <div>Beschäftigung</div><div>${esc(p.job || '–')}</div>
                    <div>Lizenzen</div><div>${p.licenses.length ? p.licenses.map(l => `<span class="tag blue" style="margin:0 4px 4px 0">${esc(l.label)}</span>`).join('') : 'keine'}</div>
                    <div>Offene Bußgelder</div><div>${openFines.length ? `<span class="tag red">${money(openFines.reduce((s, f) => s + f.betrag, 0))}</span>` : 'keine'}</div>
                </div>

                <h3 class="h">Vermerke</h3>
                <div class="field"><textarea class="txt" data-f="notes" placeholder="Interne Vermerke zur Person">${esc(p.notes)}</textarea></div>
                <div class="grid2">
                    <div class="field"><label>Lichtbild (Bild-Link, https://)</label><input class="inp" data-f="photo" value="${esc(p.photo)}"></div>
                    <div class="field"><label>Eigensicherung</label><label style="display:flex;gap:8px;align-items:center;height:36px;font-weight:500;color:var(--ink)"><input type="checkbox" data-f="dangerous" ${p.dangerous ? 'checked' : ''}> gewaltbereit / bewaffnet</label></div>
                </div>
                <button class="btn primary" data-a="save"><i class="fa-solid fa-floppy-disk"></i>Vermerke speichern</button>

                <h3 class="h">Haftbefehle <span class="count">${p.warrants.length}</span></h3>
                ${p.warrants.length ? `<table class="tbl"><tr><th>Datum</th><th>Grund</th><th>Ausgestellt von</th><th>Status</th><th></th></tr>${p.warrants.map(w => `<tr><td>${fmtDate(w.erstellt_am)}</td><td>${esc(w.grund)}</td><td>${esc(w.erstellt_von)}</td><td>${w.aktiv == 1 ? '<span class="tag red">aktiv</span>' : '<span class="tag">erledigt</span>'}</td><td style="width:50px"><button class="btn small" data-print="haftbefehl:${w.id}" title="Ausdrucken"><i class="fa-solid fa-print"></i></button></td></tr>`).join('')}</table>` : '<p class="lead">Keine Haftbefehle.</p>'}

                <h3 class="h">Akten <span class="count">${p.records.length}</span></h3>
                ${p.records.length ? `<table class="tbl">${p.records.map(r => `<tr class="click" data-rec="${r.id}"><td style="width:70px">#${r.id}</td><td>${esc(r.titel)}</td><td><span class="tag">${esc(r.typ)}</span></td><td style="width:140px">${fmtDate(r.erstellt_am)}</td></tr>`).join('')}</table>` : '<p class="lead">Keine Akten vorhanden.</p>'}

                <h3 class="h">Bußgelder <span class="count">${p.fines.length}</span></h3>
                ${p.fines.length ? `<table class="tbl"><tr><th>Datum</th><th>Tatbestand</th><th>Betrag</th><th></th></tr>${p.fines.map(f => `<tr><td style="width:140px">${fmtDate(f.erstellt_am)}</td><td>${esc(f.grund)}</td><td style="width:110px">${money(f.betrag)}</td><td style="width:90px">${f.bezahlt == 1 ? '<span class="tag green">bezahlt</span>' : '<span class="tag red">offen</span>'}</td><td style="width:50px"><button class="btn small" data-print="bussgeld:${f.id}" title="Ausdrucken"><i class="fa-solid fa-print"></i></button></td></tr>`).join('')}</table>` : '<p class="lead">Keine Bußgelder.</p>'}

                <h3 class="h">Fahrzeuge <span class="count">${p.vehicles.length}</span></h3>
                ${p.vehicles.length ? `<table class="tbl">${p.vehicles.map(v => `<tr class="click" data-plate="${esc(v.plate)}"><td style="width:130px"><b>${esc(v.plate)}</b></td><td>${esc(v.modelLabel || '')}</td></tr>`).join('')}</table>` : '<p class="lead">Keine Fahrzeuge zugelassen.</p>'}
            `;
            const person = { identifier: p.identifier, name: p.name };
            main.querySelector('[data-a="save"]').onclick = async () => {
                const ok = await api('savePerson', {
                    identifier: p.identifier,
                    notes: main.querySelector('[data-f="notes"]').value,
                    photo: main.querySelector('[data-f="photo"]').value.trim(),
                    dangerous: main.querySelector('[data-f="dangerous"]').checked,
                });
                if (ok) { toast('Gespeichert', 'Vermerke aktualisiert.', 'success'); load(p.identifier); }
            };
            main.querySelector('[data-a="warrant"]').onclick = () => warrantDialog(body, person, () => load(p.identifier));
            main.querySelector('[data-a="fine"]').onclick = () => WM.open('bussgeld', { person });
            main.querySelector('[data-a="record"]').onclick = () => WM.open('akten', { newWith: person });
            main.querySelector('[data-a="bolo"]').onclick = async () => {
                const v = await dialog(body, { title: 'Personenfahndung', fields: [{ key: 'beschreibung', label: 'Beschreibung / Hinweise', type: 'textarea', required: true }], confirm: 'Fahndung ausschreiben' });
                if (v && await api('createBolo', { typ: 'person', bezug: p.name, beschreibung: v.beschreibung })) toast('Fahndung', 'Person zur Fahndung ausgeschrieben.', 'success');
            };
            main.querySelectorAll('[data-rec]').forEach(r => r.onclick = () => WM.open('akten', { id: Number(r.dataset.rec) }));
            main.querySelectorAll('[data-plate]').forEach(r => r.onclick = () => WM.open('fahrzeuge', { plate: r.dataset.plate }));
        }

        win.onArgs = a => { if (a.identifier) load(a.identifier); };
        if (args) win.onArgs(args);
        setTimeout(() => input.focus(), 50);
    },
});

function warrantDialog(container, person, done) {
    const back = h(`<div class="modal-back"><div class="modal"><h4>Haftbefehl ausstellen</h4>
        <div class="field"><label>Person</label>
            ${person ? `<div class="chip" style="height:32px">${esc(person.name)}</div>` : '<div class="suggest"><input class="inp" placeholder="Name suchen"></div><div data-picked style="margin-top:6px"></div>'}
        </div>
        <div class="field"><label>Tatvorwurf / Begründung</label><textarea class="txt" rows="4"></textarea></div>
        <div class="btns" style="justify-content:flex-end"><button class="btn" data-x>Abbrechen</button><button class="btn primary" data-ok><i class="fa-solid fa-gavel"></i>Ausstellen</button></div>
    </div></div>`);
    let target = person;
    if (!person) {
        personPicker(back.querySelector('.suggest input'), p => {
            target = p;
            back.querySelector('[data-picked]').innerHTML = `<span class="chip">${esc(p.name)}</span>`;
        });
    }
    back.querySelector('[data-x]').onclick = () => back.remove();
    back.querySelector('[data-ok]').onclick = async () => {
        const grund = back.querySelector('textarea').value.trim();
        if (!target) return toast('Haftbefehl', 'Bitte zuerst eine Person auswählen.', 'warning');
        if (grund.length < 3) return toast('Haftbefehl', 'Bitte den Tatvorwurf angeben.', 'warning');
        if (await api('createWarrant', { identifier: target.identifier, name: target.name, grund })) {
            back.remove();
            toast('Haftbefehl', `Haftbefehl gegen ${target.name} ausgestellt.`, 'success');
            if (done) done();
        }
    };
    container.appendChild(back);
}

/* ================================================================ FAHRZEUGE */
WM.register({
    id: 'fahrzeuge', title: 'Fahrzeugabfrage', icon: 'fa-solid fa-car-side', color: '#0e7c86', w: 960, h: 600,
    render(body, win, args) {
        body.innerHTML = `<div class="split">
            <div class="side"><div class="side-head"><input class="inp" placeholder="Kennzeichen oder Halter" style="text-transform:uppercase"><button class="btn" data-near title="Fahrzeug vor mir abfragen"><i class="fa-solid fa-car-on"></i></button></div><div class="list"><div class="empty"><i class="fa-solid fa-car"></i>Kennzeichen oder Haltername eingeben.</div></div></div>
            <div class="main"><div class="empty" style="margin-top:80px"><i class="fa-solid fa-car-rear"></i>Fahrzeug aus der Liste wählen.</div></div>
        </div>`;
        const input = body.querySelector('.side-head input'), list = body.querySelector('.list'), main = body.querySelector('.main');

        const search = debounce(async () => {
            const q = input.value.trim();
            if (q.length < 2) return;
            const rows = await api('searchVehicles', { query: q }) || [];
            list.innerHTML = rows.length ? '' : '<div class="empty">Kein Fahrzeug gefunden.</div>';
            rows.forEach(r => {
                const row = h(`<div class="row"><div class="row-main"><div class="row-title">${esc(r.plate)}</div><div class="row-sub">${esc(r.modelLabel)} – ${esc(r.ownerName || 'unbekannt')}</div></div>
                    ${r.pd ? '<span class="tag blue">Dienstfahrzeug</span>' : ''}${r.gestohlen == 1 ? '<span class="tag red">gestohlen</span>' : ''}${r.fahndung > 0 ? '<span class="tag amber">Fahndung</span>' : ''}</div>`);
                row.onclick = () => { list.querySelectorAll('.row').forEach(x => x.classList.remove('sel')); row.classList.add('sel'); load(r.plate); };
                list.appendChild(row);
            });
        }, 300);
        input.addEventListener('input', search);
        body.querySelector('[data-near]').onclick = async () => {
            const n = await post('nearbyVehicle');
            if (!n || n.none) return toast('Fahrzeugabfrage', 'Kein Fahrzeug in deiner Nähe (max. 7 m).', 'warning');
            input.value = n.plate;
            load(n.plate);
        };

        async function load(plate) {
            const v = await api('getVehicle', { plate });
            if (!v) return;
            win.setTitle('Fahrzeugabfrage – ' + v.plate);
            const activeBolo = v.bolos.filter(b => b.aktiv == 1);
            main.innerHTML = `
                ${v.pd ? `<div class="alertbar blue"><i class="fa-solid fa-shield-halved"></i><span>Dienstfahrzeug ${esc(S.org.short || '')} – ausgeparkt von <b>${esc(v.pd.callsign || '')} ${esc(v.pd.name || '')}</b> um ${fmtTime(v.pd.since)} (${esc(v.pd.garage || '')})</span></div>` : ''}
                ${v.stolen ? '<div class="alertbar"><i class="fa-solid fa-car-burst"></i>Fahrzeug als gestohlen gemeldet</div>' : ''}
                ${activeBolo.length ? `<div class="alertbar amber"><i class="fa-solid fa-bullhorn"></i>Zur Fahndung ausgeschrieben: ${esc(activeBolo[0].beschreibung || '')}</div>` : ''}
                <h2 class="h">${esc(v.plate)}</h2>
                <div class="lead" style="margin-bottom:16px">${esc(v.modelLabel)}</div>
                <div class="kv">
                    <div>Halter</div><div><a href="#" data-owner style="color:var(--blue);font-weight:600">${esc(v.ownerName || 'unbekannt')}</a></div>
                    <div>Standort laut Register</div><div>${v.pd ? 'im Dienst' : v.stored ? 'in Garage abgestellt' : 'im Straßenverkehr'}</div>
                </div>
                <div data-gps></div>
                <h3 class="h">Vermerke</h3>
                <div class="field"><textarea class="txt" data-f="notes" placeholder="Vermerke zum Fahrzeug">${esc(v.notes)}</textarea></div>
                <label style="display:flex;gap:8px;align-items:center;margin-bottom:14px"><input type="checkbox" data-f="stolen" ${v.stolen ? 'checked' : ''}> als gestohlen markieren</label>
                <div class="btns">
                    <button class="btn primary" data-a="save"><i class="fa-solid fa-floppy-disk"></i>Speichern</button>
                    <button class="btn" data-a="bolo"><i class="fa-solid fa-bullhorn"></i>Zur Fahndung ausschreiben</button>
                </div>`;
            main.querySelector('[data-owner]').onclick = e => { e.preventDefault(); if (v.owner) WM.open('personen', { identifier: v.owner }); };
            if (!v.pd) gpsBlock(main.querySelector('[data-gps]'), v.plate);
            main.querySelector('[data-a="save"]').onclick = async () => {
                if (await api('saveVehicle', { plate: v.plate, notes: main.querySelector('[data-f="notes"]').value, stolen: main.querySelector('[data-f="stolen"]').checked }))
                    toast('Gespeichert', 'Fahrzeugvermerke aktualisiert.', 'success');
            };
            main.querySelector('[data-a="bolo"]').onclick = async () => {
                const d = await dialog(body, { title: 'Fahrzeugfahndung ' + v.plate, fields: [{ key: 'beschreibung', label: 'Grund / Hinweise', type: 'textarea', required: true }], confirm: 'Ausschreiben' });
                if (d && await api('createBolo', { typ: 'fahrzeug', bezug: v.plate, beschreibung: d.beschreibung })) { toast('Fahndung', v.plate + ' ausgeschrieben.', 'success'); load(v.plate); }
            };
        }
        win.onArgs = a => { if (a.plate) { input.value = a.plate; load(a.plate); } };
        if (args) win.onArgs(args);
        setTimeout(() => input.focus(), 50);
    },
});

/* ---------------------------------------------------------------- Fahrzeugortung (GPS-Sender) */
const GPS_RESULT = { geortet: 'geortet', ausgebaut: 'Sender ausgebaut', kein_signal: 'kein Signal', kein_sender: 'kein Sender' };
async function gpsBlock(el, plate) {
    if (!el) return;
    const g = await api('gpsInfo', { plate }, true);
    if (!g || g.state === undefined) { el.innerHTML = ''; return; }
    const state = g.state === 'aktiv' ? '<span class="tag green">aktiv</span>'
        : g.state === 'ausgebaut' ? `<span class="tag red">ausgebaut</span> <span class="row-sub" style="display:inline">seit ${fmtDate(g.since)}</span>`
        : '<span class="tag">kein Sender</span>';
    el.innerHTML = `<h3 class="h">GPS-Ortung</h3>
        <div class="kv" style="margin-bottom:10px">
            <div>GPS-Sender</div><div>${state}</div>
            ${g.last ? `<div>Letzte Ortung</div><div>${fmtDate(g.last.zeit)} · ${esc(g.last.name || '')} · ${esc(GPS_RESULT[g.last.ergebnis] || g.last.ergebnis)}</div>` : ''}
        </div>
        <div data-gps-res></div>
        ${g.canTrack ? `<div class="btns" style="margin-bottom:16px"><button class="btn" data-gps-go ${g.state === 'keiner' ? 'disabled' : ''}><i class="fa-solid fa-satellite-dish"></i>Fahrzeug orten</button></div>` : ''}`;
    const btn = el.querySelector('[data-gps-go]');
    if (!btn) return;
    btn.onclick = async () => {
        btn.disabled = true;
        const res = el.querySelector('[data-gps-res]');
        res.innerHTML = '<div class="alertbar blue"><i class="fa-solid fa-satellite-dish"></i><span>Signal wird gesucht …</span></div>';
        const r = await api('gpsLocate', { plate });
        setTimeout(() => { btn.disabled = false; }, 3000);
        if (!r) { res.innerHTML = ''; return; }
        if (!r.found) {
            res.innerHTML = `<div class="alertbar${r.removed ? '' : ' amber'}"><i class="fa-solid fa-signal"></i><span>${esc(r.reason)}${r.since ? ` (seit ${fmtDate(r.since)})` : ''}</span></div>`;
            return;
        }
        const shown = await post('gpsShow', r);
        const street = shown && shown.street ? shown.street : 'unbekannte Straße';
        res.innerHTML = `<div class="alertbar green"><i class="fa-solid fa-location-crosshairs"></i><span>Signal empfangen: <b>${esc(street)}</b>${r.speed > 3 ? ` · ${r.speed} km/h` : ' · steht'} – Wegpunkt gesetzt${r.follow ? `, wird ${Math.round(r.follow / 60 * 10) / 10} Min. verfolgt` : ''}.</span></div>`;
        toast('Fahrzeugortung', plate + ': ' + street, 'success');
    };
}

/* ================================================================ AKTEN */
const RECORD_TEMPLATES = {
    'Einsatzbericht': 'Einsatzanlass:\n\nEintreffen vor Ort (Uhrzeit):\n\nLage bei Eintreffen:\n\nGetroffene Maßnahmen:\n\nErgebnis / Verbleib:\n',
    'Festnahme': 'Festnahmegrund:\n\nOrt und Uhrzeit der Festnahme:\n\nBelehrung erfolgt (Uhrzeit, durch):\n\nDurchsuchung / sichergestellte Gegenstände:\n\nVerbleib der Person:\n',
    'Verkehrsunfall': 'Unfallort:\n\nBeteiligte Fahrzeuge (Kennzeichen):\n\nHergang laut Beteiligten:\n\nPersonenschaden:\n\nSachschaden:\n\nMaßnahmen:\n',
    'Ermittlung': 'Tatvorwurf:\n\nSachverhalt:\n\nErmittlungsansätze:\n\nZeugen:\n\nBeweismittel (Asservate):\n\nStand der Ermittlungen:\n',
    'Anzeige': 'Anzeigenerstatter:\n\nTatzeit / Tatort:\n\nSchilderung:\n\nSchaden:\n',
    'Durchsuchung': 'Rechtsgrundlage / Anordnung:\n\nDurchsuchtes Objekt:\n\nAnwesende Personen:\n\nAufgefundene Gegenstände:\n',
};

WM.register({
    id: 'akten', title: 'Akten & Berichte', icon: 'fa-solid fa-folder-open', color: '#6b4fbb', w: 1120, h: 720,
    render(body, win, args) {
        body.innerHTML = `<div class="split">
            <div class="side"><div class="side-head"><input class="inp" placeholder="Akten durchsuchen"><button class="btn primary" data-new title="Neue Akte"><i class="fa-solid fa-plus"></i></button></div><div class="list"></div></div>
            <div class="main"></div>
        </div>`;
        const input = body.querySelector('.side-head input'), list = body.querySelector('.list'), main = body.querySelector('.main');
        let currentId = null;

        async function refresh() {
            const rows = await api('listRecords', { query: input.value.trim() }) || [];
            list.innerHTML = rows.length ? '' : '<div class="empty"><i class="fa-regular fa-folder"></i>Noch keine Akten. Mit „+“ die erste anlegen.</div>';
            rows.forEach(r => {
                const row = h(`<div class="row ${currentId === r.id ? 'sel' : ''}"><div class="row-main"><div class="row-title">#${r.id} ${esc(r.titel)}</div><div class="row-sub">${esc(r.typ)} – ${esc(r.erstellt_von || '')}, ${fmtDate(r.erstellt_am)}</div></div></div>`);
                row.onclick = () => open(r.id);
                list.appendChild(row);
            });
        }
        input.addEventListener('input', debounce(refresh, 300));
        body.querySelector('[data-new]').onclick = () => editor(null);

        async function open(id) {
            const r = await api('getRecord', { id });
            if (r) editor(r);
        }

        function editor(rec, preset = {}) {
            currentId = rec ? rec.id : null;
            list.querySelectorAll('.row').forEach(x => x.classList.remove('sel'));
            const data = rec || { titel: '', typ: S.recordTypes[0], inhalt: '', personen: preset.personen || [], beamte: [S.me.callsign ? `${S.me.callsign} ${S.me.name}` : S.me.name], beweise: [] };
            win.setTitle(rec ? `Akte #${rec.id}` : 'Neue Akte');
            main.innerHTML = `
                <h2 class="h">${rec ? 'Akte #' + rec.id : 'Neue Akte'}</h2>
                <div class="lead" style="margin-bottom:16px">${rec ? `angelegt von ${esc(rec.erstellt_von)} am ${fmtDate(rec.erstellt_am)}, zuletzt geändert ${fmtDate(rec.geaendert_am)}` : 'Wird beim Speichern mit deinem Namen angelegt.'}</div>
                <div class="grid2">
                    <div class="field"><label>Titel</label><input class="inp" data-f="titel" value="${esc(data.titel)}" placeholder="z. B. Ladendiebstahl Legion Square"></div>
                    <div class="field"><label>Art</label><select class="sel-inp" data-f="typ">${S.recordTypes.map(t => `<option ${t === data.typ ? 'selected' : ''}>${esc(t)}</option>`).join('')}</select></div>
                </div>
                <div class="field"><label>Beteiligte Personen</label><div class="suggest"><div class="chips" data-chips="personen"><input placeholder="Name suchen und auswählen"></div></div></div>
                <div class="field"><label>Beteiligte Beamte</label><div class="chips" data-chips="beamte"><input placeholder="Rufname/Name eintippen, Enter"></div></div>
                <div class="field"><label>Asservate</label><div class="chips" data-chips="beweise"><input placeholder="Asservatnummer (B-XXXXX), Enter"></div></div>
                <div class="field"><label style="display:flex;align-items:center">Sachverhalt <button class="btn small" data-tpl style="margin-left:auto">Gliederung einfügen</button></label>
                    <textarea class="txt" data-f="inhalt" style="min-height:260px">${esc(data.inhalt || '')}</textarea></div>
                <div class="btns">
                    <button class="btn primary" data-save><i class="fa-solid fa-floppy-disk"></i>Akte speichern</button>
                    ${rec ? `<button class="btn" data-print="akte:${rec.id}"><i class="fa-solid fa-print"></i>Ausdrucken</button>` : ''}
                    ${rec && S.me.canDelete ? '<button class="btn danger" data-del><i class="fa-solid fa-trash"></i>Löschen</button>' : ''}
                </div>`;

            const state = { personen: [...data.personen], beamte: [...data.beamte], beweise: [...data.beweise] };
            const chipBox = key => main.querySelector(`[data-chips="${key}"]`);
            function drawChips(key, labelFn, clickFn) {
                const box = chipBox(key);
                box.querySelectorAll('.chip').forEach(c => c.remove());
                const inp = box.querySelector('input');
                state[key].forEach((item, i) => {
                    const c = h(`<span class="chip" ${clickFn ? 'style="cursor:pointer"' : ''}>${esc(labelFn(item))}<button title="Entfernen"><i class="fa-solid fa-xmark"></i></button></span>`);
                    c.querySelector('button').onclick = e => { e.stopPropagation(); state[key].splice(i, 1); drawChips(key, labelFn, clickFn); };
                    if (clickFn) c.onclick = () => clickFn(item);
                    box.insertBefore(c, inp);
                });
            }
            const draw = () => {
                drawChips('personen', p => p.name, p => WM.open('personen', { identifier: p.identifier }));
                drawChips('beamte', b => b);
                drawChips('beweise', b => b, b => WM.open('beweise', { id: b }));
            };
            draw();
            personPicker(chipBox('personen').querySelector('input'), p => {
                if (!state.personen.some(x => x.identifier === p.identifier)) state.personen.push(p);
                draw();
            });
            const enterAdd = (key, transform, validate) => {
                const inp = chipBox(key).querySelector('input');
                inp.addEventListener('keydown', e => {
                    if (e.key !== 'Enter') return;
                    e.preventDefault();
                    const v = transform(inp.value.trim());
                    if (!v) return;
                    if (validate && !validate(v)) return toast('Asservat', 'Format: B-XXXXX', 'warning');
                    if (!state[key].includes(v)) state[key].push(v);
                    inp.value = '';
                    draw();
                });
            };
            enterAdd('beamte', v => v);
            enterAdd('beweise', v => v.toUpperCase(), v => /^B-[A-Z0-9]{5}$/.test(v));

            main.querySelector('[data-tpl]').onclick = () => {
                const ta = main.querySelector('[data-f="inhalt"]');
                const tpl = RECORD_TEMPLATES[main.querySelector('[data-f="typ"]').value] || '';
                ta.value = ta.value ? ta.value + '\n\n' + tpl : tpl;
                ta.focus();
            };
            main.querySelector('[data-save]').onclick = async () => {
                const res = await api('saveRecord', {
                    id: rec ? rec.id : null,
                    titel: main.querySelector('[data-f="titel"]').value,
                    typ: main.querySelector('[data-f="typ"]').value,
                    inhalt: main.querySelector('[data-f="inhalt"]').value,
                    personen: state.personen, beamte: state.beamte, beweise: state.beweise,
                });
                if (res) { toast('Gespeichert', `Akte #${res.id} gespeichert.`, 'success'); currentId = res.id; await refresh(); open(res.id); }
            };
            const del = main.querySelector('[data-del]');
            if (del) del.onclick = async () => {
                if (!await dialog(body, { title: 'Akte löschen?', text: `Akte #${rec.id} wird endgültig gelöscht.`, confirm: 'Endgültig löschen', danger: true })) return;
                if (await api('deleteRecord', { id: rec.id })) { toast('Gelöscht', `Akte #${rec.id} gelöscht.`, 'success'); refresh(); editor(null); }
            };
        }

        win.onArgs = a => {
            if (a.id) open(a.id);
            else if (a.newWith) editor(null, { personen: [a.newWith] });
        };
        refresh();
        if (args) win.onArgs(args); else editor(null);
    },
});

/* ================================================================ FAHNDUNG */
WM.register({
    id: 'fahndung', title: 'Haftbefehle & Fahndung', icon: 'fa-solid fa-bullhorn', color: '#c73a3f', w: 1000, h: 620,
    render(body, win) {
        body.innerHTML = `<div class="col">
            <div class="tabs"><button class="tab on" data-t="warrants">Haftbefehle</button><button class="tab" data-t="bolos">Fahndungen</button>
                <div style="margin-left:auto;display:flex;align-items:center;gap:8px"><label style="font-size:13px;display:flex;gap:6px;align-items:center"><input type="checkbox" data-old> erledigte zeigen</label><button class="btn primary small" data-new><i class="fa-solid fa-plus"></i>Neu</button></div></div>
            <div class="main"></div></div>`;
        const main = body.querySelector('.main');
        let tab = 'warrants', data = { warrants: [], bolos: [] };

        async function refresh() {
            data = await api('listWanted') || data;
            draw();
        }
        function draw() {
            const showOld = body.querySelector('[data-old]').checked;
            body.querySelectorAll('.tab').forEach(t => t.classList.toggle('on', t.dataset.t === tab));
            const rows = data[tab].filter(r => showOld || r.aktiv == 1);
            if (!rows.length) { main.innerHTML = `<div class="empty"><i class="fa-solid fa-shield-halved"></i>${tab === 'warrants' ? 'Keine aktiven Haftbefehle.' : 'Keine aktiven Fahndungen.'}</div>`; return; }
            if (tab === 'warrants') {
                main.innerHTML = `<table class="tbl"><tr><th>Person</th><th>Tatvorwurf</th><th>Ausgestellt</th><th>Status</th><th></th></tr>${rows.map(w => `
                    <tr><td><a href="#" data-p="${esc(w.identifier)}" style="color:var(--blue);font-weight:600">${esc(w.name)}</a></td><td>${esc(w.grund)}</td>
                    <td style="width:170px">${fmtDate(w.erstellt_am)}<div class="row-sub">${esc(w.erstellt_von)}</div></td>
                    <td style="width:90px">${w.aktiv == 1 ? '<span class="tag red">aktiv</span>' : '<span class="tag">erledigt</span>'}</td>
                    <td style="width:250px"><div class="btns"><button class="btn small" data-print="haftbefehl:${w.id}" title="Ausdrucken"><i class="fa-solid fa-print"></i></button>${w.aktiv == 1 ? `<button class="btn small" data-done="${w.id}">Vollstreckt</button>` : `<button class="btn small" data-reopen="${w.id}">Reaktivieren</button>`}
                    ${S.me.canDelete ? `<button class="btn small danger" data-del="${w.id}"><i class="fa-solid fa-trash"></i></button>` : ''}</div></td></tr>`).join('')}</table>`;
                main.querySelectorAll('[data-p]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('personen', { identifier: a.dataset.p }); });
                main.querySelectorAll('[data-done]').forEach(b => b.onclick = async () => { if (await api('setWarrant', { id: Number(b.dataset.done), aktiv: false })) refresh(); });
                main.querySelectorAll('[data-reopen]').forEach(b => b.onclick = async () => { if (await api('setWarrant', { id: Number(b.dataset.reopen), aktiv: true })) refresh(); });
                main.querySelectorAll('[data-del]').forEach(b => b.onclick = async () => {
                    if (await dialog(body, { title: 'Haftbefehl löschen?', confirm: 'Löschen', danger: true }) && await api('deleteWarrant', { id: Number(b.dataset.del) })) refresh();
                });
            } else {
                main.innerHTML = `<table class="tbl"><tr><th>Art</th><th>Bezug</th><th>Beschreibung</th><th>Ausgeschrieben</th><th></th></tr>${rows.map(b => `
                    <tr><td style="width:100px"><span class="tag ${b.typ === 'fahrzeug' ? 'blue' : 'amber'}">${b.typ === 'fahrzeug' ? 'Fahrzeug' : 'Person'}</span></td>
                    <td style="width:150px"><b>${esc(b.bezug)}</b></td><td>${esc(b.beschreibung)}</td>
                    <td style="width:170px">${fmtDate(b.erstellt_am)}<div class="row-sub">${esc(b.erstellt_von)}</div></td>
                    <td style="width:120px">${b.aktiv == 1 ? `<button class="btn small" data-off="${b.id}">Erledigt</button>` : '<span class="tag">erledigt</span>'}</td></tr>`).join('')}</table>`;
                main.querySelectorAll('[data-off]').forEach(btn => btn.onclick = async () => { if (await api('setBolo', { id: Number(btn.dataset.off), aktiv: false })) refresh(); });
            }
        }
        body.querySelectorAll('.tab').forEach(t => t.onclick = () => { tab = t.dataset.t; draw(); });
        body.querySelector('[data-old]').onchange = draw;
        body.querySelector('[data-new]').onclick = async () => {
            if (tab === 'warrants') return warrantDialog(body, null, refresh);
            const d = await dialog(body, { title: 'Neue Fahndung', fields: [
                { key: 'typ', label: 'Art', type: 'select', options: [{ value: 'fahrzeug', label: 'Fahrzeug' }, { value: 'person', label: 'Person' }] },
                { key: 'bezug', label: 'Kennzeichen bzw. Name', required: true },
                { key: 'beschreibung', label: 'Beschreibung / Grund', type: 'textarea', required: true },
            ], confirm: 'Ausschreiben' });
            if (d && await api('createBolo', d)) refresh();
        };
        refresh();
    },
});

/* ================================================================ BUSSGELD */
WM.register({
    id: 'bussgeld', title: 'Bußgeldkatalog', icon: 'fa-solid fa-receipt', color: '#c27c0e', w: 1040, h: 700,
    render(body, win, args) {
        body.innerHTML = `<div class="split">
            <div class="side">
                <div style="padding:14px;border-bottom:1px solid var(--line)">
                    <div class="field" style="margin:0"><label>Betroffene Person</label><div class="suggest"><input class="inp" placeholder="Name suchen"></div></div>
                    <div data-target style="margin-top:10px"></div>
                </div>
                <div style="padding:12px 12px 6px;font-weight:600;font-size:13px;color:var(--ink-2)">Zuletzt verhängt</div>
                <div class="list" data-recent></div>
            </div>
            <div class="main" data-cat></div>
        </div>`;
        let target = null;
        const selected = new Set();
        const cat = body.querySelector('[data-cat]');
        const targetBox = body.querySelector('[data-target]');

        const drawTarget = () => {
            targetBox.innerHTML = target ? `<div class="row sel" style="border-radius:6px;cursor:default"><div class="row-main"><div class="row-title">${esc(target.name)}</div><div class="row-sub">ausgewählt</div></div><button class="btn small" data-clear><i class="fa-solid fa-xmark"></i></button></div>` : '<p class="lead" style="font-size:13px">Noch keine Person ausgewählt.</p>';
            const c = targetBox.querySelector('[data-clear]');
            if (c) c.onclick = () => { target = null; drawTarget(); };
        };
        personPicker(body.querySelector('.suggest input'), p => { target = p; drawTarget(); });

        // Ab 5.3: Katalog kann aus dem Gesetzbuch kommen (viele Tatbestände) → Suche, Spannen mit Betragsfeld
        const fineByLabel = {};
        S.fines.forEach(c => c.items.forEach(it => (fineByLabel[it.label] = it)));
        const hasRange = it => it && it.min != null && it.max != null;
        const amtText = it => hasRange(it) ? (it.min > 0 ? `${money(it.min)} – ${money(it.max)}` : `bis ${money(it.max)}`) : money(it.amount);
        cat.innerHTML = `<div class="fine-search"><i class="fa-solid fa-magnifying-glass"></i><input class="inp" data-fq placeholder="${esc(t('Tatbestand oder § suchen …'))}"></div>
            <div data-fl>${S.fines.map((c, ci) => `<div class="fine-cat"><h3 class="h" style="margin-top:${ci ? 18 : 0}px">${esc(c.category)}</h3>
            ${c.items.map(it => `<div class="fine-item" data-label="${esc(it.label)}" data-amt="${it.amount}"><span class="box"><i class="fa-solid fa-check"></i></span><span class="fl">${esc(it.label)}${it.fs ? ' <span class="tag amber">FS</span>' : ''}${it.ws ? ' <span class="tag amber">WS</span>' : ''}</span>${hasRange(it) ? `<input class="inp fine-amt" type="number" min="${Math.max(1, it.min)}" max="${it.max}" value="${it.max}" title="${esc(amtText(it))}">` : ''}<span class="amt">${amtText(it)}</span></div>`).join('')}</div>`).join('')}
            <div class="empty" data-fnone style="display:none">${esc(t('Nichts gefunden.'))}</div></div>
            <div class="field" style="margin-top:10px"><label>Ergänzung (optional)</label><input class="inp" data-note placeholder="z. B. Ort, Kennzeichen"></div>
            <div class="fine-total"><div><div class="lead" style="font-size:12px">Gesamtbetrag</div><div class="sum" data-sum>0 $</div></div><div style="flex:1"></div><label style="display:flex;gap:8px;align-items:center;font-size:13.5px;color:var(--ink-2)"><input type="checkbox" data-autoprint checked>Bescheid ausdrucken</label><button class="btn primary" data-issue style="height:42px;padding:0 20px"><i class="fa-solid fa-stamp"></i>Bußgeld verhängen</button></div>`;

        const amountOf = i => {
            const it = fineByLabel[i.dataset.label], inp = i.querySelector('.fine-amt');
            if (!hasRange(it) || !inp) return Number(i.dataset.amt);
            return Math.max(Math.max(1, it.min), Math.min(it.max, Math.round(Number(inp.value) || it.max)));
        };
        const updateSum = () => {
            let sum = 0;
            cat.querySelectorAll('.fine-item.on').forEach(i => sum += amountOf(i));
            cat.querySelector('[data-sum]').textContent = money(sum);
        };
        const setOn = (i, on) => {
            i.classList.toggle('on', on);
            if (on) selected.add(i.dataset.label); else selected.delete(i.dataset.label);
        };
        cat.querySelectorAll('.fine-item').forEach(i => i.onclick = e => {
            if (e.target.closest('.fine-amt')) return;
            setOn(i, !i.classList.contains('on'));
            updateSum();
        });
        cat.querySelectorAll('.fine-amt').forEach(inp => {
            inp.oninput = updateSum;
            inp.onchange = () => { inp.value = amountOf(inp.closest('.fine-item')); updateSum(); };
        });
        cat.querySelector('[data-fq]').oninput = e => {
            const words = e.target.value.toLowerCase().split(/\s+/).filter(Boolean);
            let any = false;
            cat.querySelectorAll('.fine-cat').forEach(c => {
                let vis = 0;
                c.querySelectorAll('.fine-item').forEach(i => { const ok = !words.length || words.every(w => i.dataset.label.toLowerCase().includes(w)) || i.classList.contains('on'); i.style.display = ok ? '' : 'none'; if (ok) vis++; });
                c.style.display = vis ? '' : 'none'; if (vis) any = true;
            });
            cat.querySelector('[data-fnone]').style.display = any ? 'none' : '';
        };

        async function recent() {
            const rows = await api('listFines', {}, true) || [];
            const box = body.querySelector('[data-recent]');
            box.innerHTML = rows.length ? '' : '<div class="empty">Noch keine Bußgelder.</div>';
            rows.slice(0, 30).forEach(f => box.appendChild(h(`<div class="row"><div class="row-main"><div class="row-title">${esc(f.name)} – ${money(f.betrag)}</div><div class="row-sub">${esc(f.grund)}</div></div>${f.bezahlt == 1 ? '<span class="tag green">bezahlt</span>' : '<span class="tag red">offen</span>'}<button class="btn small" data-print="bussgeld:${f.id}" title="Ausdrucken"><i class="fa-solid fa-print"></i></button></div>`)));
        }

        cat.querySelector('[data-issue]').onclick = async () => {
            if (!target) return toast('Bußgeld', 'Bitte zuerst die betroffene Person auswählen.', 'warning');
            if (!selected.size) return toast('Bußgeld', 'Mindestens einen Tatbestand auswählen.', 'warning');
            const amounts = {};
            cat.querySelectorAll('.fine-item.on').forEach(i => { if (hasRange(fineByLabel[i.dataset.label])) amounts[i.dataset.label] = amountOf(i); });
            const res = await api('issueFine', { identifier: target.identifier, name: target.name, items: [...selected], amounts, note: cat.querySelector('[data-note]').value });
            if (!res) return;
            toast('Bußgeld verhängt', res.paid ? `${money(res.total)} wurden eingezogen.` : res.online ? `${money(res.total)} offen – Konto nicht gedeckt.` : `${money(res.total)} offen – wird beim nächsten Login eingezogen.`, res.paid ? 'success' : 'warning');
            if (res.id && cat.querySelector('[data-autoprint]').checked) printDoc('bussgeld', res.id);
            selected.clear();
            cat.querySelectorAll('.fine-item.on').forEach(i => i.classList.remove('on'));
            cat.querySelector('[data-note]').value = '';
            updateSum();
            recent();
        };

        win.onArgs = a => {
            if (a.person) { target = a.person; drawTarget(); }
            if (a.fine) {
                const i = [...cat.querySelectorAll('.fine-item')].find(x => x.dataset.label === a.fine);
                if (i) { setOn(i, true); updateSum(); i.scrollIntoView({ block: 'center' }); i.classList.add('flash'); setTimeout(() => i.classList.remove('flash'), 1400); }
                else toast('Bußgeld', t('Dieser Tatbestand ist nicht im Bußgeldkatalog.'), 'warning');
            }
        };
        drawTarget();
        recent();
        if (args) win.onArgs(args);
    },
});

/* ================================================================ BEWEISMITTEL */
const EV_STATUS = {
    gesichert: ['Gesichert', 'blue'], labor: ['Im Labor', 'amber'], ausgewertet: ['Ausgewertet', 'green'], abgeholt: ['Ausgewertet, abgeholt', ''],
};
const EV_TYPE = {
    casing: ['Patronenhülse', 'fa-solid fa-crosshairs'], projectile: ['Projektil', 'fa-solid fa-bullseye'], blood: ['Blutspur', 'fa-solid fa-droplet'],
    fingerprint: ['Fingerabdruck', 'fa-solid fa-fingerprint'], paint: ['Lacksplitter', 'fa-solid fa-car-burst'], gsr: ['Schmauchspuren', 'fa-solid fa-hand-sparkles'],
};

WM.register({
    id: 'beweise', title: 'Asservate & Labor', icon: 'fa-solid fa-box-archive', color: '#8d6a3f', w: 1180, h: 800,
    render(body, win, args) {
        body.innerHTML = `<div class="split">
            <div class="side"><div class="side-head"><input class="inp" placeholder="Asservat, Fundort, Beamter"><button class="btn" data-r title="Aktualisieren"><i class="fa-solid fa-rotate"></i></button></div><div class="list"></div></div>
            <div class="main"><div class="ev-intro">
                <div class="empty" style="padding-bottom:10px"><i class="fa-solid fa-flask"></i>Spuren sichern, im Labor abgeben – das Gutachten erscheint hier.</div>
                <div class="ev-howto">
                    <div><i class="fa-solid fa-crosshairs"></i><b>Hülsen, Projektile, Blut, Lack</b><span>Mit der Taschenlampe zielen – Spuren leuchten im Lichtkegel auf. Mit leerer Beweistüte sichern.</span></div>
                    <div><i class="fa-solid fa-fingerprint"></i><b>Fingerabdrücke</b><span>Daktyloskopie-Koffer am Fahrzeug benutzen. Nur wer ohne Handschuhe Türgriff, Lenkrad oder Kofferraum angefasst hat, hinterlässt Abdrücke.</span></div>
                    <div><i class="fa-solid fa-hand-sparkles"></i><b>Schmauchspuren</b><span>Abriebset an einer Person benutzen. Nachweisbar nach dem Schießen, bis die Hände im Wasser waren.</span></div>
                    <div><i class="fa-solid fa-id-card"></i><b>AFIS</b><span>Fingerabdruckscanner identifiziert eine Person und nimmt sie in die Datenbank auf – erst dann gibt es Treffer.</span></div>
                </div></div></div>
        </div>`;
        const input = body.querySelector('.side-head input'), list = body.querySelector('.list'), main = body.querySelector('.main');
        let current = null, dispose3d = null, mode3d = 'obj';
        const stop3d = () => { if (dispose3d) { dispose3d(); dispose3d = null; } };
        win.cleanup.push(stop3d);
        main.addEventListener('click', ev => { const b = ev.target.closest('[data-v]'); if (b) mode3d = b.dataset.v; });

        async function refresh() {
            const rows = await api('listEvidence', { query: input.value.trim() }) || [];
            list.innerHTML = rows.length ? '' : '<div class="empty">Noch keine Asservate gesichert.</div>';
            rows.forEach(r => {
                const st = EV_STATUS[r.status] || [r.status, ''];
                const ty = EV_TYPE[r.typ] || [r.typ, 'fa-solid fa-box'];
                const row = h(`<div class="row ${current === r.id ? 'sel' : ''}"><i class="${ty[1]}" style="width:18px;color:var(--ink-2)"></i><div class="row-main"><div class="row-title">${esc(r.id)} – ${ty[0]}</div><div class="row-sub">${esc(r.ort || '')}</div></div><span class="tag ${st[1]}">${st[0]}</span></div>`);
                row.onclick = () => load(r.id);
                list.appendChild(row);
            });
        }
        input.addEventListener('input', debounce(refresh, 300));
        body.querySelector('[data-r]').onclick = () => { refresh(); if (current) load(current); };

        async function load(id) {
            current = id;
            list.querySelectorAll('.row').forEach(r => r.classList.toggle('sel', r.querySelector('.row-title').textContent.startsWith(id)));
            const e = await api('getEvidence', { id });
            if (!e) return;
            const st = EV_STATUS[e.status] || [e.status, ''];
            const ty = EV_TYPE[e.typ] || [e.typ];
            let labInfo = '';
            if (e.status === 'labor') {
                const left = Math.max(0, Math.ceil((e.labor_fertig - e.now) / 60));
                labInfo = `<div class="alertbar amber"><i class="fa-solid fa-hourglass-half"></i>In Auswertung – Ergebnis in ca. ${left} Minute(n)</div>`;
            }
            const res = e.ergebnis;
            stop3d();
            main.innerHTML = `${labInfo}
                <h2 class="h">Asservat ${esc(e.id)}</h2>
                <div class="lead" style="margin-bottom:12px">${ty[0]}${e.caliber ? ', ' + esc(e.caliber) : ''}${e.colorName ? ', ' + esc(e.colorName) : ''}, <span class="tag ${st[1]}">${st[0]}</span></div>
                <div class="v3d">
                    <div class="v3d-tabs"><button class="on" data-v="obj"><i class="fa-solid fa-cube"></i>Beweisstück</button><button data-v="scene"><i class="fa-solid fa-street-view"></i>Tatort 3D</button></div>
                    <div class="v3d-stage" data-stage></div>
                    <div class="v3d-hint" data-hint>Ziehen zum Drehen, Mausrad zum Zoomen</div>
                </div>
                <div class="v3d-legend" data-legend></div>
                <div class="kv">
                    <div>Fundort</div><div>${esc(e.ort || '–')}</div>
                    <div>Koordinaten</div><div>${esc(e.coords || '–')}</div>
                    <div>Gesichert von</div><div>${esc(e.gesichert_von || '–')}, ${fmtDate(e.gesichert_am)}</div>
                    <div>Laborauftrag</div><div>${e.labor_start ? fmtDate(e.labor_start) : 'noch nicht abgegeben'}</div>
                    <div>Akte</div><div>${e.akte ? `<a href="#" data-akte style="color:var(--blue);font-weight:600">Akte #${e.akte}</a>` : 'keiner Akte zugeordnet'}</div>
                </div>
                ${res ? `<h3 class="h"><i class="fa-solid fa-microscope"></i>Kriminaltechnisches Gutachten</h3>
                    ${res.match ? '<div class="alertbar green"><i class="fa-solid fa-circle-check"></i>Verwertbarer Treffer</div>' : ''}
                    <div class="gut-wrap">${Gutachten.render(res, e)}</div>
                    ${res.identifier || res.plate ? `<div class="btns" style="margin-top:12px">${res.identifier ? `<button class="btn primary" data-person><i class="fa-solid fa-id-card"></i>${e.typ === 'paint' ? 'Halter öffnen' : 'Person öffnen'}</button>` : ''}${res.plate ? '<button class="btn" data-plate><i class="fa-solid fa-car"></i>Fahrzeug öffnen</button>' : ''}</div>` : ''}` : ''}
                ${e.matches ? `<h3 class="h"><i class="fa-solid fa-link"></i>Ballistik-Abgleich <span class="count">${e.matches.length}</span></h3>
                    ${e.matches.length ? `<div class="alertbar amber"><i class="fa-solid fa-gun"></i>Dieselbe Waffe wurde an ${e.matches.length} weiteren Stelle${e.matches.length > 1 ? 'n' : ''} abgefeuert</div>
                    <table class="tbl"><tr><th>Asservat</th><th>Spur</th><th>Fundort</th><th>Gesichert</th><th>Akte</th></tr>${e.matches.map(m => `<tr class="click" data-ev="${esc(m.id)}"><td><b>${esc(m.id)}</b></td><td>${(EV_TYPE[m.typ] || [m.typ])[0]}</td><td>${esc(m.ort || '–')}</td><td>${fmtDate(m.gesichert_am)}</td><td>${m.akte ? '#' + m.akte : '–'}</td></tr>`).join('')}</table>`
                    : '<p class="lead">Kein Treffer: Mit dieser Waffe wurde bisher keine andere ausgewertete Hülse oder Kugel verschossen.</p>'}` : ''}
                <div class="btns" style="margin-top:18px"><button class="btn" data-link><i class="fa-solid fa-folder-plus"></i>In neue Akte übernehmen</button></div>`;
            main.querySelectorAll('[data-ev]').forEach(r => r.onclick = () => load(r.dataset.ev));

            // 3D-Ansicht
            const stageEl = main.querySelector('[data-stage]'), legend = main.querySelector('[data-legend]');
            const show = async mode => {
                main.querySelectorAll('[data-v]').forEach(b => b.classList.toggle('on', b.dataset.v === mode));
                stop3d();
                legend.innerHTML = '';
                if (!Ev3D.available()) { stageEl.innerHTML = '<div class="empty">3D-Ansicht wird von diesem Gerät nicht unterstützt.</div>'; return; }
                if (mode === 'obj') {
                    dispose3d = Ev3D.object(stageEl, e);
                    main.querySelector('[data-hint]').textContent = 'Ziehen zum Drehen, Mausrad zum Zoomen';
                } else {
                    const sc = await api('evidenceScene', { id: e.id });
                    if (!sc || current !== e.id) return;
                    dispose3d = Ev3D.crimeScene(stageEl, sc, id => { if (id !== e.id) load(id); });
                    main.querySelector('[data-hint]').textContent = `${sc.items.length} Spur${sc.items.length === 1 ? '' : 'en'} im Umkreis von 45 m. Spurentafel anklicken zum Öffnen`;
                    legend.innerHTML = sc.items.map(i => `<button class="v3d-li ${i.id === e.id ? 'on' : ''}" data-li="${esc(i.id)}"><span class="v3d-num">${i.number}</span>${esc(i.id)} – ${(EV_TYPE[i.typ] || [i.typ])[0]}<small>${fmtTime(i.at)}</small></button>`).join('');
                    legend.querySelectorAll('[data-li]').forEach(b => b.onclick = () => { if (b.dataset.li !== e.id) load(b.dataset.li); });
                }
            };
            main.querySelectorAll('[data-v]').forEach(b => b.onclick = () => show(b.dataset.v));
            show(mode3d);
            const ak = main.querySelector('[data-akte]');
            if (ak) ak.onclick = ev => { ev.preventDefault(); WM.open('akten', { id: e.akte }); };
            const pb = main.querySelector('[data-person]');
            if (pb) pb.onclick = () => WM.open('personen', { identifier: res.identifier });
            const plb = main.querySelector('[data-plate]');
            if (plb) plb.onclick = () => WM.open('fahrzeuge', { plate: res.plate });
            main.querySelector('[data-link]').onclick = () => {
                const w = WM.open('akten', {});
                setTimeout(() => {
                    const inp = w.body.querySelector('[data-chips="beweise"] input');
                    if (inp) { inp.value = e.id; inp.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter' })); }
                }, 120);
            };
        }
        win.on('toast', t => { if (t.title === 'Labor') { refresh(); if (current) load(current); } });
        win.onArgs = a => { if (a.id) load(a.id); };
        refresh();
        if (args) win.onArgs(args);
    },
});

/* ================================================================ DIENSTZEITEN */
WM.register({
    id: 'dienst', title: 'Dienstzeiten', icon: 'fa-solid fa-user-clock', color: '#44617f', w: 900, h: 620,
    render(body, win) {
        body.innerHTML = '<div class="main"><div class="empty">Lade …</div></div>';
        const main = body.querySelector('.main');
        async function load() {
            const d = await api('dutyOverview');
            if (!d) return;
            main.innerHTML = `
                <div class="lead">${d.current ? 'Aktuelle Schicht seit ' + fmtTime(d.current) + ' Uhr' : 'Du bist nicht eingestempelt. Die Stempeluhr steht in der Wache.'}</div>
                <div class="shift-clock" data-clock>${d.current ? fmtDuration(now() - d.current) : '00:00:00'}</div>
                <div class="stat-line"><div><b>${fmtMinutes(d.week)}</b>in den letzten 7 Tagen</div><div><b>${d.mine.length}</b>Schichten (letzte 30)</div><div><b>${money(d.mine.reduce((s, x) => s + (x.gehalt || 0), 0))}</b>Gehalt (letzte 30)</div></div>
                ${d.online ? `<h3 class="h">Jetzt im Dienst <span class="count">${d.online.length}</span></h3>
                    <table class="tbl"><tr><th>Rufname</th><th>Name</th><th>Rang</th><th>Seit</th></tr>${d.online.map(o => `<tr><td><b>${esc(o.callsign || '–')}</b></td><td>${esc(o.name)}</td><td>${esc(o.grade || '')}</td><td>${fmtTime(o.start)} (${fmtMinutes(Math.floor((now() - o.start) / 60))})</td></tr>`).join('')}</table>
                    <h3 class="h">Übersicht 7 Tage</h3>
                    <table class="tbl"><tr><th>Name</th><th>Dienstzeit</th><th>Schichten</th><th>Gehalt</th></tr>${d.all.map(a => `<tr><td>${esc(a.name)}</td><td>${fmtMinutes(a.minuten)}</td><td>${a.schichten}</td><td>${money(a.gehalt)}</td></tr>`).join('')}</table>` : ''}
                <h3 class="h">Meine Schichten</h3>
                ${d.mine.length ? `<table class="tbl"><tr><th>Beginn</th><th>Ende</th><th>Dauer</th><th>Gehalt</th></tr>${d.mine.map(m => `<tr><td>${fmtDate(m.start)}</td><td>${fmtDate(m.ende)}</td><td>${fmtMinutes(m.minuten)}</td><td>${money(m.gehalt)}</td></tr>`).join('')}</table>` : '<p class="lead">Noch keine abgeschlossenen Schichten.</p>'}`;
            win.cleanup.push(() => clearInterval(win._t));
            clearInterval(win._t);
            if (d.current) win._t = setInterval(() => { const c = main.querySelector('[data-clock]'); if (c) c.textContent = fmtDuration(now() - d.current); }, 1000);
        }
        win.on('duty', load);
        load();
    },
});

/* ================================================================ EINSTELLUNGEN */
WM.register({
    id: 'einstellungen', title: 'Einstellungen', icon: 'fa-solid fa-gear', color: '#5c6b7f', w: 640, h: 560,
    render(body) {
        let wallNow = pref('dsp_wall', 'auto');
        if (wallNow === 'auto') wallNow = S.org.wallpaper ? 'w-photo' : '';
        const FLAG = {
            de: '<svg viewBox="0 0 30 20"><rect width="30" height="20" fill="#ffce00"/><rect width="30" height="13.33" fill="#dd0000"/><rect width="30" height="6.67" fill="#000"/></svg>',
            en: `<svg viewBox="0 0 30 20"><rect width="30" height="20" fill="#b22234"/><g fill="#fff">${[1, 3, 5, 7, 9, 11].map(i => `<rect y="${i * 20 / 13}" width="30" height="${20 / 13}"/>`).join('')}</g><rect width="13" height="${20 * 7 / 13}" fill="#3c3b6e"/></svg>`,
            pl: '<svg viewBox="0 0 30 20"><rect width="30" height="20" fill="#dc143c"/><rect width="30" height="10" fill="#fff"/></svg>',
        };
        const langs = (S.i18n && S.i18n.allow !== false && S.i18n.languages) || [];
        body.innerHTML = `<div class="main">
            ${langs.length ? `<h3 class="h no-i18n" style="margin-top:0"><i class="fa-solid fa-language"></i> Sprache · Language · Język</h3>
            <div class="lang-pick no-i18n" data-langs>${langs.map(l => `<button data-lang="${l.code}" class="${I18N.lang === l.code ? 'on' : ''}">${FLAG[l.code] || ''}<span>${esc(l.label)}</span></button>`).join('')}</div>` : ''}
            <h3 class="h" style="${langs.length ? '' : 'margin-top:0'}">Rufname</h3>
            <p class="lead" style="margin-bottom:10px">Erscheint in der Leitstelle, auf der Live-Map und auf dem Funkgerät.</p>
            <div style="display:flex;gap:8px;max-width:360px"><input class="inp" data-cs value="${esc(S.me.callsign || '')}" placeholder="z. B. ADAM-12" maxlength="16"><button class="btn primary" data-save>Speichern</button></div>
            <h3 class="h">Design</h3>
            <div class="wall-pick" data-themes>
                <button data-theme="" style="background:linear-gradient(135deg,#0e1624,#050a13)" class="${pref('dsp_theme') !== 'light' ? 'on' : ''}"><span>Nachtschicht</span></button>
                <button data-theme="light" style="background:linear-gradient(135deg,#f7f9fc,#dfe5ee)" class="${pref('dsp_theme') === 'light' ? 'on' : ''}"><span style="color:#111d30;text-shadow:none">Tagdienst</span></button>
            </div>
            <h3 class="h">Hintergrund</h3>
            <div class="wall-pick" data-walls>
                ${S.org.wallpaper ? `<button data-w="w-photo" style="background:url('${esc(S.org.wallpaper)}') center/cover" class="${wallNow === 'w-photo' ? 'on' : ''}"><span>${esc(S.org.short || 'Dienstbild')}</span></button>` : ''}
                <button data-w="" style="background:radial-gradient(circle at 75% 70%,#1d4a96,#050a13 70%)" class="${wallNow === '' ? 'on' : ''}"><span>Polizeiblau</span></button>
                <button data-w="w-silver" style="background:radial-gradient(circle at 75% 70%,#f2f5f9,#b8c3d2 75%)" class="${wallNow === 'w-silver' ? 'on' : ''}"><span style="color:#111d30;text-shadow:none">Silber</span></button>
                <button data-w="w-dark" style="background:radial-gradient(circle at 75% 70%,#141820,#030406 75%)" class="${wallNow === 'w-dark' ? 'on' : ''}"><span>Schwarz</span></button>
            </div>
            <h3 class="h">Bedienung</h3>
            <div class="kv">
                <div>Desktop</div><div>Doppelklick öffnet Programme und Ordner, Symbole lassen sich verschieben, Rechtsklick zeigt weitere Optionen</div>
                <div>Fenster</div><div>Ziehen an der Titelleiste, Doppelklick maximiert</div>
                <div>Schließen</div><div>Esc oder Ein/Aus-Taste rechts im Dock</div>
                <div>Programme</div><div>Stern-Knopf im Dock öffnet die Übersicht mit Suche</div>
                <div>Bodycam</div><div>F11 an/aus, /bcmarke setzt eine Markierung</div>
                <div>Funkgerät</div><div>Tasten 0–9 setzen den FMS-Status, Pfeiltasten Kanal und Lautstärke</div>
                <div>Spurensuche</div><div>Taschenlampe ausrüsten und zielen, Spuren im Lichtkegel mit E sichern</div>
            </div>
        </div>`;
        body.querySelector('[data-save]').onclick = async () => {
            const res = await api('setCallsign', { callsign: body.querySelector('[data-cs]').value });
            if (res) { S.me.callsign = res.callsign; body.querySelector('[data-cs]').value = res.callsign; toast('Rufname', `Du bist jetzt ${res.callsign}.`, 'success'); updateTray(); }
        };
        body.querySelectorAll('[data-w]').forEach(b => b.onclick = () => {
            body.querySelectorAll('[data-w]').forEach(x => x.classList.remove('on'));
            b.classList.add('on');
            setPref('dsp_wall', b.dataset.w);
            applyWallpaper();
        });
        body.querySelectorAll('[data-lang]').forEach(b => b.onclick = async () => {
            const r = await post('setLang', { lang: b.dataset.lang });
            if (!r || !r.lang) return;
            S.i18n = Object.assign(S.i18n || {}, r);
            I18N.load(r.lang, r.dict);
            body.querySelectorAll('[data-lang]').forEach(x => x.classList.toggle('on', x.dataset.lang === r.lang));
        });
        body.querySelectorAll('[data-theme]').forEach(b => b.onclick = () => {
            body.querySelectorAll('[data-theme]').forEach(x => x.classList.remove('on'));
            b.classList.add('on');
            setPref('dsp_theme', b.dataset.theme);
            applyTheme();
        });
    },
});
