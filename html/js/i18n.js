/* Sprachsystem der Oberfläche (ab 5.1)
   Texte sind auf Deutsch geschrieben. Ist eine andere Sprache gewählt, übersetzt dieser Baustein jeden
   sichtbaren Text, sobald er auf dem Bildschirm erscheint (auch Daten vom Server). Wörterbuch: locales/<sprache>.json */
const I18N = {
    lang: 'de',
    exact: new Map(),
    pats: [],
    memo: new Map(),
    orig: new WeakMap(),     // Textknoten → deutscher Originaltext
    attrs: new WeakMap(),    // Element → { attribut: Original }
    last: new WeakMap(),     // Textknoten → zuletzt von uns gesetzter Text
    obs: null,
    ATTRS: ['placeholder', 'title', 'aria-label', 'data-tip'],

    load(lang, dict) {
        this.lang = lang || 'de';
        this.exact = new Map(); this.pats = []; this.memo = new Map();
        document.documentElement.lang = this.lang;
        if (this.lang !== 'de' && dict) {
            for (const [k, v] of Object.entries(dict)) {
                if (typeof v !== 'string' || !v || k[0] === '_') continue;
                if (!/\{\d+\}/.test(k)) { this.exact.set(k, v); continue; }
                const order = [...k.matchAll(/\{(\d+)\}/g)].map(m => Number(m[1]));
                const src = '^' + k.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/\\\{\d+\\\}/g, '([\\s\\S]*?)') + '$';
                const lits = k.split(/\{\d+\}/).filter(Boolean).sort((a, b) => b.length - a.length);
                this.pats.push({ re: new RegExp(src), out: v, order, need: lits[0] || '', len: k.replace(/\{\d+\}/g, '').length });
            }
            this.pats.sort((a, b) => b.len - a.len);
        }
        this.retranslate();
        this.observe();
    },

    // Einzelnen Text übersetzen (ohne führende/folgende Leerzeichen)
    core(s, depth = 0) {
        const e = this.exact.get(s);
        if (e !== undefined) return e;
        if (s.length < 2 || !/[A-Za-zÄÖÜäöüß]/.test(s)) return s;
        for (const p of this.pats) {
            if (p.need && !s.includes(p.need)) continue;
            const m = p.re.exec(s);
            if (!m) continue;
            return p.out.replace(/\{(\d+)\}/g, (_, n) => {
                const i = p.order.indexOf(Number(n));
                const c = i >= 0 ? m[i + 1] : '';
                if (depth > 0 || !c.trim()) return c;
                const w = /^(\s*)([\s\S]*?)(\s*)$/.exec(c);
                return w[1] + this.core(w[2], depth + 1) + w[3];
            });
        }
        if (depth > 0) return s;
        // Zusammengesetzte Texte: „#12 Titel“, „Teil – Teil“, „Teil · Teil“
        const num = /^(#\d+\s+)([\s\S]+)$/.exec(s);
        if (num) { const r = this.core(num[2], 1); if (r !== num[2]) return num[1] + r; }
        const segs = s.split(/(\s[–·|](?:\s|$))/);
        if (segs.length > 1) {
            let changed = false;
            const out = segs.map((x, i) => {
                if (i % 2 || !x) return x;
                const r = this.core(x, 1);
                if (r !== x) changed = true;
                return r;
            });
            if (changed) return out.join('');
        }
        return s;
    },

    tr(s) {
        if (this.lang === 'de' || typeof s !== 'string' || !s) return s;
        const hit = this.memo.get(s);
        if (hit !== undefined) return hit;
        let out;
        if (s.includes('\n')) out = s.split('\n').map(l => this.trOne(l)).join('\n');
        else out = this.trOne(s);
        if (this.memo.size > 20000) this.memo.clear();
        this.memo.set(s, out);
        return out;
    },
    // Text eines DOM-Knotens: Zeilenumbrüche aus dem Quelltext zählen wie Leerzeichen (außer bei pre/pre-wrap)
    text(s, el) {
        if (this.lang === 'de' || !s.includes('\n')) return this.tr(s);
        let pre = false;
        try { pre = el && /pre/.test(getComputedStyle(el).whiteSpace); } catch (e) { /* ignorieren */ }
        if (pre) return this.tr(s);
        const m = /^(\s*)([\s\S]*?)(\s*)$/.exec(s);
        const flat = m[2].replace(/\s+/g, ' ');
        const out = this.core(flat);
        return out === flat ? s : m[1] + out + m[3];
    },
    trOne(s) {
        const m = /^(\s*)([\s\S]*?)(\s*)$/.exec(s);
        if (!m[2]) return s;
        const t = this.core(m[2]);
        return t === m[2] ? s : m[1] + t + m[3];
    },

    skip(el) {
        return !el || el.closest('textarea, script, style, [contenteditable="true"], .no-i18n, code, svg');
    },

    node(n) {
        if (n.nodeType === 3) {
            const p = n.parentElement;
            if (this.skip(p)) return;
            const cur = n.data;
            if (this.last.get(n) === cur) return;                  // unsere eigene Änderung
            this.orig.set(n, cur);
            const t = this.text(cur, p);
            if (t !== cur) { this.last.set(n, t); n.data = t; } else this.last.set(n, cur);
        } else if (n.nodeType === 1) {
            if (this.skip(n)) return;
            this.attr(n);
            const w = document.createTreeWalker(n, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
            let c;
            while ((c = w.nextNode())) {
                if (c.nodeType === 1) { if (c.tagName === 'TEXTAREA' || c.tagName === 'SCRIPT' || c.tagName === 'STYLE') continue; this.attr(c); }
                else this.node(c);
            }
        }
    },

    attr(el) {
        if (el.closest('.no-i18n')) return;
        let store = this.attrs.get(el);
        for (const a of this.ATTRS) {
            if (!el.hasAttribute(a)) continue;
            const cur = el.getAttribute(a);
            if (store && store['_' + a] === cur) continue;
            store = store || {};
            store[a] = cur;
            const t = this.tr(cur);
            store['_' + a] = t;
            if (t !== cur) el.setAttribute(a, t);
        }
        if (el.tagName === 'INPUT' && /^(button|submit)$/i.test(el.type)) {
            const cur = el.value;
            if (!(store && store._value === cur)) { store = store || {}; store.value = cur; store._value = this.tr(cur); if (store._value !== cur) el.value = store._value; }
        }
        if (store) this.attrs.set(el, store);
    },

    // Alles neu übersetzen (Sprachwechsel): von den gemerkten Originalen ausgehen
    retranslate() {
        if (!document.body) return;
        const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
        let c;
        while ((c = w.nextNode())) {
            if (c.nodeType === 1) {
                const st = this.attrs.get(c);
                if (st) for (const a of this.ATTRS.concat('value')) if (st[a] !== undefined) {
                    const t = this.tr(st[a]); st['_' + a] = t;
                    if (a === 'value') c.value = t; else c.setAttribute(a, t);
                }
                if (!st) this.attr(c);
                continue;
            }
            if (this.skip(c.parentElement)) continue;
            const src = this.orig.has(c) && this.last.get(c) === c.data ? this.orig.get(c) : c.data;
            this.orig.set(c, src);
            const t = this.text(src, c.parentElement);
            this.last.set(c, t);
            if (c.data !== t) c.data = t;
        }
    },

    observe() {
        if (this.obs) return;
        this.obs = new MutationObserver(list => {
            if (this.lang === 'de') return;
            for (const m of list) {
                if (m.type === 'childList') m.addedNodes.forEach(n => this.node(n));
                else if (m.type === 'characterData') this.node(m.target);
                else if (m.type === 'attributes' && m.target.nodeType === 1) this.attr(m.target);
            }
        });
        this.obs.observe(document.body, { childList: true, subtree: true, characterData: true, attributes: true, attributeFilter: this.ATTRS.concat('value') });
    },

    // Für eigenständige Seiten (Wachen-TV): Wörterbuch selbst laden
    async fetchLoad(lang, base = '../locales/') {
        if (!lang || lang === 'de') return this.load('de');
        try {
            const r = await fetch(`${base}${lang}.json`);
            this.load(lang, await r.json());
        } catch (e) { this.load('de'); }
    },
};

// Kurzform für Texte, die nicht im DOM landen (Canvas, Titel, Bestätigungen)
function t(s) { return I18N.tr(s); }
