/* Streifen-Paket (5.4.0): Verwahrung, Punkte, Fahndungsplakate, Akademie – und die Plakat-Ansicht an den Brettern */
const STF = { tab: null };

WM.register({
    id: 'streife', title: 'Streifendienst', icon: 'fa-solid fa-car-on', color: '#2f62c7', w: 1140, h: 730,
    visible: () => !!(S.extra && S.extra.streife),
    render(body, win, args) {
        const cfg = (S.extra && S.extra.streife) || {};
        const tabs = [
            cfg.impound && ['impound', 'fa-truck-pickup', 'Verwahrung'],
            cfg.points && ['points', 'fa-id-card', 'Punkte'],
            cfg.posters && ['posters', 'fa-user-secret', 'Fahndungsplakate'],
            cfg.academy && ['academy', 'fa-graduation-cap', 'Akademie'],
        ].filter(Boolean);
        if (!tabs.length) { body.innerHTML = '<div class="empty">Alle Funktionen sind abgeschaltet.</div>'; return; }
        if (!STF.tab || !tabs.some(t => t[0] === STF.tab)) STF.tab = tabs[0][0];
        body.innerHTML = `<div class="col">
            <div class="side-head" style="background:var(--surface-2);gap:8px">${tabs.map(t => `<button class="btn ${t[0] === STF.tab ? 'primary' : ''}" data-tab="${t[0]}"><i class="fa-solid ${t[1]}"></i>${t[2]}</button>`).join('')}</div>
            <div class="main" data-m></div></div>`;
        const main = body.querySelector('[data-m]');
        body.querySelectorAll('[data-tab]').forEach(b => b.onclick = () => {
            STF.tab = b.dataset.tab;
            body.querySelectorAll('[data-tab]').forEach(x => x.classList.toggle('primary', x === b));
            show();
        });
        const views = { impound: viewImpound, points: viewPoints, posters: viewPosters, academy: viewAcademy };
        function show() { main.innerHTML = '<div class="empty">Lade …</div>'; views[STF.tab](main, body, cfg); }
        show();
    },
});

