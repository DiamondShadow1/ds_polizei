/* Gesetzbuch von Redwater County (ab 5.3) – dieselbe Quelle wie ds_doj und ds_stadtverwaltung.
   Gesetz links wählen oder über alle Gesetze suchen. Tatbestände aus dem Bußgeldkatalog lassen sich direkt verhängen. */
const GB_GROUPS = [
    ['Strafrecht', ['StGB', 'WaffG', 'BtMG', 'TierSchG']],
    ['Verkehr', ['StVO', 'LuVG']],
    ['Polizei & Justiz', ['StPO', 'PolG', 'RAO', 'GKG', 'AKSchG']],
    ['Zivil & Verwaltung', ['ZGB', 'FamG', 'GewV', 'MO', 'PressG']],
];
const GB = { data: null, sel: null };

async function gbLoad() {
    if (!GB.data) {
        const d = await api('laws', {}, true);
        if (d && Array.isArray(d.laws) && d.laws.length) GB.data = d;
        else return d || { laws: [] };
    }
    return GB.data;
}

function gbRange(p) {
    const t = [], h = Array.isArray(p.haft) ? p.haft : null, g = Array.isArray(p.geld) ? p.geld : null;
    const rng = (a, b, f) => a === b ? f(a) : (!a ? `bis ${f(b)}` : `${f(a)} – ${f(b)}`);
    if (h) t.push(`<span class="tag red"><i class="fa-solid fa-lock"></i>${rng(h[0], h[1], v => `${v} HE`)}</span>`);
    if (g) t.push(`<span class="tag amber"><i class="fa-solid fa-dollar-sign"></i>${rng(g[0], g[1], money)}</span>`);
    if (p.fs) t.push('<span class="tag">Führerschein</span>');
    if (p.ws) t.push('<span class="tag">Waffenschein</span>');
    return t.join('');
}

function gbText(txt, words) {
    const rx = words.length ? new RegExp(`(${words.map(w => w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|')})`, 'gi') : null;
    const hl = s => { const e = esc(s); return rx ? e.replace(rx, '<mark>$1</mark>') : e; };
    return String(txt || '').split('\n').map(l => {
        const m = l.match(/^(Strafmaß|Rechtsfolge bei Verstoß|Erläuterung|Hinweis):\s*(.*)$/);
        if (!m) return `<span>${hl(l)}</span>`;
        return `<span class="${m[1] === 'Erläuterung' || m[1] === 'Hinweis' ? 'x' : 'p'}">${esc(m[1])}: ${hl(m[2])}</span>`;
    }).join('');
}

