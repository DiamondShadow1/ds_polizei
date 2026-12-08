/* Justizvollzug (ab 4.5.0): Programm im MDT und Haft-Anzeige für Häftlinge */

const JAIL_ST = { haft: ['red', 'in Haft'], wartet: ['amber', 'wartet auf Einlieferung'], freigabe: ['green', 'entlassen – noch nicht da'],
    entlassen: ['green', 'entlassen'], geflohen: ['red', 'GEFLOHEN'], gefasst: ['amber', 'geflohen – wieder gefasst'], aufgehoben: ['', 'aufgehoben'] };
const heLabel = (sec, unit) => `${Math.ceil(Math.max(0, sec) / (unit || 60))} HE`;

/* ================================================================ HAFT-ANZEIGE (Häftling) */
const JailHud = {
    d: null, t: null, at: 0,
    update(d) {
        const el = document.getElementById('jailHud');
        clearInterval(this.t);
        if (!d) { this.d = null; el.classList.add('hidden'); return; }
        this.d = d;
        this.at = Date.now();
        el.classList.remove('hidden');
        this.draw();
        this.t = setInterval(() => this.draw(), 1000);
    },
    draw() {
        const d = this.d;
        if (!d) return;
        const rest = Math.max(0, d.rest - Math.floor((Date.now() - this.at) / 1000));
        const pct = d.total > 0 ? Math.min(100, Math.max(0, (1 - rest / d.total) * 100)) : 0;
        document.getElementById('jailHud').innerHTML = `
            <div class="jh-top"><i class="fa-solid fa-building-shield"></i><span>${esc(d.name || 'Justizvollzug')}</span><em>${heLabel(rest, d.unit)}</em></div>
            <div class="jh-time">${fmtDuration(rest)}</div>
            <div class="jh-bar"><i style="width:${pct.toFixed(1)}%"></i></div>
            ${d.grund ? `<div class="jh-why">${esc(String(d.grund).slice(0, 90))}</div>` : ''}
            <div class="jh-hint"><i class="fa-solid fa-broom"></i>Arbeit an den Markierungen im Hof verkürzt die Haft${d.arbeit ? ` (bisher −${Math.round(d.arbeit / 60)} Min.)` : ''}</div>`;
    },
};

