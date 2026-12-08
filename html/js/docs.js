/* Ausdrucke, Schwarzes Brett, Statistik */

/* ================================================================ AUSDRUCKE */
async function printDoc(kind, id) {
    const res = await api('printDoc', { kind, id });
    if (res) toast('Ausgedruckt', 'Das Dokument liegt in deinem Inventar und kann übergeben werden.', 'success');
}

document.addEventListener('click', e => {
    const b = e.target.closest('[data-print]');
    if (!b) return;
    e.stopPropagation();
    const [kind, id] = b.dataset.print.split(':');
    printDoc(kind, Number(id));
});

const DOC = {
    open: false,
    show(d) {
        const v = document.getElementById('docView');
        const logo = d.logo ? `<img src="${esc(d.logo)}" alt="">` : DEFAULT_LOGO;
        const rows = [];
        if (d.empfaenger) rows.push(['Betroffene Person', esc(d.empfaenger)]);
        if (d.personen && d.personen.length) rows.push(['Beteiligte Personen', d.personen.map(esc).join(', ')]);
        if (d.beamte && d.beamte.length) rows.push(['Beteiligte Beamte', d.beamte.map(esc).join(', ')]);
        if (d.beweise && d.beweise.length) rows.push(['Asservate', d.beweise.map(esc).join(', ')]);
        rows.push(['Datum', fmtDate(d.datum)]);
        let body = '';
        if (d.typ === 'Bußgeldbescheid') {
            body = `<p>Gegen Sie wird wegen der folgenden Ordnungswidrigkeit bzw. Straftat ein Bußgeld festgesetzt:</p>
                <table class="doc-tbl"><tr><th>Tatbestand</th><th>Betrag</th></tr>${(d.postenListe || [[d.posten]]).map(p => `<tr><td>${esc(p[0])}</td><td>${p[1] ? money(p[1]) : ''}</td></tr>`).join('')}
                ${d.ergaenzung ? `<tr><td colspan="2" style="color:#5b6472;text-align:left">Ergänzung: ${esc(d.ergaenzung)}</td></tr>` : ''}
                <tr class="sum"><td>Gesamtbetrag</td><td>${money(d.betrag)}</td></tr></table>
                <p class="doc-note">${esc(d.hinweis || '')}</p>`;
        } else if (d.typ === 'Haftbefehl') {
            body = `<p>Gegen die oben genannte Person wird hiermit Haftbefehl erlassen.</p>
                <h4>Tatvorwurf und Begründung</h4><p class="doc-text">${esc(d.text || '')}</p>
                <p class="doc-note">${d.aktiv ? 'Der Haftbefehl ist vollstreckbar. Alle Polizeibeamten sind angewiesen, die Person festzunehmen.' : 'Dieser Haftbefehl wurde bereits vollstreckt oder aufgehoben.'}</p>`;
        } else if ((d.typ === 'Haftbescheid' || d.typ === 'Entlassungsschein') && d.haft) {
            const x = d.haft, he = n => `${n} HE (${fmtMinutes(Math.round(n * (x.unit || 60) / 60))})`;
            body = d.typ === 'Haftbescheid'
                ? `<p>Die oben genannte Person wurde zum Vollzug einer Freiheitsstrafe in die ${esc(x.anstalt || '')} eingeliefert.</p>
                    <table class="doc-tbl"><tr><th>Angabe</th><th></th></tr><tr><td>Haftzeit</td><td>${he(x.einheiten || 0)}</td></tr><tr><td>Grund / Tatvorwürfe</td><td>${esc(x.grund || '–')}</td></tr>
                    <tr><td>Eingezogene Effekten</td><td>${x.effekten || 0} Position(en)</td></tr></table>
                    <p class="doc-note">Die Haftzeit läuft, solange Sie sich in der Stadt aufhalten. Arbeit in der Anstalt verkürzt die Haft. Fluchtversuche verlängern sie. Ihre Effekten erhalten Sie bei der Entlassung zurück.</p>`
                : `<p>Die oben genannte Person wurde heute aus der ${esc(x.anstalt || '')} entlassen.</p>
                    <table class="doc-tbl"><tr><th>Angabe</th><th></th></tr><tr><td>Verhängte Haft</td><td>${he(x.einheiten || 0)}</td></tr><tr><td>Grund</td><td>${esc(x.grund || '–')}</td></tr>
                    <tr><td>Eingeliefert</td><td>${fmtDate(x.seit)}</td></tr><tr><td>Entlassen</td><td>${fmtDate(x.bis)}</td></tr>${x.arbeit ? `<tr><td>Verkürzt durch Arbeit</td><td>${fmtDuration(x.arbeit)}</td></tr>` : ''}
                    <tr><td>Vermerk</td><td>${esc(x.vermerk || '')}</td></tr></table>
                    <p class="doc-note">Die Effekten wurden vollständig ausgehändigt.</p>`;
        } else {
            body = `<h4>Sachverhalt</h4><p class="doc-text">${esc(d.text || '')}</p>`;
        }
        v.innerHTML = `<div class="doc-paper">
            <button class="doc-close" title="Schließen (Esc)"><i class="fa-solid fa-xmark"></i></button>
            <div class="doc-watermark">${logo}</div>
            <header class="doc-head"><div class="doc-crest">${logo}</div><div><b>${esc(d.authority || d.org || '')}</b><span>${esc(d.address || '')}</span></div>
                <div class="doc-nr">Aktenzeichen<b>${esc(d.nr || '')}</b></div></header>
            <h1>${esc(d.titel || d.typ)}</h1>
            ${d.titel !== d.typ ? `<div class="doc-type">${esc(d.typ)}</div>` : ''}
            <dl class="doc-meta">${rows.map(r => `<dt>${r[0]}</dt><dd>${r[1]}</dd>`).join('')}</dl>
            <div class="doc-body">${body}</div>
            <footer class="doc-foot">
                <div class="doc-sign"><span class="doc-signature">${esc(d.aussteller || '')}</span><i></i>gez. ${esc(d.aussteller || '')}</div>
                <div class="doc-stamp">${logo}<span>${esc(d.org || '')}</span></div>
            </footer>
            <div class="doc-print">Ausgedruckt am ${fmtDate(d.gedruckt)} von ${esc(d.gedrucktVon || '')}, Dokument ${esc(d.id || '')}</div>
        </div>`;
        v.classList.remove('hidden');
        v.querySelector('.doc-close').onclick = () => this.close();
        this.open = true;
    },
    close() {
        document.getElementById('docView').classList.add('hidden');
        this.open = false;
        post('closeDocument');
    },
};

