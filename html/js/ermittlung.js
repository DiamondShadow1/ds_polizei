/* Ermittlungen: Tatorte & Zeugenaussagen, Phantombild, Funkzellenabfrage */

const PARTS = [
    ['gender', 'Geschlecht'], ['mask', 'Maske'], ['hat', 'Kopfbedeckung'], ['glasses', 'Brille'], ['hair', 'Haare'],
    ['top', 'Oberteil'], ['legs', 'Hose'], ['shoes', 'Schuhe'],
];
const VPARTS = [['weapon', 'Waffe'], ['vehicle', 'Fahrzeug'], ['vcolor', 'Farbe'], ['plate', 'Kennzeichen'], ['flight', 'Fluchtrichtung']];

WM.register({
    id: 'ermittlung', title: 'Ermittlungen', icon: 'fa-solid fa-user-secret', color: '#4b3f8f', w: 1220, h: 780,
    render(body, win, args) {
        body.innerHTML = `<div class="col">
            <div class="tabs"><button class="tab on" data-t="tat"><i class="fa-solid fa-location-crosshairs"></i> Tatorte & Zeugen</button><button class="tab" data-t="fz"><i class="fa-solid fa-tower-cell"></i> Funkzellenabfrage</button></div>
            <div class="split" data-pane="tat"><div class="side"><div class="side-head"><button class="btn" data-r style="width:100%"><i class="fa-solid fa-rotate"></i>Aktualisieren</button></div><div class="list" data-list></div></div><div class="main" data-detail></div></div>
            <div class="split hidden" data-pane="fz"><div class="side"><div class="side-head"><button class="btn primary" data-new style="width:100%"><i class="fa-solid fa-plus"></i>Neuer Antrag</button></div><div class="list" data-fzlist></div></div><div class="main" data-fzdetail></div></div>
        </div>`;
        const tabs = body.querySelectorAll('.tab');
        let tab = 'tat';
        const show = t => {
            tab = t;
            tabs.forEach(b => b.classList.toggle('on', b.dataset.t === t));
            body.querySelectorAll('[data-pane]').forEach(p => p.classList.toggle('hidden', p.dataset.pane !== t));
            if (t === 'tat') loadCrimes(); else loadFz();
        };
        tabs.forEach(b => b.onclick = () => show(b.dataset.t));

        /* ---------------- Tatorte */
        const list = body.querySelector('[data-list]'), detail = body.querySelector('[data-detail]');
        let crimes = [], current = null;
        async function loadCrimes() {
            crimes = await api('ermCrimes', {}, true) || [];
            list.innerHTML = crimes.length ? '' : '<div class="empty"><i class="fa-solid fa-location-crosshairs"></i>Noch keine Tatorte. Sobald irgendwo geschossen wird, erscheint der Tatort hier – mit Zeugen vor Ort.</div>';
            crimes.forEach(c => {
                const row = h(`<div class="row ${current === c.id ? 'sel' : ''}"><i class="fa-solid fa-location-crosshairs" style="color:var(--red)"></i>
                    <div class="row-main"><div class="row-title">${esc(c.id)} – ${esc(c.art)}</div><div class="row-sub">${esc(c.ort || 'unbekannter Ort')}, ${ago(c.zeit)}</div></div>
                    ${c.zeugenWarten ? `<span class="tag amber"><i class="fa-solid fa-person"></i>${c.zeugenWarten}</span>` : ''}${c.aussagen ? `<span class="tag blue">${c.aussagen} Aussage${c.aussagen > 1 ? 'n' : ''}</span>` : ''}</div>`);
                row.onclick = () => openCrime(c.id);
                list.appendChild(row);
            });
            if (!current) detail.innerHTML = '<div class="empty" style="margin-top:80px"><i class="fa-solid fa-magnifying-glass-location"></i>Tatort auswählen.<br>Zeugen warten am Tatort darauf, befragt zu werden – je früher, desto besser erinnern sie sich.</div>';
        }
        async function openCrime(id) {
            current = id;
            list.querySelectorAll('.row').forEach(r => r.classList.toggle('sel', r.querySelector('.row-title').textContent.startsWith(id)));
            const c = await api('ermCrime', { id });
            if (!c) return;
            const coords = String(c.coords || '').split(',').map(Number);
            const merged = {};
            c.statements.forEach(s => Object.entries(s.known || {}).forEach(([k, v]) => { if (merged[k] === undefined) merged[k] = v; }));
            const chip = (k, label) => `<span class="ev-chip ${merged[k] !== undefined ? 'on' : ''}"><i class="fa-solid fa-${merged[k] !== undefined ? 'check' : 'question'}"></i>${label}</span>`;
            detail.innerHTML = `
                <h2 class="h">${esc(c.id)} – ${esc(c.art)}</h2>
                <div class="lead" style="margin-bottom:14px"><i class="fa-solid fa-location-dot"></i> ${esc(c.ort || 'unbekannter Ort')}, ${fmtDate(c.zeit)} (${ago(c.zeit)})</div>
                <div class="erm-status">
                    <div class="${c.zeugenWarten ? 'warn' : ''}"><b>${c.zeugenWarten}</b>Zeugen warten am Tatort</div>
                    <div><b>${c.statements.length}</b>Aussagen aufgenommen</div>
                    <div class="${c.scentLeft > 0 ? 'ok' : ''}"><b>${c.scentLeft > 0 ? c.scentLeft + ' Min.' : 'verweht'}</b>Fährte für den Hund</div>
                </div>
                <div class="btns" style="margin:14px 0 4px">
                    ${coords.length >= 2 ? '<button class="btn" data-wp><i class="fa-solid fa-route"></i>Navigation zum Tatort</button>' : ''}
                    <button class="btn primary" data-phantom ${c.phantom ? '' : 'disabled title="Noch kein Zeuge konnte die Person beschreiben"'}><i class="fa-solid fa-user-large"></i>Phantombild ansehen</button>
                    <button class="btn" data-fz><i class="fa-solid fa-tower-cell"></i>Funkzellenabfrage beantragen</button>
                    <button class="btn" data-akte><i class="fa-solid fa-folder-plus"></i>Aussagen in Akte</button>
                </div>
                <h3 class="h">Täterbeschreibung aus allen Aussagen</h3>
                <div class="ev-chips">${PARTS.map(p => chip(p[0], p[1])).join('')}${VPARTS.map(p => chip(p[0], p[1])).join('')}</div>
                ${merged.vehicle || merged.vcolor || merged.plate ? `<div class="alertbar amber" style="margin-top:12px"><i class="fa-solid fa-car"></i>Fahrzeug laut Zeugen: ${esc([merged.vehicle || 'Modell unbekannt', merged.vcolor ? 'Farbe ' + merged.vcolor : ''].filter(Boolean).join(', '))}${merged.plate ? `, Kennzeichen beginnt mit „${esc(merged.plate)}“` : ''}</div>` : ''}
                ${merged.weapon ? `<div class="alertbar" style="margin-top:8px"><i class="fa-solid fa-gun"></i>Bewaffnet: ${esc(merged.weapon)}</div>` : ''}
                ${c.flight && merged.flight ? `<div class="alertbar green" style="margin-top:8px"><i class="fa-solid fa-person-running"></i>Flucht Richtung ${esc(c.flight.dir || 'unbekannt')}${c.flight.byVehicle ? ' mit einem Fahrzeug' : ' zu Fuß'}</div>` : ''}
                <h3 class="h">Zeugenaussagen <span class="count">${c.statements.length}</span></h3>
                ${c.statements.length ? c.statements.map(s => `<article class="statement">
                    <header><i class="fa-solid fa-user"></i><b>${esc(s.name)}</b><span>befragt von ${esc(s.befragt_von || '?')}, ${fmtTime(s.befragt_am)} Uhr</span></header>
                    ${(s.aussage || []).map(l => `<p><em>${esc(l[0])}</em>„${esc(l[1])}“</p>`).join('')}
                </article>`).join('') : '<p class="lead">Noch niemand befragt. Fahr zum Tatort – Zeugen sind auf der Karte gelb markiert.</p>'}`;
            const wp = detail.querySelector('[data-wp]');
            if (wp) wp.onclick = () => post('setWaypoint', { x: coords[0], y: coords[1] });
            const pb = detail.querySelector('[data-phantom]');
            if (pb) pb.onclick = () => post('ermShowPhantom', { id: c.id });
            detail.querySelector('[data-fz]').onclick = () => { show('fz'); newRequest(c); };
            detail.querySelector('[data-akte]').onclick = () => {
                const text = `Tatort ${c.id} (${c.art}), ${c.ort || ''}, ${fmtDate(c.zeit)}\n\n` + c.statements.map(s =>
                    `Zeugenaussage ${s.name} (befragt von ${s.befragt_von}, ${fmtDate(s.befragt_am)}):\n` + (s.aussage || []).map(l => `- ${l[0]} ${l[1]}`).join('\n')).join('\n\n');
                const w = WM.open('akten', {});
                setTimeout(() => {
                    const ta = w.body.querySelector('[data-f="inhalt"]');
                    const ti = w.body.querySelector('[data-f="titel"]');
                    if (ti && !ti.value) ti.value = `${c.art} – ${c.ort || c.id}`;
                    const typ = w.body.querySelector('[data-f="typ"]');
                    if (typ) typ.value = 'Ermittlung';
                    if (ta) ta.value = (ta.value ? ta.value + '\n\n' : '') + text;
                }, 150);
            };
        }
        body.querySelector('[data-r]').onclick = () => { loadCrimes(); if (current) openCrime(current); };

        /* ---------------- Funkzellen */
        const fzList = body.querySelector('[data-fzlist]'), fzDetail = body.querySelector('[data-fzdetail]');
        const STATUS = { beantragt: ['wartet auf Staatsanwalt', 'amber'], genehmigt: ['genehmigt', 'green'], abgelehnt: ['abgelehnt', 'red'] };
        let fzState = { list: [], canApprove: false, maxWindow: 60 }, fzCurrent = null;
        async function loadFz() {
            fzState = await api('fzList', {}, true) || fzState;
            fzList.innerHTML = fzState.list.length ? '' : '<div class="empty"><i class="fa-solid fa-tower-cell"></i>Noch keine Anträge.</div>';
            fzState.list.forEach(a => {
                const st = STATUS[a.status] || [a.status, ''];
                const row = h(`<div class="row ${fzCurrent === a.id ? 'sel' : ''}"><div class="row-main"><div class="row-title">#${a.id} – ${esc(a.ort || 'ohne Ort')}</div><div class="row-sub">${esc(a.beantragt_von || '')}, ${fmtDate(a.beantragt_am)}</div></div><span class="tag ${st[1]}">${st[0]}</span></div>`);
                row.onclick = () => openFz(a.id);
                fzList.appendChild(row);
            });
            if (!fzCurrent) fzDetail.innerHTML = `<div class="empty" style="margin-top:80px"><i class="fa-solid fa-tower-cell"></i>Eine Funkzellenabfrage zeigt, welche Handys zur Tatzeit am Tatort eingebucht waren.<br>Sie muss von der Staatsanwaltschaft genehmigt werden${fzState.canApprove ? ' – du darfst selbst genehmigen (Eilkompetenz)' : ''}.</div>`;
        }
        function newRequest(crime) {
            fzCurrent = null;
            fzDetail.innerHTML = `<h2 class="h">Antrag auf Funkzellenabfrage</h2>
                <p class="lead" style="margin-bottom:16px">Abgefragt werden alle Funkzellen im Umkreis von etwa 250 m um den Ort, im gewählten Zeitraum.</p>
                <div class="field"><label>Ort</label><select class="sel-inp" data-src>
                    ${crimes.map(c => `<option value="t:${esc(c.id)}" ${crime && crime.id === c.id ? 'selected' : ''}>Tatort ${esc(c.id)} – ${esc(c.art)}, ${esc(c.ort || '')} (${fmtTime(c.zeit)} Uhr)</option>`).join('')}
                    <option value="me">Meine aktuelle Position (jetzt)</option><option value="wp">Gesetzter Wegpunkt (jetzt)</option></select></div>
                <div class="grid2"><div class="field"><label>Minuten vor der Tatzeit</label><input class="inp" type="number" min="0" max="${fzState.maxWindow}" value="15" data-v></div>
                <div class="field"><label>Minuten nach der Tatzeit</label><input class="inp" type="number" min="0" max="${fzState.maxWindow}" value="15" data-n></div></div>
                <div class="field"><label>Begründung für die Staatsanwaltschaft</label><textarea class="txt" data-g placeholder="Welche Straftat, warum ist die Abfrage erforderlich?"></textarea></div>
                <button class="btn primary" data-send><i class="fa-solid fa-paper-plane"></i>Antrag stellen</button>`;
            fzDetail.querySelector('[data-send]').onclick = async () => {
                const src = fzDetail.querySelector('[data-src]').value;
                const payload = { vorher: Number(fzDetail.querySelector('[data-v]').value), nachher: Number(fzDetail.querySelector('[data-n]').value), grund: fzDetail.querySelector('[data-g]').value };
                if (src.startsWith('t:')) payload.tatort = src.slice(2);
                else {
                    let p = await post(src === 'me' ? 'myPosition' : 'waypointPosition');
                    if (!p || p.none) return toast('Funkzellenabfrage', 'Kein Wegpunkt gesetzt.', 'warning');
                    Object.assign(payload, { x: p.x, y: p.y, ort: p.street, zeit: now() });
                }
                const res = await api('fzRequest', payload);
                if (res) { toast('Funkzellenabfrage', `Antrag #${res.id} gestellt – die Staatsanwaltschaft wurde benachrichtigt.`, 'success'); fzCurrent = res.id; await loadFz(); openFz(res.id); }
            };
        }
        async function openFz(id) {
            fzCurrent = id;
            fzList.querySelectorAll('.row').forEach(r => r.classList.toggle('sel', r.querySelector('.row-title').textContent.startsWith('#' + id + ' ')));
            const a = await api('fzGet', { id });
            if (!a) return;
            const st = STATUS[a.status] || [a.status, ''];
            const res = a.ergebnis;
            fzDetail.innerHTML = `
                <h2 class="h">Funkzellenabfrage #${a.id}</h2>
                <div class="lead" style="margin-bottom:14px"><span class="tag ${st[1]}">${st[0]}</span> ${esc(a.ort || '')}</div>
                <div class="kv">
                    <div>Zeitraum</div><div>${fmtDate(a.von)} bis ${fmtTime(a.bis)} Uhr</div>
                    <div>Tatort</div><div>${a.tatort ? esc(a.tatort) : '–'}</div>
                    <div>Begründung</div><div style="white-space:pre-wrap">${esc(a.grund || '')}</div>
                    <div>Beantragt</div><div>${esc(a.beantragt_von || '')}, ${fmtDate(a.beantragt_am)}</div>
                    ${a.entschieden_von ? `<div>Entschieden</div><div>${esc(a.entschieden_von)}, ${fmtDate(a.entschieden_am)}${a.entscheidung ? `<div class="row-sub" style="white-space:normal">${esc(a.entscheidung)}</div>` : ''}</div>` : ''}
                </div>
                ${a.status === 'beantragt' && a.canApprove ? `<div class="btns" style="margin-top:14px"><button class="btn primary" data-ok><i class="fa-solid fa-stamp"></i>Genehmigen (Eilkompetenz)</button><button class="btn danger" data-no>Ablehnen</button></div>` : ''}
                ${res ? `<h3 class="h">Ergebnis <span class="count">${res.treffer.length} Rufnummer${res.treffer.length === 1 ? '' : 'n'}</span></h3>
                    ${res.treffer.length ? `<table class="tbl"><tr><th>Rufnummer</th><th>Eingebucht</th><th>Abgleich</th><th>Inhaber</th></tr>${res.treffer.map(t => `<tr>
                        <td><b>${esc(t.nummer)}</b></td><td>${fmtTime(t.erst)} – ${fmtTime(t.zuletzt)} Uhr</td>
                        <td>${t.auch && t.auch.length ? t.auch.map(o => `<span class="tag red" title="${esc(o.ort || '')}">auch in #${o.id}</span>`).join(' ') : '<span class="row-sub">–</span>'}</td>
                        <td data-owner="${esc(t.nummer)}"><button class="btn small" data-own="${esc(t.nummer)}"><i class="fa-solid fa-id-card"></i>Bestandsdaten</button></td></tr>`).join('')}</table>
                        ${res.treffer.some(t => t.auch && t.auch.length) ? '<div class="alertbar" style="margin-top:12px"><i class="fa-solid fa-link"></i>Mindestens eine Rufnummer war auch bei einer anderen Abfrage am Tatort.</div>' : ''}`
                    : '<p class="lead">In diesem Zeitraum war kein Handy in den Funkzellen eingebucht.</p>'}` : ''}`;
            const decide = async approve => {
                const d = await dialog(body, { title: approve ? 'Antrag genehmigen' : 'Antrag ablehnen', fields: [{ key: 'reason', label: 'Begründung (optional)', type: 'textarea' }], confirm: approve ? 'Genehmigen' : 'Ablehnen', danger: !approve });
                if (d && await api('fzDecide', { id: a.id, approve, reason: d.reason })) { await loadFz(); openFz(a.id); }
            };
            const ok = fzDetail.querySelector('[data-ok]'), no = fzDetail.querySelector('[data-no]');
            if (ok) ok.onclick = () => decide(true);
            if (no) no.onclick = () => decide(false);
            fzDetail.querySelectorAll('[data-own]').forEach(b => b.onclick = async () => {
                const o = await api('fzOwner', { id: a.id, nummer: b.dataset.own });
                if (!o) return;
                const cell = b.parentElement;
                cell.innerHTML = o.name ? `<a href="#" style="color:var(--accent);font-weight:600">${esc(o.name)}</a>` : '<span class="row-sub">nicht registriert (Prepaid)</span>';
                const link = cell.querySelector('a');
                if (link) link.onclick = e => { e.preventDefault(); WM.open('personen', { identifier: o.identifier }); };
            });
        }
        body.querySelector('[data-new]').onclick = async () => { if (!crimes.length) crimes = await api('ermCrimes', {}, true) || []; newRequest(null); };

        win.on('toast', t => { if (t.title === 'Funkzellenabfrage' && tab === 'fz') { loadFz(); if (fzCurrent) openFz(fzCurrent); } });
        win.onArgs = a => { if (a.crime) { show('tat'); openCrime(a.crime); } };
        loadCrimes();
        if (args) win.onArgs(args);
    },
});

