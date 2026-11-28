/* Verkehrsüberwachung: Blitzer-Messungen, Anlagen, Laserpistolen-HUD, Blitzlicht */

/* ================================================================ BLITZERFOTO */
const Blitzerfoto = {
    rng(seed) { return Gutachten.rng(seed); },

    /** Stilisiertes Messfoto (SVG): Frontansicht mit Kennzeichen und Datenleiste */
    svg(c, org) {
        const r = this.rng(c.seed || c.id || 7);
        const W = 640, H = 380, laser = c.art === 'laser';
        const bodyW = 300 + r() * 70, x0 = (W - bodyW) / 2, y0 = 150 + r() * 14;
        const roofW = bodyW * (0.62 + r() * 0.1), rx = (W - roofW) / 2;
        const lampW = 46 + r() * 24, lampH = 12 + r() * 8;
        const tone = laser ? '#0f1612' : '#101010';
        let grain = '';
        for (let i = 0; i < 260; i++) grain += `<rect x="${(r() * W).toFixed(0)}" y="${(r() * H).toFixed(0)}" width="1.6" height="1.6" fill="#fff" opacity="${(r() * 0.18).toFixed(2)}"/>`;
        const plate = esc(c.kennzeichen || '???');
        const over = c.ueber > 0;
        const stamp = `${fmtDate(c.zeit)}:${pad(((c.seed || 0) % 60))}`;
        return `<svg class="bf-svg" viewBox="0 0 ${W} ${H}" xmlns="http://www.w3.org/2000/svg">
            <defs>
                <radialGradient id="bfL${c.id}" cx="50%" cy="58%" r="70%"><stop offset="0" stop-color="#5c5c58"/><stop offset=".55" stop-color="#262624"/><stop offset="1" stop-color="${tone}"/></radialGradient>
                <linearGradient id="bfG${c.id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3b3d40"/><stop offset="1" stop-color="#16171a"/></linearGradient>
                <radialGradient id="bfH${c.id}"><stop offset="0" stop-color="#fff"/><stop offset=".35" stop-color="#fffbe6" stop-opacity=".9"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
            </defs>
            <rect width="${W}" height="${H}" fill="url(#bfL${c.id})"/>
            <path d="M0 ${H} L${W * 0.36} 120 L${W * 0.64} 120 L${W} ${H}Z" fill="#000" opacity=".22"/>
            <path d="M${W / 2 - 3} 120 L${W / 2 + 3} 120 L${W / 2 + 12} ${H} L${W / 2 - 12} ${H}Z" fill="#d8d8d0" opacity=".16"/>
            <!-- Fahrzeugfront -->
            <path d="M${rx} ${y0 - 70} Q${W / 2} ${y0 - 86} ${rx + roofW} ${y0 - 70} L${x0 + bodyW - 18} ${y0} L${x0 + 18} ${y0}Z" fill="url(#bfG${c.id})" stroke="#000" stroke-opacity=".5"/>
            <path d="M${rx + 12} ${y0 - 62} Q${W / 2} ${y0 - 74} ${rx + roofW - 12} ${y0 - 62} L${x0 + bodyW - 34} ${y0 - 6} L${x0 + 34} ${y0 - 6}Z" fill="#0b0c0e" opacity=".9"/>
            <!-- Fahrer -->
            <ellipse cx="${W / 2 - roofW * 0.2}" cy="${y0 - 40}" rx="15" ry="18" fill="#8b8a85" opacity=".75"/>
            <path d="M${W / 2 - roofW * 0.2 - 34} ${y0 - 6} Q${W / 2 - roofW * 0.2} ${y0 - 34} ${W / 2 - roofW * 0.2 + 34} ${y0 - 6}Z" fill="#6f6e6a" opacity=".7"/>
            <rect x="${W / 2 - roofW * 0.2 - 16}" y="${y0 - 46}" width="32" height="12" fill="#000" opacity="${c.fahrer ? 0 : .85}"/>
            <path d="M${x0} ${y0} L${x0 + bodyW} ${y0} L${x0 + bodyW + 8} ${y0 + 84} Q${W / 2} ${y0 + 96} ${x0 - 8} ${y0 + 84}Z" fill="url(#bfG${c.id})" stroke="#000" stroke-opacity=".5"/>
            <rect x="${W / 2 - 64}" y="${y0 + 24}" width="128" height="22" rx="4" fill="#0c0d0f" opacity=".85"/>
            <rect x="${x0 + 18}" y="${y0 + 14}" width="${lampW}" height="${lampH}" rx="5" fill="#f2f2ea"/>
            <rect x="${x0 + bodyW - 18 - lampW}" y="${y0 + 14}" width="${lampW}" height="${lampH}" rx="5" fill="#f2f2ea"/>
            <circle cx="${x0 + 18 + lampW / 2}" cy="${y0 + 14 + lampH / 2}" r="${lampW * 0.9}" fill="url(#bfH${c.id})" opacity=".55"/>
            <circle cx="${x0 + bodyW - 18 - lampW / 2}" cy="${y0 + 14 + lampH / 2}" r="${lampW * 0.9}" fill="url(#bfH${c.id})" opacity=".55"/>
            <rect x="${W / 2 - 58}" y="${y0 + 56}" width="116" height="26" rx="3" fill="#f4f4ee" stroke="#111" stroke-width="2"/>
            <text x="${W / 2}" y="${y0 + 75}" text-anchor="middle" font-family="Barlow Condensed, sans-serif" font-weight="700" font-size="20" letter-spacing="1.5" fill="#111">${plate}</text>
            <rect x="${x0 - 12}" y="${y0 + 84}" width="${bodyW + 24}" height="14" rx="6" fill="#050505" opacity=".7"/>
            ${grain}
            <!-- Messrahmen -->
            <g stroke="#fff" stroke-width="2" fill="none" opacity=".75">
                <path d="M${W / 2 - 74} ${y0 + 48} h-10 v10"/><path d="M${W / 2 + 74} ${y0 + 48} h10 v10"/>
                <path d="M${W / 2 - 74} ${y0 + 90} h-10 v-10"/><path d="M${W / 2 + 74} ${y0 + 90} h10 v-10"/>
            </g>
            ${laser ? `<g stroke="#ff4040" stroke-width="1.6" fill="none" opacity=".9"><circle cx="${W / 2}" cy="${y0 + 69}" r="22"/><path d="M${W / 2 - 34} ${y0 + 69}h18M${W / 2 + 16} ${y0 + 69}h18M${W / 2} ${y0 + 35}v18M${W / 2} ${y0 + 85}v18"/></g>` : ''}
            <!-- Datenleisten -->
            <rect width="${W}" height="30" fill="#000" opacity=".72"/>
            <text x="12" y="20" font-family="Barlow Condensed, sans-serif" font-size="15" font-weight="600" fill="#f5f5f5" letter-spacing=".6">${esc((org && org.short) || 'PD')} · ${esc(c.anlage_name || '')}</text>
            <text x="${W - 12}" y="20" text-anchor="end" font-family="Barlow Condensed, sans-serif" font-size="15" font-weight="600" fill="#f5f5f5">${stamp}</text>
            <rect y="${H - 38}" width="${W}" height="38" fill="#000" opacity=".78"/>
            <text x="14" y="${H - 12}" font-family="Barlow Condensed, sans-serif" font-size="26" font-weight="700" fill="${over ? '#ff4d4d' : '#9cf0b4'}">${c.tempo} km/h</text>
            <text x="150" y="${H - 13}" font-family="Barlow Condensed, sans-serif" font-size="17" font-weight="600" fill="#e6e6e6">ZUL ${c.erlaubt}</text>
            <text x="232" y="${H - 13}" font-family="Barlow Condensed, sans-serif" font-size="17" font-weight="600" fill="${over ? '#ffb347' : '#e6e6e6'}">ΔV ${over ? '+' : ''}${c.ueber}</text>
            <text x="${W - 14}" y="${H - 13}" text-anchor="end" font-family="Barlow Condensed, sans-serif" font-size="15" font-weight="600" fill="#bdbdbd">${laser ? 'LIDAR' : 'RADAR'} · #${c.id}</text>
        </svg>`;
    },
};