/* ================================================================ PROGRAMM JUSTIZVOLLZUG */
WM.register({
    id: 'vollzug', title: 'Justizvollzug', icon: 'fa-solid fa-building-shield', color: '#8a3b3b', w: 1180, h: 740,
    visible: () => !!(S.extra && S.extra.jail),
    render(body, win) {
        body.innerHTML = `<div class="col">
            <div class="tabs">
                <button class="tab on" data-t="insassen"><i class="fa-solid fa-user-lock"></i> Insassen <span class="count" data-c="insassen"></span></button>
                <button class="tab" data-t="buch"><i class="fa-solid fa-book"></i> Haftbuch</button>
                <div style="margin-left:auto;display:flex;gap:10px;align-items:center"><span class="lead" data-info style="margin:0"></span>
                    <button class="btn primary" data-new><i class="fa-solid fa-user-lock"></i>Person einliefern</button></div>
            </div>
            <div class="main" data-m></div></div>`;
        const main = body.querySelector('[data-m]');
        let tab = 'insassen', data = null, loadedAt = 0;

        const restOf = r => r.online ? Math.max(0, r.rest - Math.floor((Date.now() - loadedAt) / 1000)) : r.rest;

        function draw() {
            if (!data) return;
            body.querySelectorAll('.tab').forEach(t => t.classList.toggle('on', t.dataset.t === tab));
            const act = data.active || [];
            body.querySelector('[data-c="insassen"]').textContent = act.length || '';
            body.querySelector('[data-info]').textContent = `${data.name} · 1 HE = ${data.unit} Sek.`;
            body.querySelector('[data-new]').style.display = data.canJail ? '' : 'none';
            if (tab === 'buch') {
                const rec = data.recent || [];
                main.innerHTML = rec.length ? `<table class="tbl"><tr><th>Person</th><th>Haftzeit</th><th>Grund</th><th>Eingeliefert</th><th>Ende</th><th>Status</th></tr>${rec.map(r => {
                    const st = JAIL_ST[r.status] || ['', r.status];
                    return `<tr><td><a href="#" data-p="${esc(r.identifier)}" style="color:var(--accent);font-weight:600">${esc(r.name)}</a><div class="row-sub">JV-${String(r.id).padStart(5, '0')}</div></td>
                        <td>${r.einheiten} HE${r.arbeit ? `<div class="row-sub">Arbeit −${fmtDuration(r.arbeit)}</div>` : ''}</td><td>${esc(r.grund || '–')}</td>
                        <td>${fmtDate(r.eingeliefert_am)}<div class="row-sub">${esc(r.eingeliefert_von || '')}</div></td>
                        <td>${r.entlassen_am ? fmtDate(r.entlassen_am) : '–'}<div class="row-sub">${esc(r.vermerk || '')}</div></td>
                        <td><span class="tag ${st[0]}">${esc(st[1])}</span>${r.fluchtversuche ? `<div class="row-sub">${r.fluchtversuche} Fluchtversuch(e)</div>` : ''}</td></tr>`;
                }).join('')}</table>` : '<div class="empty" style="margin-top:70px"><i class="fa-solid fa-book"></i>Noch keine abgeschlossenen Haftstrafen.</div>';
            } else {
                main.innerHTML = act.length ? `<div class="jail-grid">${act.map(r => {
                    const st = JAIL_ST[r.status] || ['', r.status];
                    const total = (r.einheiten || 0) * data.unit;
                    const rest = restOf(r);
                    const pct = total ? Math.min(100, (1 - rest / total) * 100) : 0;
                    return `<div class="jail-card ${r.status}">
                        <div class="jc-head"><div class="jc-av">${esc(initials(r.name))}</div><div style="flex:1;min-width:0"><a href="#" data-p="${esc(r.identifier)}" class="jc-name">${esc(r.name)}</a>
                            <div class="row-sub">JV-${String(r.id).padStart(5, '0')} · seit ${fmtDate(r.eingeliefert_am)}</div></div>
                            <span class="tag ${st[0]}">${esc(st[1])}</span></div>
                        <div class="jc-time"><b data-rest="${r.id}">${r.status === 'haft' ? fmtDuration(rest) : `${r.einheiten} HE`}</b><span>${r.status === 'haft' ? `Rest von ${r.einheiten} HE · ${r.online ? '<i class="dot on"></i>in der Stadt' : '<i class="dot"></i>nicht da (Zeit ruht)'}` : r.status === 'wartet' ? 'wird beim nächsten Einloggen eingeliefert' : 'Effekten beim nächsten Einloggen'}</span></div>
                        <div class="jc-bar"><i data-bar="${r.id}" style="width:${pct.toFixed(1)}%"></i></div>
                        <div class="jc-why">${esc(r.grund || 'ohne Angabe')}</div>
                        <div class="row-sub">Eingeliefert von ${esc(r.eingeliefert_von || '–')}${r.akte ? ` · <a href="#" data-akte="${r.akte}" style="color:var(--accent)">Akte AK-${String(r.akte).padStart(5, '0')}</a>` : ''}${r.arbeit ? ` · Arbeit −${fmtDuration(r.arbeit)}` : ''}${r.fluchtversuche ? ` · <b style="color:var(--red)">${r.fluchtversuche} Fluchtversuch(e)</b>` : ''}</div>
                        <div class="btns" style="margin-top:10px">
                            ${data.canEdit && r.status !== 'freigabe' ? `<button class="btn small" data-edit="${r.id}"><i class="fa-solid fa-clock-rotate-left"></i>Haftzeit ändern</button>` : ''}
                            ${data.canRelease && r.status !== 'freigabe' ? `<button class="btn small danger" data-rel="${r.id}"><i class="fa-solid fa-door-open"></i>${r.status === 'wartet' ? 'Aufheben' : 'Entlassen'}</button>` : ''}</div>
                    </div>`;
                }).join('')}</div>` : '<div class="empty" style="margin-top:70px"><i class="fa-solid fa-building-shield"></i>Zurzeit sitzt niemand in Haft.<br>Einliefern: hier im MDT (Person neben dir) oder am Ped der Einlieferung.</div>';
            }
            main.querySelectorAll('[data-p]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('personen', { identifier: a.dataset.p }); });
            main.querySelectorAll('[data-akte]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('akten', { id: Number(a.dataset.akte) }); });
            main.querySelectorAll('[data-edit]').forEach(b => b.onclick = async () => {
                const r = act.find(x => x.id === Number(b.dataset.edit));
                const d = await dialog(body, { title: `Haftzeit ändern – ${r.name}`, text: 'Positive Zahl verlängert, negative verkürzt die Haft.', confirm: 'Übernehmen',
                    fields: [{ key: 'he', label: 'Hafteinheiten (z. B. 10 oder -5)', type: 'number', value: '5', required: true }] });
                if (d && await api('jailEdit', { id: r.id, einheiten: Number(d.he) })) { toast('Justizvollzug', 'Haftzeit geändert.', 'success'); load(); }
            });
            main.querySelectorAll('[data-rel]').forEach(b => b.onclick = async () => {
                const r = act.find(x => x.id === Number(b.dataset.rel));
                if (!(await dialog(body, { title: 'Entlassen?', text: `${r.name} wird vorzeitig entlassen und bekommt die Effekten zurück.`, confirm: 'Entlassen', danger: true }))) return;
                if (await api('jailRelease', { id: r.id })) { toast('Justizvollzug', `${r.name} entlassen.`, 'success'); load(); }
            });
        }

        function admit() {
            const back = h(`<div class="modal-back"><div class="modal" style="width:520px"><h4>Person einliefern</h4>
                <p class="lead" style="margin-bottom:12px">Die Person muss neben dir stehen. Sie wird in die ${esc(data ? data.name : '')} gebracht, ihre Effekten werden eingezogen.</p>
                <div class="field"><label>Person</label><div class="suggest"><input class="inp" placeholder="Name suchen"></div><div data-picked style="margin-top:6px"></div></div>
                <div class="grid2"><div class="field"><label>Haftzeit (HE)</label><input class="inp" type="number" min="1" max="${data ? data.max : 600}" value="10" data-he></div>
                <div class="field"><label>Akte (Nr., optional)</label><input class="inp" type="number" min="1" data-ak></div></div>
                <div class="field"><label>Grund / Tatvorwürfe</label><textarea class="txt" rows="3" data-g style="min-height:80px"></textarea></div>
                <div class="btns" style="justify-content:flex-end"><button class="btn" data-x>Abbrechen</button><button class="btn primary" data-ok><i class="fa-solid fa-user-lock"></i>Einliefern</button></div></div></div>`);
            let person = null;
            personPicker(back.querySelector('.suggest input'), p => { person = p; back.querySelector('[data-picked]').innerHTML = `<span class="chip">${esc(p.name)}</span>`; });
            back.querySelector('[data-x]').onclick = () => back.remove();
            back.querySelector('[data-ok]').onclick = async () => {
                if (!person) return toast('Justizvollzug', 'Bitte zuerst die Person auswählen.', 'warning');
                const g = back.querySelector('[data-g]').value.trim();
                if (g.length < 3) return toast('Justizvollzug', 'Bitte den Grund angeben.', 'warning');
                const r = await api('jailIntake', { identifier: person.identifier, einheiten: Number(back.querySelector('[data-he]').value), grund: g, akte: Number(back.querySelector('[data-ak]').value) || null });
                if (r) { back.remove(); toast('Justizvollzug', r.online ? `${person.name} eingeliefert.` : `${person.name} wird beim nächsten Einloggen eingeliefert.`, 'success'); load(); }
            };
            body.appendChild(back);
        }

        async function load() { const d = await api('jailList'); if (d) { data = d; loadedAt = Date.now(); draw(); } }
        body.querySelectorAll('.tab').forEach(t => t.onclick = () => { tab = t.dataset.t; draw(); });
        body.querySelector('[data-new]').onclick = admit;
        win.interval(() => {
            if (!data || tab !== 'insassen') return;
            (data.active || []).forEach(r => {
                if (r.status !== 'haft') return;
                const el = main.querySelector(`[data-rest="${r.id}"]`), bar = main.querySelector(`[data-bar="${r.id}"]`);
                const rest = restOf(r), total = r.einheiten * data.unit;
                if (el) el.textContent = fmtDuration(rest);
                if (bar && total) bar.style.width = `${Math.min(100, (1 - rest / total) * 100).toFixed(1)}%`;
            });
        }, 1000);
        win.interval(load, 20000);
        load();
    },
});
