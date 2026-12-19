/* Leitstelle: Einsätze, Einheiten, FMS-Status, Zuweisung */
const PRIO = { 1: ['Prio 1', 'red', '#d93a3f'], 2: ['Prio 2', 'amber', '#e8a317'], 3: ['Prio 3', 'blue', '#2b6fd0'] };
const ORIGIN = { get notruf() { return 'Notruf ' + ((S.org && S.org.emergency) || '911'); }, telefon: 'Sky Phone (Anruf)', leitstelle: 'Leitstelle', system: 'automatische Meldung', notruf_beamter: 'Notrufknopf Funkgerät', beamter_verletzt: 'automatisch: Beamter verletzt' , partner: 'Partner-Leitstelle' };

function unitBySrc(src) { return S.dispatch.units.find(u => u.src === src); }
function myUnit() { return unitBySrc(S.me.src); }

WM.register({
    id: 'leitstelle', title: 'Leitstelle', icon: 'fa-solid fa-headset', color: '#e0622a', w: 1320, h: 760, maxOnConsole: true,
    render(body, win, args) {
        body.innerHTML = `<div class="ls">
            <div class="ls-calls">
                <div class="ls-head"><b>Einsätze</b><span class="count" data-open></span><button class="btn primary small" data-new style="margin-left:auto"><i class="fa-solid fa-plus"></i>Neuer Einsatz</button></div>
                <div class="list" data-calls></div>
            </div>
            <div class="ls-detail" data-detail></div>
            <div class="ls-units">
                <div class="ls-head"><b>Einheiten</b><span class="count" data-ucount></span></div>
                <div class="list" data-units></div>
                <div class="ls-mystatus" data-my></div>
            </div>
        </div>`;
        let selected = args && args.call ? args.call : null;
        let noteForCall = null;
        const callsBox = body.querySelector('[data-calls]');
        const detail = body.querySelector('[data-detail]');
        const unitsBox = body.querySelector('[data-units]');

        function drawCalls() {
            const calls = S.dispatch.calls;
            const open = calls.filter(c => c.status === 'offen').sort((a, b) => a.priority - b.priority || b.id - a.id);
            const closed = calls.filter(c => c.status !== 'offen');
            body.querySelector('[data-open]').textContent = open.length;
            callsBox.innerHTML = '';
            if (!calls.length) callsBox.innerHTML = '<div class="empty"><i class="fa-solid fa-mug-hot"></i>Keine Einsätze. Notrufe und automatische Meldungen erscheinen hier sofort.</div>';
            const row = c => {
                const p = PRIO[c.priority] || PRIO[2];
                const r = h(`<div class="row ls-call ${selected === c.id ? 'sel' : ''} ${c.status !== 'offen' ? 'closed' : ''}" style="--prio:${p[2]}">
                    <div class="row-main"><div class="row-title">#${c.id} ${esc(c.title)}</div><div class="row-sub">${esc(c.street)}</div>
                    <div class="ls-call-meta">${c.units.map(s => { const u = unitBySrc(s); return u ? `<span class="ls-u">${esc(u.callsign)}</span>` : ''; }).join('')}<span class="ls-ago">${ago(c.created)}</span></div></div></div>`);
                r.onclick = () => { selected = c.id; drawCalls(); drawDetail(); };
                return r;
            };
            open.forEach(c => callsBox.appendChild(row(c)));
            if (closed.length) {
                callsBox.appendChild(h('<div class="ls-sep">Abgeschlossen</div>'));
                closed.forEach(c => callsBox.appendChild(row(c)));
            }
        }

        function drawDetail() {
            const c = S.dispatch.calls.find(x => x.id === selected);
            if (!c) {
                detail.innerHTML = '<div class="empty" style="margin-top:90px"><i class="fa-solid fa-tower-broadcast"></i>Einsatz links auswählen.</div>';
                noteForCall = null;
                return;
            }
            const p = PRIO[c.priority] || PRIO[2];
            const mine = c.units.includes(S.me.src);
            const can = S.me.canDispatch;
            const free = S.dispatch.units.filter(u => !c.units.includes(u.src));

            if (noteForCall !== c.id) {
                detail.innerHTML = `<div class="ls-info" data-info></div>
                    <form class="ls-note" data-note><input class="inp" placeholder="Lagemeldung / Notiz zum Einsatz" maxlength="500"><button class="btn primary">Eintragen</button></form>`;
                noteForCall = c.id;
                detail.querySelector('[data-note]').onsubmit = async e => {
                    e.preventDefault();
                    const inp = e.target.querySelector('input');
                    if (!inp.value.trim()) return;
                    if (await api('addCallNote', { call: c.id, text: inp.value.trim() })) inp.value = '';
                };
            }
            const info = detail.querySelector('[data-info]');
            info.innerHTML = `
                <div class="ls-title"><span class="tag ${p[1]}">${p[0]}</span>${c.status !== 'offen' ? '<span class="tag">abgeschlossen</span>' : ''}<h2 class="h">#${c.id} ${esc(c.title)}</h2></div>
                <div class="lead"><i class="fa-solid fa-location-dot"></i> ${esc(c.street)}</div>
                <div class="kv" style="margin-top:14px">
                    <div>Eingang</div><div>${fmtTime(c.created)} Uhr (${ago(c.created)})</div>
                    <div>Quelle</div><div>${c.origin === 'telefon' ? '<i class="fa-solid fa-phone-volume"></i> ' : ''}${esc(t(ORIGIN[c.origin] || c.origin))}${c.caller ? ', ' + esc(t(c.caller)) : ''}</div>
                    ${c.link ? `<div>Verknüpft</div><div><span class="tag blue"><i class="fa-solid fa-link"></i>${esc(c.link.org || c.link.label || '')} #${c.link.id}</span> ${c.origin === 'partner' ? 'angefordert von dort' : 'dort angefordert'}</div>` : ''}
                    ${c.area ? `<div>Standort</div><div>Ungefährer Bereich, ca. ${c.area} m Radius (Funkzelle beim Anruf, kein Live-Standort)</div>` : ''}
                    <div>Meldung</div><div style="white-space:pre-wrap">${esc(c.description || '–')}</div>
                </div>
                <div class="btns" style="margin:14px 0">
                    ${c.status === 'offen' ? (mine ? '<button class="btn" data-leave><i class="fa-solid fa-person-walking-arrow-right"></i>Einsatz verlassen</button>' : '<button class="btn primary" data-take><i class="fa-solid fa-hand"></i>Einsatz übernehmen</button>') : ''}
                    ${c.coords ? '<button class="btn" data-wp><i class="fa-solid fa-route"></i>Navigation</button><button class="btn" data-map><i class="fa-solid fa-map-location-dot"></i>Auf Karte</button>' : ''}
                    ${c.status === 'offen' && S.partner && !c.link ? `<button class="btn" data-partner><i class="fa-solid fa-truck-medical"></i>${esc(t(S.partner.label || 'Partner'))} anfordern</button>` : ''}
                    ${c.status === 'offen' && can ? `<select class="sel-inp" data-prio style="width:110px;height:34px">${[1, 2, 3].map(n => `<option value="${n}" ${n === c.priority ? 'selected' : ''}>Prio ${n}</option>`).join('')}</select>` : ''}
                    ${c.status === 'offen' ? '<button class="btn danger" data-close><i class="fa-solid fa-flag-checkered"></i>Abschließen</button>' : ''}
                </div>
                <h3 class="h" style="margin-top:6px">Eingesetzte Einheiten <span class="count">${c.units.length}</span></h3>
                <div class="ls-assigned">${c.units.map(s => {
                    const u = unitBySrc(s);
                    if (!u) return '';
                    return `<div class="ls-au">${fmsChip(u.status)}<b>${esc(u.callsign)}</b><span>${esc(u.name)}</span>${can ? `<button class="btn small" data-rm="${u.src}" title="Abziehen"><i class="fa-solid fa-xmark"></i></button>` : ''}</div>`;
                }).join('') || '<p class="lead">Noch keine Einheit zugewiesen.</p>'}</div>
                ${can && c.status === 'offen' && free.length ? `<div style="display:flex;gap:8px;margin-top:10px;max-width:460px"><select class="sel-inp" data-unit>${free.map(u => `<option value="${u.src}">${esc(u.callsign)} – ${esc(fmsInfo(u.status).short)}${u.call ? ' (im Einsatz #' + u.call + ')' : ''}</option>`).join('')}</select><button class="btn primary" data-assign>Alarmieren</button></div>` : ''}
                <h3 class="h">Einsatzprotokoll</h3>
                <div class="ls-log">${c.notes.slice().reverse().map(n => `<div class="${n.partner ? 'partner' : ''}"><time>${fmtTime(n.time)}</time><b>${n.partner ? '<i class="fa-solid fa-link"></i> ' : ''}${esc(n.author)}</b><span>${esc(n.text)}</span></div>`).join('') || '<p class="lead">Noch keine Einträge.</p>'}</div>`;

            const q = s => info.querySelector(s);
            if (q('[data-take]')) q('[data-take]').onclick = () => api('assignUnit', { call: c.id });
            if (q('[data-leave]')) q('[data-leave]').onclick = () => api('unassignUnit', { call: c.id });
            if (q('[data-wp]')) q('[data-wp]').onclick = () => post('setWaypoint', c.coords);
            if (q('[data-map]')) q('[data-map]').onclick = () => WM.open('livemap', { focus: c.coords });
            if (q('[data-prio]')) q('[data-prio]').onchange = e => api('setCallPriority', { call: c.id, priority: Number(e.target.value) });
            if (q('[data-close]')) q('[data-close]').onclick = async () => {
                if (await dialog(body, { title: `Einsatz #${c.id} abschließen?`, text: 'Alle Einheiten werden aus dem Einsatz entlassen.', confirm: 'Abschließen' })) api('closeCall', { call: c.id });
            };
            if (q('[data-partner]')) q('[data-partner]').onclick = async () => {
                const d = await dialog(body, { title: `${t(S.partner.label)} anfordern`, confirm: 'Anfordern', fields: [
                    { key: 'text', label: 'Lage / Grund der Anforderung', type: 'textarea', placeholder: 'z. B. Person mit Schussverletzung, ansprechbar' },
                    { key: 'priority', label: 'Priorität', type: 'select', value: String(c.priority), options: [{ value: '1', label: 'Prio 1 – Sonderrechte' }, { value: '2', label: 'Prio 2 – zügig' }, { value: '3', label: 'Prio 3 – ohne Eile' }] },
                ] });
                if (!d) return;
                const r = await api('partnerRequest', { call: c.id, text: d.text, priority: Number(d.priority) });
                if (r) toast('Leitstelle', `${t(S.partner.label)} informiert – dort Einsatz #${r.id}.`, 'success');
            };
            if (q('[data-assign]')) q('[data-assign]').onclick = () => api('assignUnit', { call: c.id, src: Number(q('[data-unit]').value) });
            info.querySelectorAll('[data-rm]').forEach(b => b.onclick = () => api('unassignUnit', { call: c.id, src: Number(b.dataset.rm) }));
        }

        function drawUnits() {
            const units = S.dispatch.units;
            body.querySelector('[data-ucount]').textContent = units.length;
            unitsBox.innerHTML = units.length ? '' : '<div class="empty">Niemand im Dienst.</div>';
            units.forEach(u => {
                const f = fmsInfo(u.status);
                const r = h(`<div class="ls-unit ${u.speak ? 'speak' : ''} ${u.status === 0 ? 'sos' : ''}">
                    ${fmsChip(u.status)}
                    <div class="row-main"><div class="row-title">${esc(u.callsign)}${u.dispatcher ? ' <i class="fa-solid fa-headset" title="am Leitstellen-Platz" style="font-size:11px;color:var(--ink-3)"></i>' : ''}</div>
                    <div class="row-sub">${esc(u.name)} – ${esc(f.short)}${u.call ? ` – <a href="#" data-c="${u.call}">#${u.call}</a>` : ''}</div></div>
                    ${S.me.canDispatch ? `<div class="ls-unit-act">
                        ${u.speak ? `<button class="btn small primary" data-j title="Sprechaufforderung geben">J</button>` : ''}
                        <button class="btn small" data-msg title="Textnachricht aufs Funkgerät"><i class="fa-solid fa-message"></i></button>
                        <select class="sel-inp" data-st title="Status setzen">${Object.keys(S.fms).filter(k => k !== '0').map(k => `<option value="${k}" ${Number(k) === u.status ? 'selected' : ''}>${k}</option>`).join('')}</select>
                    </div>` : ''}
                </div>`);
                const c = r.querySelector('[data-c]');
                if (c) c.onclick = e => { e.preventDefault(); selected = u.call; drawCalls(); drawDetail(); };
                const j = r.querySelector('[data-j]');
                if (j) j.onclick = () => api('speakPermission', { src: u.src });
                const m = r.querySelector('[data-msg]');
                if (m) m.onclick = async () => {
                    const d = await dialog(body, { title: 'Nachricht an ' + u.callsign, fields: [{ key: 'text', label: 'Text (max. 80 Zeichen)', required: true }], confirm: 'Senden' });
                    if (d && await api('unitMessage', { src: u.src, text: d.text })) toast('Leitstelle', 'Nachricht an ' + u.callsign + ' gesendet.', 'success', 2500);
                };
                const st = r.querySelector('[data-st]');
                if (st) st.onchange = () => api('setUnitStatus', { src: u.src, status: Number(st.value) });
                unitsBox.appendChild(r);
            });

            // eigene Statustasten
            const me = myUnit();
            const my = body.querySelector('[data-my]');
            if (!me) { my.innerHTML = '<p class="lead" style="padding:10px 12px;font-size:13px">Nicht eingestempelt.</p>'; return; }
            my.innerHTML = `<div class="ls-my-label">Mein Status (${esc(me.callsign)})</div><div class="ls-fms">${Object.keys(S.fms).filter(k => k !== '0').map(k => `<button data-s="${k}" class="${Number(k) === me.status ? 'on' : ''}" style="--c:${S.fms[k].color}" title="${esc(S.fms[k].label)}">${k}</button>`).join('')}</div>`;
            my.querySelectorAll('[data-s]').forEach(b => b.onclick = () => post('radio', { action: 'status', value: Number(b.dataset.s), mdt: true }));
        }

        function drawAll() { drawCalls(); drawDetail(); drawUnits(); }
        win.on('dispatch', drawAll);
        win.interval(() => { drawCalls(); }, 30000);
        win.onArgs = a => { if (a.call) { selected = a.call; drawAll(); } };

        body.querySelector('[data-new]').onclick = async () => {
            const d = await dialog(body, { title: 'Neuer Einsatz', confirm: 'Einsatz anlegen', fields: [
                { key: 'title', label: 'Stichwort', required: true, placeholder: 'z. B. Verkehrsunfall mit Personenschaden' },
                { key: 'description', label: 'Meldung / Lage', type: 'textarea' },
                { key: 'priority', label: 'Priorität', type: 'select', value: '2', options: [{ value: '1', label: 'Prio 1 – Sonderrechte' }, { value: '2', label: 'Prio 2 – zügig' }, { value: '3', label: 'Prio 3 – ohne Eile' }] },
                { key: 'loc', label: 'Einsatzort', type: 'select', options: [{ value: 'waypoint', label: 'Gesetzter Wegpunkt auf der GTA-Karte' }, { value: 'me', label: 'Meine aktuelle Position' }] },
            ] });
            if (!d) return;
            let pos = await post(d.loc === 'me' ? 'myPosition' : 'waypointPosition');
            if (!pos || pos.none) { toast('Neuer Einsatz', 'Kein Wegpunkt gesetzt – deine Position wird verwendet.', 'warning'); pos = await post('myPosition'); }
            const res = await api('createCall', { title: d.title, description: d.description, priority: Number(d.priority), coords: { x: pos.x, y: pos.y, z: pos.z }, street: pos.street });
            if (res) { selected = res.id; }
        };

        api('dispatchSnapshot', {}, true).then(s => { if (s) { S.dispatch = s; drawAll(); } });
        drawAll();
    },
});