window.addEventListener('message', ({ data: msg }) => { if (msg.type === 'document') DOC.show(msg.data); });
document.addEventListener('keydown', e => {
    if (DOC.open && (e.key === 'Escape' || e.key === 'Backspace')) { e.preventDefault(); e.stopImmediatePropagation(); DOC.close(); }
}, true);

/* ================================================================ SCHWARZES BRETT */
S.board = [];
function boardUnread() {
    const seen = Number(pref('dsp_board_seen', '0')) || 0;
    return S.board.filter(b => b.id > seen).length;
}
async function loadBoard() {
    S.board = await api('boardList', {}, true) || [];
    renderBoardWidget();
    WM.renderTasks();
    Bus.emit('board');
}
function renderBoardWidget() {
    const box = document.getElementById('boardWidget');
    if (!box) return;
    const items = S.board.slice(0, 3);
    if (!items.length) { box.classList.add('hidden'); return; }
    box.classList.remove('hidden');
    box.innerHTML = `<div class="bw-title">Dienstanweisungen${boardUnread() ? `<span class="bw-new">${boardUnread()} neu</span>` : ''}</div>
        ${items.map(b => `<button class="bw-item ${b.wichtig == 1 ? 'imp' : ''}" data-b="${b.id}"><b>${b.wichtig == 1 ? '<i class="fa-solid fa-thumbtack"></i>' : ''}${esc(b.titel)}</b><span>${esc(b.autor || '')}, ${ago(b.erstellt_am)}</span></button>`).join('')}`;
    box.querySelectorAll('[data-b]').forEach(b => b.onclick = () => WM.open('brett', { id: Number(b.dataset.b) }));
}