/* ---------------------------------------------------------------- VERWAHRUNG */
async function viewImpound(main) {
    const list = await api('stImpoundList') || [];
    const tag = s => s === 'verwahrt' ? '<span class="tag amber">verwahrt</span>' : s === 'freigegeben' ? '<span class="tag green">freigegeben</span>' : '<span class="tag">abgeholt</span>';
    main.innerHTML = `<h3 class="h" style="margin-top:0">Verwahrte Fahrzeuge <span class="count">${list.filter(v => v.status !== 'abgeholt').length}</span></h3>
        <p class="lead">Sicherstellen: [ALT] am Fahrzeug → „Sicherstellen (Verwahrung)“. Besitzer holen ihr Fahrzeug an der Verwahrstelle gegen Gebühr ab – freigegebene Fahrzeuge kostenlos.</p>
        ${list.length ? `<table class="tbl"><tr><th>Kennzeichen</th><th>Halter</th><th>Grund</th><th>Gebühr</th><th>Von</th><th>Status</th><th></th></tr>
        ${list.map(v => `<tr><td><b>${esc(v.plate)}</b><div class="row-sub">${esc(v.model || '')}</div></td>
            <td>${v.owner ? `<a href="#" data-p="${esc(v.owner)}" style="color:var(--accent);font-weight:600">${esc(v.name || 'Halter')}</a>` : '<span class="row-sub">kein Halter</span>'}</td>
            <td>${esc(v.grund || '–')}</td><td>${money(v.gebuehr || 0)}</td>
            <td>${esc(v.von || '')}<div class="row-sub">${fmtDate(v.zeit)}</div></td><td>${tag(v.status)}${v.abgeholt ? `<div class="row-sub">${fmtDate(v.abgeholt)}</div>` : ''}</td>
            <td>${v.status === 'verwahrt' ? `<button class="btn small" data-free="${v.id}"><i class="fa-solid fa-unlock"></i>Freigeben</button>` : v.status === 'freigegeben' ? `<button class="btn small" data-lock="${v.id}"><i class="fa-solid fa-lock"></i>Sperren</button>` : ''}</td></tr>`).join('')}</table>`
        : '<div class="empty"><i class="fa-solid fa-truck-pickup"></i>Noch keine Fahrzeuge sichergestellt.</div>'}`;
    main.querySelectorAll('[data-p]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('personen', { identifier: a.dataset.p }); });
    main.querySelectorAll('[data-free]').forEach(b => b.onclick = async () => { if (await api('stImpoundSet', { id: Number(b.dataset.free), status: 'freigegeben' })) viewImpound(main); });
    main.querySelectorAll('[data-lock]').forEach(b => b.onclick = async () => { if (await api('stImpoundSet', { id: Number(b.dataset.lock), status: 'verwahrt' })) viewImpound(main); });
}

/* ---------------------------------------------------------------- PUNKTE */
function viewPoints(main, body, cfg) {
    main.innerHTML = `<h3 class="h" style="margin-top:0">Fahreignungsregister</h3>
        <p class="lead">Punkte entstehen automatisch bei Bußgeldern im Straßenverkehr (Alkohol, Rotlicht, zu schnell …). Ab <b>${cfg.pointsLimit} Punkten</b> wird der Führerschein entzogen.</p>
        <div class="field" style="max-width:460px"><label>Person</label><div class="suggest"><input class="inp" placeholder="Name suchen"></div></div>
        <div data-res></div>`;
    const res = main.querySelector('[data-res]');
    let person = null;
    async function load() {
        const d = await api('stPoints', { identifier: person.identifier });
        if (!d) return;
        const pct = Math.min(100, d.total / d.limit * 100);
        res.innerHTML = `<div style="display:flex;align-items:center;gap:18px;margin:14px 0">
                <div style="font-size:42px;font-weight:800;color:${d.total >= d.limit ? 'var(--red, #e5484d)' : d.total >= d.limit * 0.6 ? '#f0a93b' : 'var(--accent)'}">${d.total}<span style="font-size:18px;opacity:.6"> / ${d.limit}</span></div>
                <div style="flex:1"><div style="height:10px;border-radius:6px;background:var(--surface-3, rgba(255,255,255,.08));overflow:hidden"><div style="height:100%;width:${pct}%;background:${d.total >= d.limit ? '#e5484d' : 'linear-gradient(90deg,#2fbf71,#f0a93b)'}"></div></div>
                <div class="row-sub" style="margin-top:6px">${esc(person.name)} · Führerschein: ${d.license ? '<span class="tag green">vorhanden</span>' : '<span class="tag red">nicht vorhanden / entzogen</span>'}</div></div>
                <button class="btn" data-add><i class="fa-solid fa-plus"></i>Punkte eintragen</button></div>
            ${d.list.length ? `<table class="tbl"><tr><th>Datum</th><th>Punkte</th><th>Grund</th><th>Von</th><th></th></tr>
            ${d.list.map(p => `<tr style="${p.zeit < d.since ? 'opacity:.45' : ''}"><td>${fmtDate(p.zeit)}${p.zeit < d.since ? '<div class="row-sub">verfallen</div>' : ''}</td>
                <td><b>${p.punkte > 0 ? '+' : ''}${p.punkte}</b></td><td>${esc(p.grund || '')}</td><td>${esc(p.von || '')}</td>
                <td>${d.canEdit ? `<button class="btn small" data-del="${p.id}"><i class="fa-solid fa-trash"></i></button>` : ''}</td></tr>`).join('')}</table>`
            : '<div class="empty"><i class="fa-solid fa-circle-check"></i>Keine Einträge.</div>'}`;
        res.querySelectorAll('[data-del]').forEach(b => b.onclick = async () => { if (await api('stPointsDelete', { id: Number(b.dataset.del) })) load(); });
        res.querySelector('[data-add]').onclick = () => {
            const back = h(`<div class="modal-back"><div class="modal"><h4>Punkte eintragen – ${esc(person.name)}</h4>
                <div class="grid2"><div class="field"><label>Punkte (negativ = abziehen)</label><input class="inp" type="number" min="-10" max="10" value="1" data-p></div>
                <div class="field"><label>Grund</label><input class="inp" data-g placeholder="z. B. Aufbauseminar besucht"></div></div>
                <div class="btns" style="justify-content:flex-end"><button class="btn" data-x>Abbrechen</button><button class="btn primary" data-ok>Eintragen</button></div></div></div>`);
            back.querySelector('[data-x]').onclick = () => back.remove();
            back.querySelector('[data-ok]').onclick = async () => {
                if (await api('stPointsAdd', { identifier: person.identifier, name: person.name, points: Number(back.querySelector('[data-p]').value), grund: back.querySelector('[data-g]').value })) { back.remove(); load(); }
            };
            body.appendChild(back);
        };
    }
    personPicker(main.querySelector('.suggest input'), p => { person = p; load(); });
}

/* ---------------------------------------------------------------- PLAKATE */
async function viewPosters(main, body) {
    const list = await api('stPosters') || [];
    main.innerHTML = `<div style="display:flex;align-items:center"><h3 class="h" style="margin:0">Fahndungsplakate <span class="count">${list.filter(p => p.aktiv).length} aktiv</span></h3>
            <button class="btn primary" data-new style="margin-left:auto"><i class="fa-solid fa-plus"></i>Neues Plakat</button></div>
        <p class="lead">Aktive Plakate hängen an den Brettern in der Stadt ([E] ansehen) und erscheinen in den Redwater News.</p>
        <div class="st-posters">${list.map(p => `<div class="st-pcard ${p.aktiv ? '' : 'off'}">
            <div class="st-pimg" style="${p.foto ? `background-image:url('${esc(p.foto)}')` : ''}">${p.foto ? '' : '<i class="fa-solid fa-user"></i>'}</div>
            <b>${esc(p.name)}</b><div class="row-sub">${esc(p.grund || '').slice(0, 120)}</div>
            <div style="margin-top:6px">${p.belohnung ? `<span class="tag amber">${money(p.belohnung)} Belohnung</span>` : ''}${p.gefaehrlich ? '<span class="tag red">gefährlich</span>' : ''}</div>
            <div class="btns" style="margin-top:8px"><button class="btn small" data-tog="${p.id}" data-a="${p.aktiv ? 0 : 1}">${p.aktiv ? '<i class="fa-solid fa-eye-slash"></i>Abhängen' : '<i class="fa-solid fa-eye"></i>Aufhängen'}</button>
            ${S.me && S.me.canDelete ? `<button class="btn small" data-del="${p.id}"><i class="fa-solid fa-trash"></i></button>` : ''}</div></div>`).join('') || '<div class="empty"><i class="fa-solid fa-user-secret"></i>Noch keine Plakate.</div>'}</div>`;
    main.querySelectorAll('[data-tog]').forEach(b => b.onclick = async () => { if (await api('stPosterSet', { id: Number(b.dataset.tog), aktiv: b.dataset.a === '1' })) viewPosters(main, body); });
    main.querySelectorAll('[data-del]').forEach(b => b.onclick = async () => { if (await api('stPosterDelete', { id: Number(b.dataset.del) })) viewPosters(main, body); });
    main.querySelector('[data-new]').onclick = () => {
        const back = h(`<div class="modal-back"><div class="modal"><h4>Neues Fahndungsplakat</h4>
            <div class="field"><label>Person aus dem MDT (optional – übernimmt Name und Foto)</label><div class="suggest"><input class="inp" placeholder="Name suchen"></div></div>
            <div class="grid2"><div class="field"><label>Name auf dem Plakat</label><input class="inp" data-n></div>
            <div class="field"><label>Belohnung ($)</label><input class="inp" type="number" min="0" value="0" data-r></div></div>
            <div class="field"><label>Foto-Link (https, optional)</label><input class="inp" data-f placeholder="https://i.imgur.com/…"></div>
            <div class="field"><label>Gesucht wegen</label><textarea class="txt" rows="3" data-g style="min-height:80px" placeholder="z. B. bewaffneter Raub auf den 24/7 in Sandy Shores"></textarea></div>
            <label style="display:flex;gap:8px;align-items:center;margin:6px 0 12px"><input type="checkbox" data-d> Gilt als gefährlich (nicht selbst ansprechen)</label>
            <div class="btns" style="justify-content:flex-end"><button class="btn" data-x>Abbrechen</button><button class="btn primary" data-ok><i class="fa-solid fa-thumbtack"></i>Aushängen</button></div></div></div>`);
        let person = null;
        personPicker(back.querySelector('.suggest input'), p => { person = p; back.querySelector('[data-n]').value = p.name; if (p.foto) back.querySelector('[data-f]').value = p.foto; });
        back.querySelector('[data-x]').onclick = () => back.remove();
        back.querySelector('[data-ok]').onclick = async () => {
            const ok = await api('stPosterCreate', { identifier: person ? person.identifier : '', name: back.querySelector('[data-n]').value, belohnung: Number(back.querySelector('[data-r]').value),
                foto: back.querySelector('[data-f]').value.trim(), grund: back.querySelector('[data-g]').value, gefaehrlich: back.querySelector('[data-d]').checked });
            if (ok) { back.remove(); toast('Fahndungsplakat', 'Plakat ausgehängt.', 'success'); viewPosters(main, body); }
        };
        body.appendChild(back);
    };
}

/* ---------------------------------------------------------------- AKADEMIE */
async function viewAcademy(main) {
    const d = await api('stAcademyList');
    if (!d) return;
    main.innerHTML = `<h3 class="h" style="margin-top:0">Polizei-Akademie</h3>
        <p class="lead">Prüfungen legt jeder Beamte an der Akademie ([E]) ab: Theorie, Schießstand und Fahrprüfung. ${d.canGrant ? 'Du kannst Lehrgänge von Hand eintragen oder entziehen (z. B. Luftstaffel).' : ''}</p>
        <table class="tbl"><tr><th>Beamter</th>${d.courses.map(c => `<th>${esc(c.label)}</th>`).join('')}</tr>
        ${d.list.map(o => `<tr><td><b>${esc(o.name)}</b><div class="row-sub">Rang ${o.grade}</div></td>
            ${o.courses.map(c => `<td>${c.done ? '<span class="tag green"><i class="fa-solid fa-check"></i>bestanden</span>'
                : (c.parts.length ? c.parts.map(p => `<span class="tag ${p.ok ? 'green' : ''}" style="margin:0 3px 3px 0">${esc(p.label)}</span>`).join('') : '<span class="row-sub">–</span>')}
                ${d.canGrant ? `<div style="margin-top:4px"><button class="btn small" data-g="${esc(o.identifier)}" data-c="${esc(c.id)}" data-n="${esc(o.name)}" data-v="${c.done ? 0 : 1}">${c.done ? 'Entziehen' : 'Eintragen'}</button></div>` : ''}</td>`).join('')}
        </tr>`).join('')}</table>`;
    main.querySelectorAll('[data-g]').forEach(b => b.onclick = async () => {
        if (await api('stAcademyGrant', { identifier: b.dataset.g, course: b.dataset.c, name: b.dataset.n, grant: b.dataset.v === '1' })) viewAcademy(main);
    });
}

/* ---------------------------------------------------------------- PLAKATE AN DEN BRETTERN */
window.addEventListener('message', ({ data: msg }) => {
    if (msg.type !== 'posters') return;
    const d = msg.data || {}, v = document.getElementById('docView');
    const list = d.list || [];
    v.innerHTML = `<div class="st-board">
        <button class="doc-close" title="Schließen (Esc)"><i class="fa-solid fa-xmark"></i></button>
        <div class="st-board-h">${d.logo ? `<img src="${esc(d.logo)}" alt="">` : ''}<div><b>${esc(d.org || '')}</b><span>Fahndungsplakate · ${esc(d.board || '')}</span></div></div>
        <div class="st-wall">${list.map(p => `<div class="st-wanted">
            <div class="st-w-h">GESUCHT</div>
            <div class="st-w-img" style="${p.foto ? `background-image:url('${esc(p.foto)}')` : ''}">${p.foto ? '' : '<i class="fa-solid fa-user"></i>'}</div>
            <div class="st-w-n">${esc(p.name)}</div>
            <div class="st-w-g">${esc(p.grund || '')}</div>
            ${p.belohnung ? `<div class="st-w-r">BELOHNUNG<br><b>${money(p.belohnung)}</b></div>` : ''}
            ${p.gefaehrlich ? '<div class="st-w-d">⚠ GEFÄHRLICH – NICHT ANSPRECHEN · NOTRUF WÄHLEN</div>' : ''}
            <div class="st-w-f">Hinweise an jede Polizeidienststelle · ausgehängt ${fmtDate(p.zeit)}</div></div>`).join('')
            || '<div class="empty" style="color:#5a4a30">Zurzeit wird niemand öffentlich gesucht.</div>'}</div></div>`;
    v.classList.remove('hidden');
    DOC.open = true;
    v.querySelector('.doc-close').onclick = () => DOC.close();
});
