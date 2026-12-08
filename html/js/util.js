/* Hilfsfunktionen & gemeinsamer Zustand */
const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'ds_polizei';

const S = {
    open: false,
    mode: 'tablet',
    me: {},
    org: {},
    fms: {},
    fines: [],
    recordTypes: [],
    map: {},
    dutyStart: null,
    timeOffset: 0,           // Server-Uhr minus lokale Uhr (Sekunden)
    dispatch: { calls: [], units: [] },
    positions: [],
};

const Bus = {
    h: {},
    on(ev, fn) { (this.h[ev] = this.h[ev] || []).push(fn); return () => this.off(ev, fn); },
    off(ev, fn) { this.h[ev] = (this.h[ev] || []).filter(f => f !== fn); },
    emit(ev, d) { (this.h[ev] || []).slice().forEach(f => { try { f(d); } catch (e) { console.error(e); } }); },
};

async function post(cb, data = {}) {
    if (window.DS_MOCK) return window.DS_MOCK(cb, data);
    try {
        const r = await fetch(`https://${RES}/${cb}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) });
        return await r.json();
    } catch (e) { return { ok: false, error: 'Keine Verbindung' }; }
}

/** Server-Aktion. Gibt data zurück oder null (Fehler wird als Toast angezeigt). */
async function api(name, data = {}, quiet = false) {
    const res = await post('action', { name, data });
    if (!res || !res.ok) {
        if (!quiet) toast('Fehler', (res && res.error) || 'Aktion fehlgeschlagen', 'error');
        return null;
    }
    return res.data === undefined ? true : res.data;
}

function esc(s) {
    return String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

function h(html) {
    const t = document.createElement('template');
    t.innerHTML = html.trim();
    return t.content.firstElementChild;
}

function now() { return Math.floor(Date.now() / 1000) + S.timeOffset; }
function pad(n) { return String(n).padStart(2, '0'); }
function fmtDate(ts) {
    if (!ts) return '–';
    const d = new Date(ts * 1000), hm = `${pad(d.getHours())}:${pad(d.getMinutes())}`;
    if (window.I18N && I18N.lang === 'en') return `${pad(d.getMonth() + 1)}/${pad(d.getDate())}/${d.getFullYear()} ${hm}`;
    return `${pad(d.getDate())}.${pad(d.getMonth() + 1)}.${d.getFullYear()} ${hm}`;
}
function fmtTime(ts) { if (!ts) return '–'; const d = new Date(ts * 1000); return `${pad(d.getHours())}:${pad(d.getMinutes())}`; }
function fmtDuration(sec) { sec = Math.max(0, Math.floor(sec)); return `${pad(Math.floor(sec / 3600))}:${pad(Math.floor(sec / 60) % 60)}:${pad(sec % 60)}`; }
function fmtMinutes(min) { min = Number(min) || 0; const hh = Math.floor(min / 60); return t(hh > 0 ? `${hh} Std. ${min % 60} Min.` : `${min} Min.`); }
function ago(ts) { const d = now() - ts; if (d < 60) return t('gerade eben'); if (d < 3600) return t(`vor ${Math.floor(d / 60)} Min.`); if (d < 86400) return t(`vor ${Math.floor(d / 3600)} Std.`); return fmtDate(ts); }
function money(n) {
    const lang = window.I18N ? I18N.lang : 'de';
    if (lang === 'en') return '$' + Number(n || 0).toLocaleString('en-US');
    return Number(n || 0).toLocaleString(lang === 'pl' ? 'pl-PL' : 'de-DE') + ' $';
}
function debounce(fn, ms) { let t; return (...a) => { clearTimeout(t); t = setTimeout(() => fn(...a), ms); }; }
function initials(name) { return String(name || '?').split(/\s+/).map(p => p[0]).slice(0, 2).join('').toUpperCase(); }

function fmsInfo(status) { return S.fms[String(status)] || { short: String(status), label: 'Unbekannt', color: '#8e8e93' }; }
function fmsChip(status) { const f = fmsInfo(status); return `<span class="fms-chip" style="background:${f.color}" title="${esc(f.label)}">${esc(status)}</span>`; }

function toast(title, text, type = 'info', ms = 5000) {
    const box = document.getElementById('toasts');
    if (!box) return;
    const t = h(`<div class="toast ${type}"><b>${esc(title)}</b><span>${esc(text)}</span></div>`);
    box.appendChild(t);
    setTimeout(() => t.remove(), ms);
    while (box.children.length > 4) box.firstElementChild.remove();
}

/** Kleiner modaler Dialog innerhalb eines Fensters. fields: [{key,label,type,options,value,required}] */
function dialog(container, { title, fields = [], confirm = 'Speichern', danger = false, text = '' }) {
    return new Promise(resolve => {
        const back = h(`<div class="modal-back"><div class="modal"><h4>${esc(title)}</h4>${text ? `<p class="lead" style="margin-bottom:14px">${esc(text)}</p>` : ''}<form></form>
            <div class="btns" style="justify-content:flex-end;margin-top:6px"><button type="button" class="btn" data-x>Abbrechen</button><button type="button" class="btn ${danger ? 'danger' : 'primary'}" data-ok>${esc(confirm)}</button></div></div></div>`);
        const form = back.querySelector('form');
        fields.forEach(f => {
            let inp;
            if (f.type === 'textarea') inp = `<textarea class="txt" name="${f.key}" rows="4">${esc(f.value || '')}</textarea>`;
            else if (f.type === 'select') inp = `<select class="sel-inp" name="${f.key}">${f.options.map(o => `<option value="${esc(o.value ?? o)}" ${String(o.value ?? o) === String(f.value) ? 'selected' : ''}>${esc(o.label ?? o)}</option>`).join('')}</select>`;
            else inp = `<input class="inp" name="${f.key}" type="${f.type || 'text'}" value="${esc(f.value || '')}" placeholder="${esc(f.placeholder || '')}">`;
            form.appendChild(h(`<div class="field"><label>${esc(f.label)}</label>${inp}</div>`));
        });
        const close = v => { back.remove(); resolve(v); };
        back.querySelector('[data-x]').onclick = () => close(null);
        back.querySelector('[data-ok]').onclick = () => {
            const out = {};
            for (const f of fields) {
                const v = form.elements[f.key].value.trim();
                if (f.required && !v) { form.elements[f.key].focus(); return; }
                out[f.key] = v;
            }
            close(out);
        };
        form.onsubmit = e => { e.preventDefault(); back.querySelector('[data-ok]').click(); };
        container.appendChild(back);
        const first = form.querySelector('input,textarea,select');
        if (first) setTimeout(() => first.focus(), 30);
    });
}

/** Personensuche mit Vorschlagsliste. onPick({identifier,name}) */
function personPicker(input, onPick) {
    const wrap = input.closest('.suggest') || input.parentElement;
    let list = null;
    const hide = () => { if (list) { list.remove(); list = null; } };
    const search = debounce(async () => {
        const q = input.value.trim();
        if (q.length < 2) return hide();
        const rows = await api('searchPersons', { query: q }, true) || [];
        hide();
        list = h('<div class="suggest-list"></div>');
        if (!rows.length) list.appendChild(h('<div class="empty" style="padding:14px">Keine Person gefunden</div>'));
        rows.forEach(r => {
            const row = h(`<div class="row"><div class="row-main"><div class="row-title">${esc(r.name)}</div><div class="row-sub">geb. ${esc(r.dateofbirth || '–')}</div></div></div>`);
            row.onmousedown = e => { e.preventDefault(); onPick({ identifier: r.identifier, name: r.name }); input.value = ''; hide(); };
            list.appendChild(row);
        });
        wrap.appendChild(list);
    }, 280);
    input.addEventListener('input', search);
    input.addEventListener('blur', () => setTimeout(hide, 150));
}

const DEFAULT_LOGO = `<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg"><path d="M50 4 61 32 92 33 68 52 77 82 50 65 23 82 32 52 8 33 39 32Z" fill="currentColor" opacity=".9"/><circle cx="50" cy="47" r="14" fill="none" stroke="#0c2342" stroke-width="3.5"/><circle cx="50" cy="47" r="6" fill="#0c2342"/></svg>`;