WM.register({
    id: 'brett', title: 'Schwarzes Brett', icon: 'fa-solid fa-thumbtack', color: '#a0522d', w: 820, h: 680,
    badge: boardUnread,
    render(body, win, args) {
        const can = S.extra && S.extra.canPostBoard;
        body.innerHTML = `<div class="main" data-m></div>`;
        const main = body.querySelector('[data-m]');
        const markSeen = () => {
            const max = S.board.reduce((m, b) => Math.max(m, b.id), 0);
            setPref('dsp_board_seen', String(max));
            renderBoardWidget();
            WM.renderTasks();
        };
        function draw(focus) {
            main.innerHTML = `
                <div style="display:flex;align-items:center;gap:12px;margin-bottom:16px"><h2 class="h" style="margin:0">Dienstanweisungen</h2>
                    ${can ? '<button class="btn primary" data-new style="margin-left:auto"><i class="fa-solid fa-pen"></i>Anweisung veröffentlichen</button>' : ''}</div>
                ${S.board.length ? S.board.map(b => `<article class="post ${b.wichtig == 1 ? 'imp' : ''} ${focus === b.id ? 'focus' : ''}" data-id="${b.id}">
                    <header>${b.wichtig == 1 ? '<span class="tag red"><i class="fa-solid fa-thumbtack"></i>Wichtig</span>' : ''}<h3>${esc(b.titel)}</h3>
                        ${can ? `<button class="btn small danger" data-del="${b.id}" title="Entfernen"><i class="fa-solid fa-trash"></i></button>` : ''}</header>
                    <p>${esc(b.text || '')}</p>
                    <footer>${esc(b.autor || '')}, ${fmtDate(b.erstellt_am)}</footer>
                </article>`).join('') : '<div class="empty"><i class="fa-solid fa-thumbtack"></i>Keine Dienstanweisungen.</div>'}`;
            const nb = main.querySelector('[data-new]');
            if (nb) nb.onclick = async () => {
                const d = await dialog(body, { title: 'Neue Dienstanweisung', confirm: 'Veröffentlichen', fields: [
                    { key: 'titel', label: 'Titel', required: true, placeholder: 'z. B. Schwerpunktkontrollen Legion Square' },
                    { key: 'text', label: 'Text', type: 'textarea' },
                    { key: 'wichtig', label: 'Wichtigkeit', type: 'select', options: [{ value: '', label: 'Normal' }, { value: '1', label: 'Wichtig (oben angeheftet, alle Beamten im Dienst werden benachrichtigt)' }] },
                ] });
                if (d && await api('boardPost', { titel: d.titel, text: d.text, wichtig: d.wichtig === '1' })) loadBoard();
            };
            main.querySelectorAll('[data-del]').forEach(b => b.onclick = async () => {
                if (await dialog(body, { title: 'Anweisung entfernen?', confirm: 'Entfernen', danger: true }) && await api('boardDelete', { id: Number(b.dataset.del) })) loadBoard();
            });
            const f = focus && main.querySelector(`[data-id="${focus}"]`);
            if (f) f.scrollIntoView({ block: 'center' });
            markSeen();
        }
        let focus = args && args.id;
        win.on('board', () => draw(focus));
        win.onArgs = a => { focus = a.id; draw(focus); };
        draw(focus);
        loadBoard();
    },
});