/* ================================================================ VERNEHMUNG (am Tatort) */
const ERM = {
    open(d) {
        const el = document.getElementById('ermWitness');
        el.innerHTML = `<div class="vn">
            <header><div class="vn-avatar"><i class="fa-solid fa-user"></i></div><div><b>${esc(d.name)}</b><span>Zeuge – ${esc(d.art)}, Tatort ${esc(d.crime)}</span></div></header>
            <div class="vn-log"></div>
            <footer><span class="vn-hint">Die Aussage wird automatisch im MDT unter „Ermittlungen“ gespeichert.</span><button class="btn primary" data-done disabled>Weiter …</button></footer>
        </div>`;
        el.classList.remove('hidden');
        const log = el.querySelector('.vn-log'), done = el.querySelector('[data-done]');
        let i = 0, typing = null;
        const next = () => {
            if (i >= d.lines.length) return;
            const [q, a] = d.lines[i++];
            log.appendChild(h(`<div class="vn-q">${esc(q)}</div>`));
            const ans = h('<div class="vn-a"></div>');
            log.appendChild(ans);
            log.scrollTop = log.scrollHeight;
            let k = 0;
            done.disabled = true;
            clearInterval(typing);
            typing = setInterval(() => {
                k += 2;
                ans.textContent = a.slice(0, k);
                log.scrollTop = log.scrollHeight;
                if (k >= a.length) {
                    clearInterval(typing);
                    done.disabled = false;
                    done.textContent = i < d.lines.length ? 'Nächste Frage' : 'Vernehmung beenden';
                }
            }, 18);
        };
        done.onclick = () => { if (i < d.lines.length) next(); else this.close(); };
        this.isOpen = true;
        next();
    },
    close() {
        document.getElementById('ermWitness').classList.add('hidden');
        this.isOpen = false;
        post('ermWitnessDone');
    },

    phantom(d) {
        const el = document.getElementById('ermPhantom');
        if (!d.show) { el.classList.add('hidden'); this.phOpen = false; return; }
        const k = d.known || {};
        el.innerHTML = `<div class="ph-top"><b>PHANTOMBILD</b><span>Tatort ${esc(d.id)}</span></div>
            <aside class="ph-side"><h4>Laut Zeugen</h4>
                ${PARTS.map(p => `<div class="${k[p[0]] ? 'on' : ''}"><i class="fa-solid fa-${k[p[0]] ? 'check' : 'question'}"></i>${p[1]}${p[0] === 'gender' && k.gender ? (d.gender === 'f' ? ': weiblich' : ': männlich') : ''}</div>`).join('')}
                <p>Unbekannte Teile werden neutral dargestellt. Das Gesicht kann ein Zeuge nicht zuverlässig beschreiben.</p>
            </aside>
            <div class="ph-keys"><button data-a="left"><i class="fa-solid fa-rotate-left"></i></button><button data-a="right"><i class="fa-solid fa-rotate-right"></i></button><button data-a="close">Schließen (Esc)</button></div>`;
        el.classList.remove('hidden');
        el.querySelectorAll('[data-a]').forEach(b => b.onclick = () => post('ermPhantom', { action: b.dataset.a }));
        this.phOpen = true;
    },
};

window.addEventListener('message', ({ data: msg }) => {
    if (msg.type === 'ermWitness') ERM.open(msg.data);
    else if (msg.type === 'ermPhantom') ERM.phantom(msg.data);
});
document.addEventListener('keydown', e => {
    if (ERM.phOpen) {
        e.preventDefault(); e.stopImmediatePropagation();
        if (e.key === 'Escape' || e.key === 'Backspace') post('ermPhantom', { action: 'close' });
        else if (e.key === 'ArrowLeft' || e.key === 'a') post('ermPhantom', { action: 'left' });
        else if (e.key === 'ArrowRight' || e.key === 'd') post('ermPhantom', { action: 'right' });
    } else if (ERM.isOpen && (e.key === 'Enter' || e.key === ' ')) {
        e.preventDefault(); e.stopImmediatePropagation();
        const b = document.querySelector('#ermWitness [data-done]');
        if (b && !b.disabled) b.click();
    }
}, true);