WM.register({
    id: 'gesetzbuch', title: 'Gesetzbuch', icon: 'fa-solid fa-book', color: '#8a6d2f', w: 1100, h: 740,
    async render(body) {
        body.style.padding = '0';
        body.innerHTML = `<div class="empty"><i class="fa-solid fa-spinner fa-spin"></i>${t('Gesetzbuch wird geladen …')}</div>`;
        const d = await gbLoad();
        const laws = Array.isArray(d.laws) ? d.laws : [];
        if (!laws.length) {
            body.innerHTML = `<div class="empty"><i class="fa-solid fa-book"></i>${t('Kein Gesetzbuch gefunden (ds_stadtverwaltung/shared/gesetze.lua oder data/gesetze.lua).')}</div>`;
            return;
        }
        const byKurz = {}; laws.forEach(g => (byKurz[g.kurz] = g));
        const count = g => (g.abschnitte || []).reduce((n, a) => n + (a.paragraphen || []).length, 0);
        const used = new Set();
        const groups = GB_GROUPS.map(([name, ks]) => [name, ks.filter(k => byKurz[k]).map(k => (used.add(k), byKurz[k]))]).filter(x => x[1].length);
        const rest = laws.filter(g => !used.has(g.kurz));
        if (rest.length) groups.push(['Weitere', rest]);
        if (!GB.sel || !byKurz[GB.sel]) GB.sel = laws[0].kurz;
        const book = d.book || {};

        body.innerHTML = `<div class="gb">
            <div class="gb-side">${groups.map(([name, ls]) => `<div class="gb-grp">${esc(name)}</div>${ls.map(g => `<button class="gb-law" data-g="${esc(g.kurz)}" title="${esc(g.name)}"><b>${esc(g.kurz)}</b><span>${esc(g.name)}</span><small>${count(g)}</small></button>`).join('')}`).join('')}
                <div class="gb-grp" style="margin-top:18px">${esc(book.stand ? `Stand ${book.stand}` : '')}</div></div>
            <div class="gb-main">
                <div class="gb-bar"><div class="gb-q"><i class="fa-solid fa-magnifying-glass"></i><input class="inp" data-q placeholder="${esc(t('In allen Gesetzen suchen: §, Titel oder Stichwort …'))}"></div>
                    <label><input type="checkbox" data-fine> ${t('nur Bußgeld vor Ort')}</label>
                    <label><input type="checkbox" data-state> ${t('nur Staatsstraftaten')}</label></div>
                <div class="gb-list" data-list></div>
            </div></div>`;
        const list = body.querySelector('[data-list]'), qIn = body.querySelector('[data-q]'), fIn = body.querySelector('[data-fine]'), sIn = body.querySelector('[data-state]');

        const draw = () => {
            const q = qIn.value.trim().toLowerCase(), words = q.split(/\s+/).filter(Boolean);
            const onlyFine = fIn.checked, onlyState = sIn.checked, global = words.length || onlyFine || onlyState;
            body.querySelectorAll('.gb-law').forEach(b => b.classList.toggle('on', !global && b.dataset.g === GB.sel));
            let hits = 0;
            const html = (global ? laws : [byKurz[GB.sel]]).map(g => {
                const secs = (g.abschnitte || []).map(a => {
                    const ps = (a.paragraphen || []).filter(p => (!onlyFine || p.fine) && (!onlyState || /Staatsstraftat/.test(p.hinweis || ''))
                        && (!words.length || words.every(w => `${p.nr} ${g.kurz} ${p.titel} ${p.text}`.toLowerCase().includes(w))));
                    hits += ps.length;
                    if (!ps.length) return '';
                    return `${(g.abschnitte || []).length > 1 ? `<div class="gb-sec">${esc(a.titel)}</div>` : ''}${ps.map(p => `<div class="gb-par">
                        <div class="gb-ph"><span class="gb-nr">${esc(p.nr)} ${esc(g.kurz)}</span><span class="gb-tt">${esc(p.titel)}</span>${/Staatsstraftat/.test(p.hinweis || '') ? `<span class="tag red">${esc(t('Staatsstraftat'))}</span>` : ''}</div>
                        <div class="gb-tx">${gbText(p.text, words)}</div>
                        ${(p.haft || p.geld || p.fs || p.ws || p.fine) ? `<div class="gb-ft">${gbRange(p)}${p.fine ? `<button class="btn small" data-fine-label="${esc(p.fine)}"><i class="fa-solid fa-receipt"></i>${t('Bußgeld verhängen')}</button>` : ''}</div>` : ''}
                    </div>`).join('')}`;
                }).join('');
                return secs ? `${global ? `<div class="gb-head"><h2>${esc(g.name)} (${esc(g.kurz)})</h2></div>` : ''}${secs}` : '';
            }).join('');
            const g = byKurz[GB.sel];
            list.innerHTML = (global
                ? `<div class="gb-count">${hits} ${t('Treffer')}</div>`
                : `<div class="gb-head"><h2>${esc(g.name)} (${esc(g.kurz)})</h2>${g.vorwort ? `<p>${esc(g.vorwort)}</p>` : ''}</div>`)
                + (html || `<div class="empty">${t('Nichts gefunden.')}</div>`);
            list.scrollTop = 0;
        };
        let tm;
        qIn.oninput = () => { clearTimeout(tm); tm = setTimeout(draw, 160); };
        fIn.onchange = sIn.onchange = draw;
        body.querySelector('.gb-side').onclick = e => {
            const b = e.target.closest('[data-g]'); if (!b) return;
            GB.sel = b.dataset.g; qIn.value = ''; fIn.checked = sIn.checked = false; draw();
        };
        list.onclick = e => {
            const b = e.target.closest('[data-fine-label]'); if (!b) return;
            WM.open('bussgeld', { fine: b.dataset.fineLabel });
        };
        draw();
    },
});