/* ================================================================ STATISTIK */
function barChart(title, days, key, fmt) {
    const max = Math.max(1, ...days.map(d => d[key]));
    const peak = days.reduce((m, d) => (d[key] > m[key] ? d : m), days[0]);
    return `<figure class="chart"><figcaption>${title}</figcaption>
        <div class="bars">${days.map(d => `<div class="bar-col" data-tip="${esc(d.label)}: ${esc(fmt(d[key]))}">
            <span class="bar-val">${d === peak && d[key] > 0 ? esc(fmt(d[key])) : ''}</span>
            <i class="bar" style="height:${Math.max(d[key] > 0 ? 2 : 0, (d[key] / max) * 100)}%"></i>
            <span class="bar-lbl">${esc(d.label)}</span></div>`).join('')}</div>
        <table class="sr-only"><caption>${title}</caption>${days.map(d => `<tr><th>${esc(d.label)}</th><td>${esc(fmt(d[key]))}</td></tr>`).join('')}</table>
    </figure>`;
}

WM.register({
    id: 'statistik', title: 'Statistik', icon: 'fa-solid fa-chart-column', color: '#2f7d6d', w: 1080, h: 760,
    visible: () => !S.extra || S.extra.canViewStats !== false,
    render(body, win) {
        body.innerHTML = '<div class="main" data-m><div class="empty">Lade Statistik …</div></div><div class="chart-tip hidden"></div>';
        const main = body.querySelector('[data-m]'), tip = body.querySelector('.chart-tip');
        async function load() {
            const d = await api('stats');
            if (!d) return;
            const calls7 = d.days.reduce((s, x) => s + x.calls, 0);
            main.innerHTML = `
                <h2 class="h">Die letzten 7 Tage</h2>
                <p class="lead" style="margin-bottom:16px">Stand ${fmtTime(now())} Uhr</p>
                <div class="tiles">
                    <div class="tile"><b>${calls7}</b><span>Einsätze</span><small>${d.openCalls} gerade offen</small></div>
                    <div class="tile"><b>${d.arrests}</b><span>Festnahmen</span><small>${d.custody} Ingewahrsamnahmen</small></div>
                    <div class="tile"><b>${money(d.fineSum)}</b><span>Bußgelder</span><small>${d.fineCount} Bescheide, ${money(d.fineOpen)} offen</small></div>
                    <div class="tile"><b>${d.evidence}</b><span>Asservate gesichert</span><small>${d.records} Akten angelegt</small></div>
                    <div class="tile"><b>${d.warrants}</b><span>offene Haftbefehle</span><small>${d.bolos} aktive Fahndungen</small></div>
                </div>
                <div class="charts">
                    ${barChart('Einsätze pro Tag', d.days, 'calls', v => `${v} Einsätze`)}
                    ${barChart('Bußgelder pro Tag', d.days, 'fines', v => money(v))}
                </div>
                <h3 class="h">Meiste Dienstzeit</h3>
                ${d.top.length ? `<table class="tbl">${d.top.map((t, i) => `<tr><td style="width:40px">${i + 1}.</td><td><b>${esc(t.name)}</b></td><td style="width:160px">${fmtMinutes(t.minuten)}</td></tr>`).join('')}</table>` : '<p class="lead">Noch keine Dienstzeiten.</p>'}`;
            main.querySelectorAll('[data-tip]').forEach(c => {
                c.onmouseenter = () => { tip.textContent = c.dataset.tip; tip.classList.remove('hidden'); };
                c.onmousemove = e => { const r = body.getBoundingClientRect(); tip.style.left = (e.clientX - r.left + 14) + 'px'; tip.style.top = (e.clientY - r.top - 34) + 'px'; };
                c.onmouseleave = () => tip.classList.add('hidden');
            });
        }
        load();
        win.interval(load, 60000);
    },
});

Bus.on('toast', t => { if (t.title === 'Schwarzes Brett') loadBoard(); });
