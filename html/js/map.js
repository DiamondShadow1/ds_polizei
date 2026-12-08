/* Live-Map: Positionen aller Beamten im Dienst, offene Einsätze und Blitzer – Ebenen einzeln schaltbar
   Karte als Kacheln (wie Google Maps): nur der sichtbare Ausschnitt in passender Auflösung wird geladen → scharf bei jedem Zoom.
   Ohne Kacheln (img/map/info.json fehlt) wird das einzelne Kartenbild genutzt. */
const MapLayers = {
    KEY: 'dsp_map_layers',
    get() { try { return Object.assign({ units: true, calls: true, radars: true }, JSON.parse(pref(this.KEY) || '{}')); } catch (e) { return { units: true, calls: true, radars: true }; } },
    set(v) { setPref(this.KEY, JSON.stringify(v)); },
};
WM.register({
    id: 'livemap', title: 'Live-Map', icon: 'fa-solid fa-map-location-dot', color: '#2e9d57', w: 1180, h: 760, maxOnConsole: false,
    render(body, win, args) {
        body.innerHTML = `<div class="lm">
            <div class="lm-view">
                <div class="lm-tiles"></div>
                <div class="lm-markers"></div>
                <div class="lm-layers">
                    <button data-layer="units"><i class="fa-solid fa-user-shield"></i>Einheiten<b data-c="units"></b></button>
                    <button data-layer="calls"><i class="fa-solid fa-location-dot"></i>Einsätze<b data-c="calls"></b></button>
                    <button data-layer="radars"><i class="fa-solid fa-camera"></i>Blitzer<b data-c="radars"></b></button>
                </div>
                <div class="lm-tools">
                    <button data-z="1" title="Hineinzoomen"><i class="fa-solid fa-plus"></i></button>
                    <button data-z="-1" title="Herauszoomen"><i class="fa-solid fa-minus"></i></button>
                    <button data-follow title="Mir folgen"><i class="fa-solid fa-location-crosshairs"></i></button>
                    <button data-fit title="Ganze Karte"><i class="fa-solid fa-expand"></i></button>
                    <button data-calib title="Karte kalibrieren"><i class="fa-solid fa-ruler-combined"></i></button>
                </div>
                <div class="lm-coords">–</div>
            </div>
            <div class="lm-side"><div class="ls-head"><b>Im Dienst</b><span class="count" data-n></span></div><div class="list" data-list></div></div>
        </div>`;
        const view = body.querySelector('.lm-view'), tilesBox = body.querySelector('.lm-tiles');
        const markers = body.querySelector('.lm-markers'), coordsBox = body.querySelector('.lm-coords'), list = body.querySelector('[data-list]');
        let W = 4096, H = 4096;
        const t = { s: 0.15, x: 0, y: 0 };
        let follow = false, calib = null, radars = [], layers = MapLayers.get();
        const layerBtns = body.querySelectorAll('[data-layer]');
        const paintLayers = () => layerBtns.forEach(b => b.classList.toggle('on', !!layers[b.dataset.layer]));
        layerBtns.forEach(b => b.onclick = () => { layers[b.dataset.layer] = !layers[b.dataset.layer]; MapLayers.set(layers); paintLayers(); drawMarkers(); });
        paintLayers();
        async function loadRadars() { const r = await api('radarList', {}, true); if (Array.isArray(r)) { radars = r; drawMarkers(); } }

        // ---------- Kartenquelle: Kacheln (bevorzugt) oder ein einzelnes Bild ----------
        let T = null, single = null, under = null;
        const tileEls = new Map();
        async function loadSource() {
            const path = S.map.tiles;
            if (path) {
                try {
                    const r = await fetch(`${path}/info.json`, { cache: 'no-store' });
                    if (r.ok) {
                        const info = await r.json();
                        if (info && info.width && info.height && info.maxZoom != null) {
                            T = { path, ts: info.tileSize || 256, maxZoom: info.maxZoom, minZoom: info.minZoom || 0, ext: info.ext || 'jpg' };
                            W = info.width; H = info.height;
                            // Übersichtsbild (gröbste Ebene) als Unterlage, damit beim Nachladen nie Löcher entstehen
                            under = new Image();
                            under.className = 'lm-under';
                            under.src = `${path}/${T.minZoom}/0_0.${T.ext}`;
                            tilesBox.appendChild(under);
                            fit();
                            return;
                        }
                    }
                } catch (e) { /* keine Kacheln → Einzelbild */ }
            }
            single = new Image();
            single.className = 'lm-single';
            single.onload = () => { W = single.naturalWidth; H = single.naturalHeight; fit(); };
            single.onerror = () => { coordsBox.textContent = 'Kein Kartenbild gefunden (html/img/map.jpg) – Raster wird angezeigt'; };
            single.src = S.map.image || 'img/map.jpg';
            tilesBox.appendChild(single);
        }

        const B = () => S.map.bounds;
        const toPx = (x, y) => ({ x: (x - B().minX) / (B().maxX - B().minX) * W, y: (B().maxY - y) / (B().maxY - B().minY) * H });
        const toWorld = (px, py) => ({ x: B().minX + px / W * (B().maxX - B().minX), y: B().maxY - py / H * (B().maxY - B().minY) });
        const screenToPx = (cx, cy) => { const r = view.getBoundingClientRect(); return { x: (cx - r.left - t.x) / t.s, y: (cy - r.top - t.y) / t.s }; };
        const fitScale = () => Math.min(view.clientWidth / W, view.clientHeight / H) || 0.15;
        // Weiter als ~1,3 Bildschirmpixel pro Kartenpixel zu zoomen bringt nichts mehr – nur Matsch (feiner = größeres Kartenbild)
        const maxScale = () => T ? 1.3 : 1.0;
        const detailScale = f => Math.min(maxScale(), Math.max(t.s, fitScale() * (f || 3)));

        function place(el, x, y, w, h) {
            el.style.left = x + 'px'; el.style.top = y + 'px';
            el.style.width = w + 'px'; el.style.height = h + 'px';
        }

        function renderMap() {
            if (single) { place(single, t.x, t.y, W * t.s, H * t.s); return; }
            if (!T) return;
            if (under) place(under, t.x, t.y, W * t.s, H * t.s);
            const vw = view.clientWidth, vh = view.clientHeight;
            const dpr = window.devicePixelRatio || 1;
            // Ebene wählen: so grob wie möglich, so fein wie nötig
            let z = T.maxZoom + Math.ceil(Math.log2(t.s * dpr) - 0.15);
            z = Math.max(T.minZoom, Math.min(T.maxZoom, z));
            const f = Math.pow(2, z - T.maxZoom);            // Ebenen-Pixel pro Karten-Pixel
            const lw = Math.ceil(W * f), lh = Math.ceil(H * f);
            const cols = Math.ceil(lw / T.ts), rows = Math.ceil(lh / T.ts);
            const cell = T.ts / f;                            // Karten-Pixel pro Kachel
            const x0 = Math.max(0, Math.floor((-t.x / t.s) / cell)), x1 = Math.min(cols - 1, Math.floor(((vw - t.x) / t.s) / cell));
            const y0 = Math.max(0, Math.floor((-t.y / t.s) / cell)), y1 = Math.min(rows - 1, Math.floor(((vh - t.y) / t.s) / cell));
            const want = new Set();
            for (let j = y0; j <= y1; j++) {
                for (let i = x0; i <= x1; i++) {
                    const key = `${z}/${i}_${j}`;
                    want.add(key);
                    let el = tileEls.get(key);
                    if (!el) {
                        el = new Image();
                        el.className = 'lm-tile';
                        el.onload = () => el.classList.add('ok');
                        el.src = `${T.path}/${key}.${T.ext}`;
                        tileEls.set(key, el);
                        tilesBox.appendChild(el);
                    }
                    const tw = Math.min(T.ts, lw - i * T.ts) / f, th = Math.min(T.ts, lh - j * T.ts) / f;
                    // +0.5 px Überlappung gegen feine Linien zwischen den Kacheln
                    place(el, t.x + i * cell * t.s, t.y + j * cell * t.s, tw * t.s + 0.5, th * t.s + 0.5);
                }
            }
            for (const [key, el] of tileEls) {
                if (!want.has(key)) { el.remove(); tileEls.delete(key); }
            }
        }

        function apply() {
            renderMap();
            drawMarkers();
        }
        function centerOn(px, py, s) {
            if (s) t.s = Math.min(maxScale(), s);
            t.x = view.clientWidth / 2 - px * t.s;
            t.y = view.clientHeight / 2 - py * t.s;
            apply();
        }
        function fit() {
            t.s = fitScale();
            t.x = (view.clientWidth - W * t.s) / 2;
            t.y = (view.clientHeight - H * t.s) / 2;
            apply();
        }
        function zoom(f, cx, cy) {
            const r = view.getBoundingClientRect();
            cx = cx ?? r.left + view.clientWidth / 2; cy = cy ?? r.top + view.clientHeight / 2;
            const p = screenToPx(cx, cy);
            t.s = Math.min(maxScale(), Math.max(fitScale() * 0.6, t.s * f));
            t.x = cx - r.left - p.x * t.s;
            t.y = cy - r.top - p.y * t.s;
            apply();
        }

        function drawMarkers() {
            markers.innerHTML = '';
            const openCalls = S.dispatch.calls.filter(c => c.status === 'offen' && c.coords);
            const cnt = { units: S.positions.length, calls: openCalls.length, radars: radars.length };
            body.querySelectorAll('[data-c]').forEach(b => { b.textContent = cnt[b.dataset.c] || ''; });
            if (layers.radars) radars.forEach(r => {
                const p = toPx(r.x, r.y);
                const m = h(`<div class="lm-radar ${r.active ? '' : 'off'} ${r.typ === 'mobil' ? 'mob' : ''}" style="left:${p.x * t.s + t.x}px;top:${p.y * t.s + t.y}px" title="${esc(r.name)} – ${r.limit} km/h${r.active ? '' : ' (aus)'} · ${r.today} Messungen in 24 h"><b>${r.limit}</b><i class="fa-solid fa-camera"></i></div>`);
                m.onclick = () => WM.open('verkehr', { radar: r.id });
                markers.appendChild(m);
            });
            if (layers.calls) openCalls.forEach(c => {
                const p = toPx(c.coords.x, c.coords.y);
                if (c.area) {   // ungefährer Bereich (z. B. Notruf über Sky Phone)
                    const q = toPx(c.coords.x + c.area, c.coords.y), r = Math.max(10, Math.abs(q.x - p.x) * t.s);
                    markers.appendChild(h(`<div class="lm-area p${c.priority}" style="left:${p.x * t.s + t.x}px;top:${p.y * t.s + t.y}px;width:${r * 2}px;height:${r * 2}px"></div>`));
                }
                const m = h(`<i class="lm-call p${c.priority} fa-solid fa-location-dot" title="#${c.id} ${esc(c.title)}" style="left:${p.x * t.s + t.x}px;top:${p.y * t.s + t.y}px"></i>`);
                m.onclick = () => WM.open('leitstelle', { call: c.id });
                markers.appendChild(m);
            });
            if (layers.units) S.positions.forEach(u => {
                const p = toPx(u.x, u.y);
                const f = fmsInfo(u.status);
                const m = h(`<div class="lm-unit ${u.src === S.me.src ? 'me' : ''}" style="left:${p.x * t.s + t.x}px;top:${p.y * t.s + t.y}px">
                    <div class="lm-dot" style="background:${f.color};--h:${-(u.h || 0)}deg"></div><div class="lm-label">${esc(u.callsign)}${u.veh ? ' <i class="fa-solid fa-car"></i>' : ''}</div></div>`);
                m.title = `${u.name} – ${f.label}`;
                m.onclick = () => centerOn(p.x, p.y, detailScale(4));
                markers.appendChild(m);
            });
        }

        function drawList() {
            body.querySelector('[data-n]').textContent = S.positions.length;
            list.innerHTML = S.positions.length ? '' : '<div class="empty">Keine Beamten im Dienst.</div>';
            S.positions.slice().sort((a, b) => String(a.callsign).localeCompare(b.callsign)).forEach(u => {
                const r = h(`<div class="row">${fmsChip(u.status)}<div class="row-main"><div class="row-title">${esc(u.callsign)}</div><div class="row-sub">${esc(u.name)} – ${esc(fmsInfo(u.status).short)}</div></div></div>`);
                r.onclick = () => { const p = toPx(u.x, u.y); follow = false; body.querySelector('[data-follow]').classList.remove('on'); centerOn(p.x, p.y, detailScale(4)); };
                list.appendChild(r);
            });
        }

        // Ziehen & Zoomen
        view.addEventListener('mousedown', e => {
            if (e.target.closest('.lm-tools, .lm-unit, .lm-call, .lm-calib, .lm-layers, .lm-radar')) return;
            const sx = e.clientX - t.x, sy = e.clientY - t.y, start = { x: e.clientX, y: e.clientY };
            view.classList.add('drag');
            const move = ev => { t.x = ev.clientX - sx; t.y = ev.clientY - sy; apply(); };
            const up = ev => {
                view.classList.remove('drag');
                document.removeEventListener('mousemove', move); document.removeEventListener('mouseup', up);
                if (calib && Math.abs(ev.clientX - start.x) < 4 && Math.abs(ev.clientY - start.y) < 4) calibClick(ev);
            };
            document.addEventListener('mousemove', move); document.addEventListener('mouseup', up);
            if (follow) { follow = false; body.querySelector('[data-follow]').classList.remove('on'); }
        });
        view.addEventListener('wheel', e => { e.preventDefault(); zoom(e.deltaY < 0 ? 1.18 : 1 / 1.18, e.clientX, e.clientY); }, { passive: false });
        view.addEventListener('mousemove', e => {
            if (e.target.closest('.lm-tools')) return;
            const p = screenToPx(e.clientX, e.clientY), w = toWorld(p.x, p.y);
            coordsBox.textContent = `X ${w.x.toFixed(0)}   Y ${w.y.toFixed(0)}`;
        });
        body.querySelectorAll('[data-z]').forEach(b => b.onclick = () => zoom(b.dataset.z === '1' ? 1.4 : 1 / 1.4));
        body.querySelector('[data-fit]').onclick = fit;
        body.querySelector('[data-follow]').onclick = e => {
            follow = !follow;
            e.currentTarget.classList.toggle('on', follow);
            if (follow) followMe();
        };
        function followMe() {
            const me = S.positions.find(u => u.src === S.me.src);
            if (me) { const p = toPx(me.x, me.y); centerOn(p.x, p.y, detailScale(3)); }
        }

        // Kalibrierung über zwei Referenzpunkte
        body.querySelector('[data-calib]').onclick = e => {
            if (calib) { calib.box.remove(); calib = null; e.currentTarget.classList.remove('on'); return; }
            e.currentTarget.classList.add('on');
            calib = { pts: [], box: h('<div class="lm-calib"></div>') };
            view.appendChild(calib.box);
            calibText();
        };
        function calibText() {
            const n = calib.pts.length;
            if (n < 2) calib.box.innerHTML = `<b>Kalibrieren, Punkt ${n + 1} von 2:</b> Stell dich ingame an eine markante Stelle${n ? ' möglichst weit vom ersten Punkt entfernt' : ''} und klicke auf der Karte genau dort hin, wo du stehst.`;
        }
        function calibClick(ev) {
            const me = S.positions.find(u => u.src === S.me.src);
            if (!me) return toast('Kalibrieren', 'Deine Position ist unbekannt – bist du eingestempelt?', 'warning');
            const p = screenToPx(ev.clientX, ev.clientY);
            calib.pts.push({ px: p.x, py: p.y, x: me.x, y: me.y });
            if (calib.pts.length < 2) return calibText();
            const [a, b] = calib.pts;
            if (Math.abs(b.px - a.px) < 50 || Math.abs(b.py - a.py) < 50) { calib.pts = []; toast('Kalibrieren', 'Punkte liegen zu nah beieinander – bitte weiter entfernte Stellen wählen.', 'warning'); return calibText(); }
            const sx = (b.x - a.x) / (b.px - a.px), sy = (b.y - a.y) / (b.py - a.py);
            const minX = a.x - a.px * sx, maxX = minX + W * sx;
            const maxY = a.y - a.py * sy, minY = maxY + H * sy;
            S.map.bounds = { minX, maxX, minY, maxY };
            const line = `bounds = { minX = ${minX.toFixed(1)}, maxX = ${maxX.toFixed(1)}, minY = ${minY.toFixed(1)}, maxY = ${maxY.toFixed(1)} },`;
            calib.box.innerHTML = `<b>Fertig.</b> Für diese Sitzung übernommen. Damit es dauerhaft gilt, in der config.lua bei Config.LiveMap eintragen:<code>${esc(line)}</code>`;
            calib.pts = [];
            apply();
        }

        win.on('positions', () => { drawList(); if (follow) followMe(); else drawMarkers(); });
        win.on('dispatch', drawMarkers);
        win.on('resize', apply);
        win.on('radar', debounce(loadRadars, 1500));
        const rt = setInterval(loadRadars, 30000);
        win.cleanup.push(() => clearInterval(rt));
        loadRadars();
        win.onArgs = a => { if (a.focus) { const p = toPx(a.focus.x, a.focus.y); centerOn(p.x, p.y, detailScale(4)); } };

        loadSource().then(() => requestAnimationFrame(() => { if (!single || single.complete) fit(); drawList(); if (args) win.onArgs(args); }));
    },
});
