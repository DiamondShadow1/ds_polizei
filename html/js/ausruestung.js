/* Waffenkammer (Ausgabebuch der Dienstwaffen) und Fuhrpark (ausgeparkte Dienstfahrzeuge) */

const confirmBox = async (c, text) => (await dialog(c, { title: 'Bestätigen', text, confirm: 'Ja', danger: true })) !== null;

const ARMORY_STATUS = {
    ausgegeben: ['blue', 'ausgegeben'],
    zurueck: ['green', 'in der Waffenkammer'],
    verloren: ['red', 'VERLOREN'],
};

/* ================================================================ WAFFENKAMMER */
WM.register({
    id: 'waffenkammer', title: 'Waffenkammer', icon: 'fa-solid fa-person-rifle', color: '#3d5a80', w: 1080, h: 660,
    render(body, win) {
        body.innerHTML = `<div class="col">
            <div class="tabs">
                <button class="tab on" data-t="ausgegeben"><i class="fa-solid fa-hand-holding"></i> Ausgegeben <span class="count" data-c="ausgegeben"></span></button>
                <button class="tab" data-t="verloren"><i class="fa-solid fa-triangle-exclamation"></i> Verloren <span class="count" data-c="verloren"></span></button>
                <button class="tab" data-t="zurueck"><i class="fa-solid fa-box-archive"></i> Zurückgegeben</button>
                <button class="tab" data-t="alle"><i class="fa-solid fa-list"></i> Alle</button>
                <div style="margin-left:auto;display:flex;align-items:center;gap:10px">
                    <label style="font-size:13px;display:flex;gap:6px;align-items:center"><input type="checkbox" data-mine> nur meine</label>
                    <input class="inp" data-q placeholder="Seriennummer, Beamter, Rufname" style="width:240px;height:34px">
                </div>
            </div>
            <div class="main" data-m></div>
        </div>`;
        const main = body.querySelector('[data-m]'), q = body.querySelector('[data-q]'), mine = body.querySelector('[data-mine]');
        let tab = 'ausgegeben';

        async function refresh() {
            const d = await api('armoryList', { filter: tab === 'alle' ? null : tab, query: q.value.trim(), mine: mine.checked });
            if (!d) return;
            body.querySelectorAll('.tab').forEach(t => t.classList.toggle('on', t.dataset.t === tab));
            body.querySelectorAll('[data-c]').forEach(c => { const n = d.counts[c.dataset.c] || 0; c.textContent = n || ''; });
            if (!d.rows.length) {
                main.innerHTML = `<div class="empty" style="margin-top:70px"><i class="fa-solid fa-person-rifle"></i>${tab === 'ausgegeben' ? 'Gerade ist keine Dienstwaffe ausgegeben.' : 'Keine Einträge.'}<br>Dienstwaffen gibt es an der Waffenkammer der Wache – jede bekommt eine eigene Seriennummer.</div>`;
                return;
            }
            main.innerHTML = `<table class="tbl"><tr><th>Waffe</th><th>Seriennummer</th><th>Beamter</th><th>Ausgegeben</th><th>Status</th><th></th></tr>
                ${d.rows.map(r => {
                    const st = ARMORY_STATUS[r.status] || ['', r.status];
                    const own = r.identifier === d.me;
                    const acts = [];
                    if (r.status === 'ausgegeben' && d.canManage) acts.push(`<button class="btn small" data-a="zurueck" data-s="${esc(r.serial)}" title="Als zurückgegeben buchen"><i class="fa-solid fa-box-archive"></i></button>`);
                    if (r.status === 'ausgegeben' && (d.canManage || own)) acts.push(`<button class="btn small danger" data-a="verloren" data-s="${esc(r.serial)}" title="Als verloren melden"><i class="fa-solid fa-triangle-exclamation"></i></button>`);
                    if (r.status === 'verloren' && d.canManage) acts.push(`<button class="btn small" data-a="zurueck" data-s="${esc(r.serial)}" title="Wieder aufgetaucht – zurück in die Waffenkammer"><i class="fa-solid fa-rotate-left"></i></button>`);
                    return `<tr>
                        <td><b>${esc(r.label || r.waffe)}</b><div class="row-sub">${esc(r.waffe)}</div></td>
                        <td><a href="#" data-reg="${esc(r.serial)}" style="color:var(--accent);font-weight:700">${esc(r.serial || '–')}</a></td>
                        <td><b>${esc(r.callsign || '')}</b> ${esc(r.name || '')}${own ? ' <span class="tag blue">du</span>' : ''}</td>
                        <td>${fmtDate(r.ausgegeben)}${r.zurueck ? `<div class="row-sub">${r.status === 'verloren' ? 'gemeldet' : 'zurück'}: ${fmtDate(r.zurueck)}</div>` : ''}</td>
                        <td><span class="tag ${st[0]}">${esc(st[1])}</span>${r.vermerk ? `<div class="row-sub">${esc(r.vermerk)}</div>` : ''}</td>
                        <td style="white-space:nowrap;text-align:right">${acts.join(' ')}</td>
                    </tr>`;
                }).join('')}</table>`;
            main.querySelectorAll('[data-reg]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('waffen', { query: a.dataset.reg }); });
            main.querySelectorAll('[data-a]').forEach(b => b.onclick = async () => {
                const status = b.dataset.a;
                if (status === 'verloren' && !(await confirmBox(body, `Dienstwaffe ${b.dataset.s} als verloren melden?`))) return;
                if (await api('armorySetStatus', { serial: b.dataset.s, status })) {
                    toast('Waffenkammer', status === 'verloren' ? 'Verlust gemeldet.' : 'Als zurückgegeben gebucht.', 'success');
                    refresh();
                }
            });
        }
        body.querySelectorAll('.tab').forEach(t => t.onclick = () => { tab = t.dataset.t; refresh(); });
        q.addEventListener('input', debounce(refresh, 300));
        mine.onchange = refresh;
        refresh();
    },
});

/* ================================================================ FUHRPARK */
WM.register({
    id: 'fuhrpark', title: 'Fuhrpark', icon: 'fa-solid fa-car-on', color: '#2a6f97', w: 980, h: 620,
    render(body, win) {
        body.innerHTML = '<div class="main" data-m></div>';
        const main = body.querySelector('[data-m]');
        async function refresh() {
            const d = await api('fleetList');
            if (!d) return;
            main.innerHTML = `
                <div style="display:flex;align-items:center;gap:12px;margin-bottom:14px">
                    <h2 class="h" style="margin:0">Dienstfahrzeuge im Einsatz</h2><span class="lead">${d.out.length} unterwegs</span>
                    <button class="btn small" data-r style="margin-left:auto"><i class="fa-solid fa-rotate"></i>Aktualisieren</button></div>
                ${d.out.length ? `<table class="tbl"><tr><th>Kennzeichen</th><th>Fahrzeug</th><th>Ausgeparkt von</th><th>Seit</th><th>Garage</th><th></th></tr>
                    ${d.out.map(o => `<tr>
                        <td><a href="#" data-plate="${esc(o.plate)}" style="color:var(--accent);font-weight:700">${esc(o.plate)}</a></td>
                        <td>${esc(o.label)}<div class="row-sub">${esc(o.model)}</div></td>
                        <td><b>${esc(o.callsign || '')}</b> ${esc(o.name || '')}</td>
                        <td>${fmtTime(o.since)}<div class="row-sub">${ago(o.since)}</div></td>
                        <td>${esc(o.garage || '–')}</td>
                        <td style="text-align:right">${d.canManage ? `<button class="btn small" data-recall="${esc(o.plate)}" title="Fahrzeug einziehen (muss leer sein)"><i class="fa-solid fa-warehouse"></i>Einziehen</button>` : ''}</td>
                    </tr>`).join('')}</table>`
                : '<div class="empty" style="margin:30px 0"><i class="fa-solid fa-square-parking"></i>Gerade ist kein Dienstfahrzeug ausgeparkt.</div>'}
                <h3 class="h">Fahrzeuge der Dienstgarage</h3>
                <div class="chips">${d.vehicles.map(v => `<span class="chip"><i class="fa-solid fa-car"></i>${esc(v.label)} <span class="row-sub" style="margin-left:6px">ab Rang ${v.grade}</span></span>`).join('') || '<span class="lead">Noch keine eingestellt (Admin: /pdgarage)</span>'}</div>`;
            main.querySelector('[data-r]').onclick = refresh;
            main.querySelectorAll('[data-plate]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('fahrzeuge', { plate: a.dataset.plate }); });
            main.querySelectorAll('[data-recall]').forEach(b => b.onclick = async () => {
                if (!(await confirmBox(body, `Dienstfahrzeug ${b.dataset.recall} einziehen?`))) return;
                if (await api('fleetRecall', { plate: b.dataset.recall })) { toast('Fuhrpark', 'Fahrzeug eingezogen.', 'success'); refresh(); }
            });
        }
        refresh();
    },
});