const VK_STATUS = { offen: ['Offen', 'amber'], bussgeld: ['Bußgeld', 'red'], eingestellt: ['Eingestellt', ''] };

WM.register({
    id: 'verkehr', title: 'Verkehrsüberwachung', icon: 'fa-solid fa-gauge-high', color: '#d0532c', w: 1220, h: 800,
    badge() { return S.vkOpen || 0; },
    render(body, win, args) {
        body.innerHTML = `<div class="col vk">
            <div class="vk-stats" data-stats></div>
            <div class="tabs"><button class="tab on" data-tab="mess"><i class="fa-solid fa-camera"></i> Messungen</button><button class="tab" data-tab="anl"><i class="fa-solid fa-tower-observation"></i> Anlagen</button></div>
            <div class="split" data-pane="mess">
                <div class="side">
                    <div class="side-head"><input class="inp" data-q placeholder="Kennzeichen, Name, Anlage"></div>
                    <div class="vk-filter" data-filter>
                        <button data-f="offen" class="on">Offen</button><button data-f="alle">Alle</button><button data-f="bussgeld">Bußgeld</button><button data-f="eingestellt">Eingestellt</button>
                    </div>
                    <div class="list" data-list></div>
                </div>
                <div class="main" data-main><div class="empty" style="margin-top:90px"><i class="fa-solid fa-gauge-high"></i>Wähle links eine Messung.</div></div>
            </div>
            <div class="main hidden" data-pane="anl"></div>
        </div>`;
        const list = body.querySelector('[data-list]'), main = body.querySelector('[data-main]'), anl = body.querySelector('[data-pane="anl"]');
        const q = body.querySelector('[data-q]');
        let filter = 'offen', data = null, current = null, tab = 'mess';

        body.querySelectorAll('[data-tab]').forEach(b => b.onclick = () => setTab(b.dataset.tab));
        function setTab(t) {
            tab = t;
            body.querySelectorAll('[data-tab]').forEach(b => b.classList.toggle('on', b.dataset.tab === t));
            body.querySelectorAll('[data-pane]').forEach(p => p.classList.toggle('hidden', p.dataset.pane !== t));
            if (t === 'anl') drawRadars();
        }
        body.querySelectorAll('[data-f]').forEach(b => b.onclick = () => {
            filter = b.dataset.f;
            body.querySelectorAll('[data-f]').forEach(x => x.classList.toggle('on', x === b));
            load();
        });
        q.addEventListener('input', debounce(load, 300));

        async function load() {
            const d = await api('radarOverview', { status: filter, query: q.value.trim() });
            if (!d) return;
            data = d;
            S.vkOpen = Number(d.stats.open) || 0;
            drawStats();
            drawList();
            if (tab === 'anl') drawRadars();
            if (current) { const c = d.captures.find(x => x.id === current); if (c) show(c); }
        }

        function drawStats() {
            const st = data.stats, hours = new Array(24).fill(0);
            (data.hours || []).forEach(x => { const i = Math.max(0, Math.min(23, Number(x.h))); hours[i] = Number(x.n); });
            const max = Math.max(1, ...hours);
            body.querySelector('[data-stats]').innerHTML = `
                <div class="vk-tile"><span>Messungen 24 h</span><b>${st.n || 0}</b></div>
                <div class="vk-tile ${st.open > 0 ? 'warn' : ''}"><span>Zu prüfen</span><b>${st.open || 0}</b></div>
                <div class="vk-tile"><span>Ø Überschreitung</span><b>${Math.round(st.avg_over || 0)}<small> km/h</small></b></div>
                <div class="vk-tile"><span>Höchstwert</span><b>${st.max_speed || 0}<small> km/h</small></b></div>
                <div class="vk-tile"><span>Bußgelder 24 h</span><b>${money(st.fines)}</b></div>
                <div class="vk-spark" title="Messungen je Stunde (24 h)">${hours.map((n, i) => `<i style="height:${Math.max(4, n / max * 100)}%" class="${n ? '' : 'z'}" title="${n} Messung(en)"></i>`).join('')}<span>24 h</span></div>
                <div class="vk-mode"><i class="fa-solid ${data.autoFine ? 'fa-bolt' : 'fa-user-check'}"></i>${data.autoFine ? 'Bußgeld automatisch' : 'Prüfung durch Beamte'}<small>Toleranz −${data.tolerance} km/h</small></div>`;
        }

        function drawList() {
            list.innerHTML = data.captures.length ? '' : `<div class="empty"><i class="fa-regular fa-circle-check"></i>${filter === 'offen' ? 'Keine offenen Messungen.' : 'Keine Messungen gefunden.'}</div>`;
            data.captures.forEach(c => {
                const st = VK_STATUS[c.status] || [c.status, ''];
                const row = h(`<div class="row vk-row ${current === c.id ? 'sel' : ''}">
                    <div class="vk-speed ${c.ueber >= 21 ? 'hi' : ''}"><b>${c.tempo}</b><span>${c.erlaubt}</span></div>
                    <div class="row-main"><div class="row-title"><span class="plate-mini">${esc(c.kennzeichen || '?')}</span> ${esc(c.modell || '')}</div>
                    <div class="row-sub">${c.art === 'laser' ? '<i class="fa-solid fa-crosshairs"></i> ' : ''}${esc(c.anlage_name || '')} · ${ago(c.zeit)}</div></div>
                    <span class="tag ${st[1]}">${st[0]}</span></div>`);
                row.onclick = () => show(c);
                list.appendChild(row);
            });
        }

        function show(c) {
            current = c.id;
            list.querySelectorAll('.vk-row').forEach((r, i) => r.classList.toggle('sel', data.captures[i] && data.captures[i].id === c.id));
            const st = VK_STATUS[c.status] || [c.status, ''];
            const tier = (data.tiers || []).filter(t => c.ueber >= t.over).pop();
            const canAct = data.canFine && c.status === 'offen';
            main.innerHTML = `
                <div class="vk-head">
                    <div><h2 class="h" style="margin:0">Messung #${c.id}</h2><div class="lead">${esc(c.ort || 'Ort unbekannt')} · ${fmtDate(c.zeit)}</div></div>
                    <span class="tag ${st[1]}" style="height:28px;font-size:13px">${st[0]}</span>
                </div>
                <figure class="bf">${Blitzerfoto.svg(c, S.org)}<figcaption>${c.art === 'laser' ? 'Zielaufnahme Laserpistole' : 'Frontfoto der Messanlage'}${c.fahrer ? ' · Fahrer erkennbar' : ' · Fahrer nicht erkennbar'}</figcaption></figure>
                <div class="vk-grid">
                    <div class="kv">
                        <div>Gemessen</div><div><b class="${c.ueber > 0 ? 'vk-red' : ''}">${c.tempo} km/h</b> <span class="row-sub">(nach Toleranzabzug)</span></div>
                        <div>Erlaubt</div><div>${c.erlaubt} km/h</div>
                        <div>Überschreitung</div><div><b>${c.ueber > 0 ? '+' + c.ueber + ' km/h' : 'keine'}</b></div>
                        <div>Messart</div><div>${c.art === 'laser' ? 'Laserpistole (Lidar)' : 'Radar'} – ${esc(c.anlage_name || '')}</div>
                    </div>
                    <div class="kv">
                        <div>Kennzeichen</div><div><a href="#" data-veh class="vk-link">${esc(c.kennzeichen || '–')}</a></div>
                        <div>Fahrzeug</div><div>${esc(c.modell || '–')}${c.farbe ? ', ' + esc(c.farbe) : ''}</div>
                        <div>Fahrer</div><div>${c.fahrer ? `<a href="#" data-p="${esc(c.fahrer)}" class="vk-link">${esc(c.fahrer_name || 'Person')}</a>` : 'nicht identifiziert'}</div>
                        <div>Halter</div><div>${c.halter ? `<a href="#" data-p="${esc(c.halter)}" class="vk-link">${esc(c.halter_name || 'Person')}</a>` : 'kein Eintrag'}</div>
                    </div>
                </div>
                ${c.status !== 'offen' ? `<div class="alertbar ${c.status === 'bussgeld' ? '' : 'amber'}" style="margin-top:14px"><i class="fa-solid ${c.status === 'bussgeld' ? 'fa-file-invoice-dollar' : 'fa-ban'}"></i>
                    ${c.status === 'bussgeld' ? `${esc(c.tatbestand || 'Bußgeld')} – ${money(c.betrag)}` : esc(c.tatbestand || 'Eingestellt')}${c.bearbeitet_von ? ` · ${esc(c.bearbeitet_von)}` : ''}</div>` : ''}
                ${canAct ? `<div class="vk-act">
                    <div class="vk-tier">${tier ? `<span>Tatbestand</span><b>${esc(tier.label)}</b><em>${money(tier.amount)}</em>` : '<span>Keine Überschreitung – Messung einstellen.</span>'}</div>
                    <div class="btns">
                        ${tier ? `<button class="btn primary" data-fine="fahrer" ${c.fahrer ? '' : 'disabled'}><i class="fa-solid fa-user"></i>An Fahrer</button>
                        <button class="btn" data-fine="halter" ${c.halter ? '' : 'disabled'}><i class="fa-solid fa-id-card"></i>An Halter</button>` : ''}
                        <button class="btn danger" data-dismiss><i class="fa-solid fa-ban"></i>Einstellen</button>
                    </div></div>` : ''}`;
            main.querySelectorAll('[data-p]').forEach(a => a.onclick = e => { e.preventDefault(); WM.open('personen', { identifier: a.dataset.p }); });
            const va = main.querySelector('[data-veh]');
            if (va) va.onclick = e => { e.preventDefault(); WM.open('fahrzeuge', { plate: c.kennzeichen }); };
            main.querySelectorAll('[data-fine]').forEach(b => b.onclick = async () => {
                const r = await api('radarFine', { id: c.id, to: b.dataset.fine });
                if (r) { toast('Verkehrsüberwachung', `Bußgeld über ${money(r.amount)} an ${r.name || 'Person'} ${r.paid ? '– bezahlt' : '– offen'}.`, 'success'); load(); }
            });
            const ds = main.querySelector('[data-dismiss]');
            if (ds) ds.onclick = async () => {
                const d = await dialog(body, { title: `Messung #${c.id} einstellen`, confirm: 'Einstellen', danger: true,
                    fields: [{ key: 'reason', label: 'Grund', type: 'select', options: ['Einsatzfahrt', 'Messfehler', 'Fahrer nicht ermittelbar', 'Verwarnung mündlich', 'Sonstiges'] }] });
                if (d && await api('radarDismiss', { id: c.id, reason: d.reason })) { toast('Verkehrsüberwachung', 'Messung eingestellt.', 'success'); load(); }
            };
        }

        function drawRadars(focus) {
            if (!data) return;
            const rs = data.radars;
            anl.innerHTML = `
                <div class="vk-head"><div><h2 class="h" style="margin:0">Messanlagen</h2><div class="lead">Feste Anlagen stehen in der config.lua, mobile Blitzer stellen Beamte mit dem Item auf.</div></div>
                    <button class="btn" data-map><i class="fa-solid fa-map-location-dot"></i>Auf der Live-Map</button></div>
                ${rs.length ? `<div class="vk-cards">${rs.map(r => `
                    <div class="vk-card ${r.active ? '' : 'off'} ${focus === r.id ? 'focus' : ''}" data-r="${esc(r.id)}">
                        <div class="vk-sign"><b>${r.limit}</b></div>
                        <div class="vk-card-main">
                            <div class="row-title">${esc(r.name)}</div>
                            <div class="row-sub">${r.typ === 'mobil' ? `<i class="fa-solid fa-person-walking-luggage"></i> Mobil · ${esc(r.by || '–')} · seit ${fmtTime(r.created)}` : '<i class="fa-solid fa-tower-observation"></i> Feste Anlage'}</div>
                            <div class="vk-card-stats"><span><b>${r.today}</b> Messungen / 24 h</span><span class="tag ${r.active ? 'green' : ''}">${r.active ? 'misst' : 'aus'}</span></div>
                        </div>
                        <div class="vk-card-btns">
                            <button class="btn small" data-go="${esc(r.id)}" title="Auf Karte zeigen"><i class="fa-solid fa-location-crosshairs"></i></button>
                            ${data.canManage ? `<button class="btn small" data-tg="${esc(r.id)}" title="${r.active ? 'Ausschalten' : 'Einschalten'}"><i class="fa-solid fa-power-off"></i></button>` : ''}
                            ${data.canManage && r.typ === 'mobil' ? `<button class="btn small danger" data-rm="${esc(r.id)}" title="Einziehen (aus der Ferne entfernen)"><i class="fa-solid fa-trash"></i></button>` : ''}
                        </div>
                    </div>`).join('')}</div>`
                : '<div class="empty" style="margin-top:60px"><i class="fa-solid fa-camera"></i>Keine Blitzer aktiv. Mobile Blitzer mit dem Item „Mobiler Blitzer“ aufstellen, feste Anlagen in Config.Radar.fixed eintragen.</div>'}`;
            anl.querySelector('[data-map]').onclick = () => WM.open('livemap', {});
            anl.querySelectorAll('[data-go]').forEach(b => b.onclick = () => { const r = rs.find(x => x.id === b.dataset.go); if (r) WM.open('livemap', { focus: { x: r.x, y: r.y } }); });
            anl.querySelectorAll('[data-tg]').forEach(b => b.onclick = async () => { if (await api('radarToggle', { id: b.dataset.tg })) load(); });
            anl.querySelectorAll('[data-rm]').forEach(b => b.onclick = async () => {
                const ok = await dialog(body, { title: 'Mobilen Blitzer einziehen?', text: 'Die Anlage verschwindet sofort. Das Item bekommt niemand zurück.', confirm: 'Einziehen', danger: true });
                if (ok && await api('radarRemote', { id: b.dataset.rm })) { toast('Verkehrsüberwachung', 'Blitzer eingezogen.', 'success'); load(); }
            });
            if (focus) { const el = anl.querySelector('.vk-card.focus'); if (el) el.scrollIntoView({ block: 'center' }); }
        }

        win.on('radar', debounce(load, 800));
        win.onArgs = a => { if (a && a.radar) { setTab('anl'); drawRadars(a.radar); } };
        load().then(() => { if (args) win.onArgs(args); });
    },
});

/* ================================================================ LASERPISTOLE + BLITZLICHT */
const Lidar = {
    el: () => document.getElementById('lidar'),
    update(d) {
        const el = this.el();
        if (d.saved !== undefined) { el.classList.toggle('saved', !!d.saved); setTimeout(() => el.classList.remove('saved'), 900); return; }
        el.classList.toggle('hidden', !d.show);
        if (!d.show) return;
        el.classList.toggle('aim', !!d.aim);
        const has = d.speed !== undefined && d.speed !== null;
        const measured = has ? d.speed - (d.tolerance || 0) : null;
        const over = has && measured > d.limit;
        el.classList.toggle('over', over);
        el.classList.toggle('live', !!d.live);
        document.getElementById('ldSpeed').textContent = has ? String(d.speed).padStart(3, '0') : '---';
        document.getElementById('ldDist').textContent = has && d.dist ? d.dist.toFixed(1) + ' m' : '–';
        document.getElementById('ldLimit').textContent = d.limit;
        document.getElementById('ldPlate').textContent = has ? d.plate || '–' : '–';
        document.getElementById('ldModel').textContent = has ? (d.model || '') + (over ? `  ·  +${measured - d.limit} km/h` : '') : (d.aim ? 'Ziel suchen …' : 'Rechte Maustaste: zielen');
        document.getElementById('ldMode').textContent = !d.aim ? 'BEREIT' : (d.live ? 'MESSUNG' : (has ? 'HOLD' : 'SUCHE'));
    },
    flash() {
        const f = document.getElementById('radarFlash');
        f.classList.remove('go');
        void f.offsetWidth;
        f.classList.add('go');
    },
};
