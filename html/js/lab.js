/* Forensik: Gutachten-Darstellung (MDT + Labor) und Laborterminal der Kriminaltechnik */

const Gutachten = {
    DYES: [['#2f6fde', 'FAM'], ['#2a9d55', 'VIC'], ['#c9a227', 'NED'], ['#d2453f', 'PET']],
    RANGE: { D3S1358: [12, 19], vWA: [13, 21], FGA: [18, 27], D8S1179: [8, 17], D21S11: [27, 34], D18S51: [11, 22], D5S818: [8, 14], D13S317: [8, 15], D7S820: [7, 14], TH01: [5, 10], TPOX: [6, 12], CSF1PO: [8, 14] },

    rng(seed) {
        let s = (Number(seed) || 1) % 2147483647;
        if (s <= 0) s += 2147483646;
        return () => (s = s * 16807 % 2147483647) / 2147483647;
    },

    // Elektropherogramm: 4 Farbkanäle mit je 3 STR-Systemen, Peaks an den Allelen
    epg(profile) {
        const W = 640, laneH = 66, padL = 40, lanes = 4, per = 3, H = lanes * laneH + 10;
        const locW = (W - padL - 10) / per;
        let svg = `<svg class="gut-epg" viewBox="0 0 ${W} ${H}" xmlns="http://www.w3.org/2000/svg">`;
        for (let l = 0; l < lanes; l++) {
            const y0 = l * laneH + laneH - 16, [col, dye] = this.DYES[l];
            svg += `<line x1="${padL}" y1="${y0}" x2="${W - 10}" y2="${y0}" stroke="#c9ced6" stroke-width="1"/>`;
            svg += `<text x="4" y="${y0 - 22}" font-size="10" fill="${col}" font-weight="700">${dye}</text>`;
            for (let k = 0; k < per; k++) {
                const p = profile[l * per + k];
                if (!p) continue;
                const [name, a, b] = p, x0 = padL + k * locW;
                svg += `<rect x="${x0 + 4}" y="${y0 - 46}" width="${locW - 8}" height="46" fill="${col}" opacity=".05" rx="3"/>`;
                svg += `<text x="${x0 + locW / 2}" y="${y0 + 12}" font-size="9.5" text-anchor="middle" fill="#55606f" font-weight="600">${esc(name)}</text>`;
                if (!a) { svg += `<text x="${x0 + locW / 2}" y="${y0 - 10}" font-size="10" text-anchor="middle" fill="#9aa3ae">kein Signal</text>`; continue; }
                const [lo, hi] = this.RANGE[name] || [Math.min(a, b) - 2, Math.max(a, b) + 2];
                const peak = (al, hgt) => {
                    const x = x0 + 16 + ((al - lo) / Math.max(1, hi - lo)) * (locW - 32);
                    const top = y0 - hgt;
                    return `<path d="M${x - 7} ${y0} Q${x - 2} ${y0} ${x} ${top} Q${x + 2} ${y0} ${x + 7} ${y0}" fill="${col}" fill-opacity=".25" stroke="${col}" stroke-width="1.6"/>
                        <text x="${x}" y="${top - 3}" font-size="9" text-anchor="middle" fill="#1d2633" font-weight="700">${al}</text>`;
                };
                const r = this.rng(a * 97 + b * 31 + k);
                if (a === b) svg += peak(a, 34);
                else svg += peak(a, 22 + r() * 12) + peak(b, 22 + r() * 12);
            }
        }
        svg += `<text x="${W - 10}" y="${H - 1}" font-size="9" text-anchor="end" fill="#8a94a1">Fragmentlänge →</text></svg>`;
        return svg;
    },

    // Vergleichsmikroskop: Riefen auf dem Hülsenboden, links Tatortspur, rechts Vergleich
    striae(seed, match) {
        const W = 640, H = 190, mid = W / 2;
        const lines = (sd, x0, x1) => {
            const r = this.rng(sd);
            let out = '', x = x0 + 4;
            while (x < x1 - 4) {
                const w = 0.6 + r() * 2.6, op = 0.25 + r() * 0.65;
                out += `<rect x="${x.toFixed(1)}" y="0" width="${w.toFixed(1)}" height="${H}" fill="#eef2f7" opacity="${op.toFixed(2)}"/>`;
                x += w + 1.5 + r() * 7;
            }
            return out;
        };
        let svg = `<svg class="gut-striae" viewBox="0 0 ${W} ${H}" xmlns="http://www.w3.org/2000/svg">
            <defs><linearGradient id="met" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a5260"/><stop offset=".5" stop-color="#2b313b"/><stop offset="1" stop-color="#454c58"/></linearGradient>
            <clipPath id="cl"><rect x="0" y="0" width="${mid - 1}" height="${H}"/></clipPath><clipPath id="cr"><rect x="${mid + 1}" y="0" width="${mid}" height="${H}"/></clipPath></defs>
            <rect width="${W}" height="${H}" fill="url(#met)" rx="10"/>
            <g clip-path="url(#cl)">${lines(seed, 0, mid)}</g>
            <g clip-path="url(#cr)" transform="translate(0 ${match ? 0 : 6})">${match ? lines(seed, 0, mid).replace(/x="([\d.]+)"/g, (_, v) => `x="${(Number(v) + mid).toFixed(1)}"`) : lines(Number(seed) * 7 + 13, mid, W)}</g>
            <line x1="${mid}" y1="0" x2="${mid}" y2="${H}" stroke="#ffd34d" stroke-width="2"/>
            <rect x="10" y="${H - 26}" width="118" height="18" rx="4" fill="rgba(0,0,0,.55)"/><text x="18" y="${H - 13}" font-size="11" fill="#fff" font-weight="600">Tatortspur</text>
            <rect x="${W - 168}" y="${H - 26}" width="158" height="18" rx="4" fill="rgba(0,0,0,.55)"/><text x="${W - 160}" y="${H - 13}" font-size="11" fill="#fff" font-weight="600">${match ? 'Vergleich Waffenregister' : 'Ohne Übereinstimmung'}</text>
        </svg>`;
        return svg;
    },

    /* ------------------------------------------------------------ Daktyloskopie */
    // Papillarleisten als Linienbild: Bogen, Schleife (ulnar/radial) oder Wirbel – gleiche Person = gleiches Muster
    fpRidges(seed, pattern, W, H) {
        // Papillarleisten = Höhenlinien eines Skalarfelds (Marching Squares). Grundmuster bestimmt das Feld.
        const r = this.rng(seed);
        const cx = W / 2 + (r() - .5) * 18, cy = H * .47 + (r() - .5) * 20, sp = 5.6, ph = r() * 6.3, tilt = (r() - .5) * .25;
        const ang = pattern === 2 ? -0.35 : Math.PI + 0.35;            // Öffnung der Schleife: ulnar links, radial rechts
        const ux = Math.cos(ang), uy = Math.sin(ang);
        const segDist = (x, y, ax, ay, bx, by) => { const vx = bx - ax, vy = by - ay, t = Math.max(0, Math.min(1, ((x - ax) * vx + (y - ay) * vy) / (vx * vx + vy * vy))); return Math.hypot(x - ax - t * vx, y - ay - t * vy); };
        const field = (x, y) => {
            const dx = x - cx, dy = y - cy;
            const n = Math.sin(x * .06 + ph) * 1.1 + Math.cos(y * .05 + ph * 1.3) * 1.1 + Math.sin((x + y) * .11 + ph * 2) * .45;
            if (pattern === 4) return dy + tilt * dx + 34 * Math.exp(-(dx * dx) / (2 * (W * .24) ** 2)) * Math.exp(-(dy * dy) / (2 * (H * .45) ** 2)) + n;
            if (pattern === 3) return Math.hypot(dx, dy / 1.18) + n;
            if (pattern === 5) return segDist(x, y, cx - 10, cy - 8, cx + 10, cy + 8) + n;
            // Schleife: Abstand zu einem Strahl vom Kern in Öffnungsrichtung
            const t = dx * ux + dy * uy;
            return (t <= 0 ? Math.hypot(dx, dy) : Math.abs(-dx * uy + dy * ux)) + n;
        };
        const NX = 72, NY = 94, gx = W / (NX - 1), gy = H / (NY - 1), F = [];
        for (let j = 0; j < NY; j++) { const row = []; for (let i = 0; i < NX; i++) row.push(field(i * gx, j * gy) / sp); F.push(row); }
        const hsh = (a, b, c) => { let h = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791) ^ seed; h = (h ^ (h >>> 13)) * 1274126177; return (h ^ (h >>> 16)) >>> 0; };
        let d = '';
        for (let j = 0; j < NY - 1; j++) for (let i = 0; i < NX - 1; i++) {
            const v = [F[j][i], F[j][i + 1], F[j + 1][i + 1], F[j + 1][i]];
            const lo = Math.floor(Math.min(...v)), hi = Math.floor(Math.max(...v));
            for (let L = lo + 1; L <= hi; L++) {
                if (hsh(i >> 2, j >> 2, L) % 23 === 0) continue;   // Leistenenden / Unterbrechungen
                const P = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]], pts = [];
                for (let e = 0; e < 4; e++) {
                    const a = v[e], b = v[(e + 1) % 4];
                    if ((a < L) !== (b < L)) { const t = (L - a) / (b - a), A = P[e], B = P[(e + 1) % 4]; pts.push(((A[0] + (B[0] - A[0]) * t) * gx).toFixed(1) + ' ' + ((A[1] + (B[1] - A[1]) * t) * gy).toFixed(1)); }
                }
                if (pts.length >= 2) d += `M${pts[0]}L${pts[1]}`;
                if (pts.length === 4) d += `M${pts[2]}L${pts[3]}`;
            }
        }
        return `<path d="${d}"/>`;
    },

    fingerprint(fp) {
        const W = 640, H = 360, PW = 230, PH = 300, r = this.rng((fp.seed || 3) + 17), u = 'fp' + Math.floor(Math.random() * 1e9);
        const pattern = fp.pattern || ((fp.seed || 1) % 5) + 1;
        const ridges = fp.glove ? '' : this.fpRidges(fp.seed, pattern, PW, PH);
        const q = Math.max(0, fp.quality || 0);
        const shown = Math.min(16, fp.minutiae || 0);
        const pts = [];
        for (let i = 0; i < shown; i++) { const a = r() * Math.PI * 2, d = Math.sqrt(r()) * .78; pts.push([PW / 2 + Math.cos(a) * d * PW / 2, PH / 2 + Math.sin(a) * d * PH / 2]); }
        const blobs = [];
        for (let i = 0; i < Math.round((100 - q) / 12) + 1; i++) blobs.push(`<ellipse cx="${(r() * PW).toFixed(0)}" cy="${(r() * PH).toFixed(0)}" rx="${(18 + r() * 40).toFixed(0)}" ry="${(14 + r() * 34).toFixed(0)}" fill="#000"/>`);
        const marks = (col) => pts.map((p, i) => `<circle cx="${p[0].toFixed(1)}" cy="${p[1].toFixed(1)}" r="5.5" fill="none" stroke="${col}" stroke-width="1.8"/><text x="${(p[0] + 7).toFixed(1)}" y="${(p[1] - 6).toFixed(1)}" font-size="8.5" fill="${col}" font-weight="700">${i + 1}</text>`).join('');
        const panel = (x, inner, label, sub) => `<g transform="translate(${x} 34)">
            <rect x="-10" y="-10" width="${PW + 20}" height="${PH + 20}" rx="10" fill="#f4f1ea"/>
            <g clip-path="url(#${u}c)">${inner}</g>
            <text x="${PW / 2}" y="${PH + 26}" text-anchor="middle" font-size="12" font-weight="700" fill="#2b3442">${label}</text>
            <text x="${PW / 2}" y="${PH + 40}" text-anchor="middle" font-size="10" fill="#6b7685">${sub}</text></g>`;
        const scene = fp.glove
            ? `<rect width="${PW}" height="${PH}" fill="url(#${u}t)"/><ellipse cx="${PW / 2}" cy="${PH / 2}" rx="${PW * .42}" ry="${PH * .4}" fill="none" stroke="#2b2b2b" stroke-opacity=".2" stroke-width="20"/>`
            : `<g mask="url(#${u}m)" opacity="${(.35 + q / 160).toFixed(2)}"><g fill="none" stroke="#1d1f24" stroke-width="2.3" stroke-linecap="round">${ridges}</g></g>${fp.usable ? marks('#d12f2f') : ''}`;
        const ref = fp.match
            ? `<g fill="none" stroke="#1d1f24" stroke-width="2.4" stroke-linecap="round">${ridges}</g>${marks('#1d6fe0')}`
            : `<rect width="${PW}" height="${PH}" fill="#e8e4da"/><text x="${PW / 2}" y="${PH / 2 - 6}" text-anchor="middle" font-size="13" font-weight="700" fill="#8a8578">${fp.glove ? 'Keine Papillarleisten' : 'Kein Vergleichsabdruck'}</text>
               <text x="${PW / 2}" y="${PH / 2 + 12}" text-anchor="middle" font-size="10.5" fill="#9d978a">${fp.glove ? 'Handschuhstruktur' : (fp.usable ? 'Person nicht im AFIS' : 'Spur nicht recherchierbar')}</text>`;
        return `<svg class="gut-fp" viewBox="0 0 ${W} ${H + 30}" xmlns="http://www.w3.org/2000/svg">
            <defs>
                <clipPath id="${u}c"><path d="M${PW * .08} ${PH * .62} C${PW * .02} ${PH * .2} ${PW * .26} 0 ${PW / 2} 0 C${PW * .74} 0 ${PW * .98} ${PH * .2} ${PW * .92} ${PH * .62} C${PW * .88} ${PH * .9} ${PW * .7} ${PH} ${PW / 2} ${PH} C${PW * .3} ${PH} ${PW * .12} ${PH * .9} ${PW * .08} ${PH * .62}Z"/></clipPath>
                <mask id="${u}m"><rect width="${PW}" height="${PH}" fill="#fff"/>${blobs.join('')}</mask>
                <pattern id="${u}t" width="8" height="8" patternUnits="userSpaceOnUse"><rect width="8" height="8" fill="#d9d4c8"/><path d="M0 0L8 8M8 0L0 8" stroke="#7d786c" stroke-width="1.6" opacity=".55"/></pattern>
            </defs>
            ${panel(60, scene, 'Tatortspur', fp.glove ? 'Handschuhabdruck' : `Qualität ${q} % · ${fp.minutiae || 0} Minutien`)}
            ${panel(W - 60 - PW, ref, fp.match ? 'AFIS-Vergleich' : 'AFIS-Recherche', fp.match ? `Übereinstimmung in ${shown} markierten Merkmalen` : 'ohne Treffer')}
            ${fp.match ? pts.slice(0, 8).map(p => `<line x1="${(60 + p[0]).toFixed(1)}" y1="${(34 + p[1]).toFixed(1)}" x2="${(W - 60 - PW + p[0]).toFixed(1)}" y2="${(34 + p[1]).toFixed(1)}" stroke="#d12f2f" stroke-width=".8" stroke-dasharray="3 3" opacity=".55"/>`).join('') : ''}
        </svg>`;
    },

    /* ------------------------------------------------------------ Lack-Querschliff */
    paint(p) {
        const W = 640, H = 236, r = this.rng(p.seed || 5), rgb = p.rgb || [90, 90, 90];
        const layers = [
            ['Klarlack', `rgba(235,242,248,.55)`, 36 + r() * 8, '38–45 µm'],
            ['Basislack', `rgb(${rgb[0]},${rgb[1]},${rgb[2]})`, 22 + r() * 6, '14–18 µm'],
            ['Füller', '#a7a59c', 28 + r() * 6, '30–35 µm'],
            ['KTL-Grundierung', '#4c525b', 16 + r() * 4, '18–22 µm'],
            ['Stahlblech (verzinkt)', 'url(#ptMetal)', 40, 'Träger'],
        ];
        let y = 26, svg = '', ly = 0;
        const edge = (yy, k) => { let d = `M28 ${yy.toFixed(1)}`; for (let x = 28; x <= 470; x += 14) d += ` L${x} ${(yy + Math.sin(x * .05 + k) * 1.6 + (r() - .5) * 1.4).toFixed(1)}`; return d; };
        layers.forEach((l, i) => {
            const h2 = l[2];
            svg += `<path d="${edge(y, i)} L470 ${(y + h2).toFixed(1)} L28 ${(y + h2).toFixed(1)}Z" fill="${l[1]}"/>`;
            const mid = y + h2 / 2, lab = Math.max(mid, ly + 32);
            ly = lab;
            svg += `<path d="M472 ${mid.toFixed(1)} L484 ${mid.toFixed(1)} L492 ${lab.toFixed(1)}" fill="none" stroke="#8b95a3"/>
                <text x="498" y="${(lab - 1).toFixed(1)}" font-size="11.5" font-weight="700" fill="#2b3442">${l[0]}</text>
                <text x="498" y="${(lab + 12).toFixed(1)}" font-size="10" fill="#6b7685">${l[3]}</text>`;
            y += h2;
        });
        return `<svg class="gut-paint" viewBox="0 0 ${W} ${H}" xmlns="http://www.w3.org/2000/svg">
            <defs><linearGradient id="ptMetal" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9aa2ad"/><stop offset=".5" stop-color="#c8ced6"/><stop offset="1" stop-color="#7f8792"/></linearGradient></defs>
            <rect x="18" y="16" width="462" height="${y - 6}" rx="8" fill="#20252c"/>
            ${svg}
            <rect x="34" y="${y - 22}" width="60" height="4" fill="#fff"/><text x="34" y="${y - 27}" font-size="9.5" fill="#fff" font-weight="600">50 µm</text>
            <rect x="${W - 64}" y="22" width="40" height="40" rx="6" fill="rgb(${rgb[0]},${rgb[1]},${rgb[2]})" stroke="#c9ced6"/><text x="${W - 44}" y="76" text-anchor="middle" font-size="9.5" fill="#6b7685">Farbprobe</text>
        </svg>`;
    },

    /* ------------------------------------------------------------ REM/EDX-Spektrum */
    gsrSpectrum(g) {
        const W = 640, H = 230, padL = 36, padB = 30, r = this.rng(g.seed || 9);
        const X = keV => padL + keV / 12 * (W - padL - 12);
        const pos = g.positive, k = pos ? Math.min(1, .35 + (g.particles || 0) / 220) : .06;
        const peaks = [[.28, 'C', .55], [.52, 'O', .42], [1.74, 'Si', .25], [2.34, 'Pb', 1 * k], [3.6, 'Sb', .55 * k], [4.47, 'Ba', .75 * k], [6.4, 'Fe', .14], [8.04, 'Cu', .1 * (pos ? 2.2 : 1)], [10.55, 'Pb', .35 * k]];
        let d = `M${padL} ${H - padB}`;
        for (let e = 0; e <= 12; e += .04) {
            let y = .04 * Math.exp(-e / 3) + (r() * .012);
            peaks.forEach(p => { y += p[2] * Math.exp(-((e - p[0]) ** 2) / (2 * .07 ** 2)); });
            d += ` L${X(e).toFixed(1)} ${(H - padB - y * (H - padB - 22)).toFixed(1)}`;
        }
        const lbl = peaks.filter(p => p[2] > .08).map(p => `<text x="${X(p[0]).toFixed(1)}" y="${(H - padB - p[2] * (H - padB - 22) - 6).toFixed(1)}" text-anchor="middle" font-size="10.5" font-weight="700" fill="${['Pb', 'Ba', 'Sb'].includes(p[1]) ? '#c2362f' : '#55606f'}">${p[1]}</text>`).join('');
        let ticks = '';
        for (let e = 0; e <= 12; e += 2) ticks += `<line x1="${X(e)}" y1="${H - padB}" x2="${X(e)}" y2="${H - padB + 4}" stroke="#8b95a3"/><text x="${X(e)}" y="${H - padB + 16}" text-anchor="middle" font-size="9.5" fill="#6b7685">${e}</text>`;
        return `<svg class="gut-edx" viewBox="0 0 ${W} ${H}" xmlns="http://www.w3.org/2000/svg">
            <path d="${d} L${X(12)} ${H - padB}Z" fill="${pos ? 'rgba(194,54,47,.16)' : 'rgba(85,96,111,.12)'}" stroke="${pos ? '#c2362f' : '#55606f'}" stroke-width="1.4"/>
            <line x1="${padL}" y1="${H - padB}" x2="${W - 12}" y2="${H - padB}" stroke="#8b95a3"/>${ticks}${lbl}
            <text x="${W - 12}" y="${H - 2}" text-anchor="end" font-size="9.5" fill="#8a94a1">Energie (keV) →</text>
            <text x="${W - 14}" y="18" text-anchor="end" font-size="12" font-weight="700" fill="${pos ? '#c2362f' : '#2a9d55'}">${g.particles} Pb-Ba-Sb-Partikel · ${pos ? 'positiv' : 'negativ'}</text>
        </svg>`;
    },

    summary(res, typ) {
        if (typ === 'fingerprint') return res.glove
            ? 'Der Spurenverursacher trug Handschuhe. Eine daktyloskopische Identifizierung ist nicht möglich; die Spur belegt jedoch, dass das Fahrzeug berührt wurde.'
            : res.match ? 'Die Spur stimmt in mindestens zwölf Minutien mit einem im AFIS gespeicherten Fingerabdruck überein. Die Identität des Spurenverursachers gilt als gesichert.'
            : (res.fp && res.fp.usable ? 'Die Spur ist auswertbar, der Spurenverursacher ist aber nicht im AFIS erfasst. Wird die Person später erkennungsdienstlich behandelt, kann die Spur erneut verglichen werden.'
            : 'Die Spur ist zu schwach, verwischt oder von anderen Abdrücken überlagert. Eine Identifizierung ist nicht möglich.');
        if (typ === 'paint') return res.match
            ? 'Schichtfolge und Farbton stimmen mit dem Originallack des genannten Fahrzeugmodells überein. Über den Kennzeichenabgleich wurde das Fahrzeug ermittelt.'
            : 'Der Lack lässt sich keinem Fahrzeugmodell eindeutig zuordnen. Der Splitter ist asserviert und kann mit einem verdächtigen Fahrzeug direkt verglichen werden.';
        if (typ === 'gsr') return res.match
            ? 'An den Händen der Person wurden charakteristische Schmauchpartikel (Blei, Barium, Antimon) nachgewiesen. Das spricht für eine kürzliche Schussabgabe oder engen Kontakt zu einer Schussabgabe.'
            : 'Es wurden keine bzw. nur vereinzelte unspezifische Partikel gefunden. Eine Schussabgabe ist damit nicht ausgeschlossen, falls die Hände inzwischen gewaschen wurden.';
        if (typ === 'projectile') return res.match
            ? 'Das Geschoss lässt sich anhand der Zug- und Feldeindrücke einer registrierten Waffe zuordnen. Das Spurenbild ist für weitere Vergleiche gespeichert.'
            : 'Eine Zuordnung zu einer registrierten Waffe war nicht möglich. Das Spurenbild ist gespeichert und wird mit späteren Hülsen und Geschossen abgeglichen.';
        if (typ === 'casing') return res.match
            ? 'Die Spur lässt sich anhand der Waffenregisterdaten einer bestimmten Schusswaffe zuordnen. Das Riefenbild ist für Vergleiche mit weiteren Tatorten gespeichert.'
            : 'Eine Zuordnung zu einer registrierten Waffe war nicht möglich. Das Riefenbild ist gespeichert; stammt eine spätere Hülse aus derselben Waffe, wird sie automatisch zugeordnet.';
        return res.match
            ? 'Das DNA-Profil stimmt in allen untersuchten Merkmalen mit einem Eintrag der DNA-Analyse-Datei überein.'
            : 'Das Profil ist unvollständig. Ein Abgleich mit der DNA-Analyse-Datei ergab keinen verwertbaren Treffer.';
    },

    /** res = Ergebnis vom Server, ev = Asservat { id, typ, ort, gesichert_von, gesichert_am, labor_start } */
    render(res, ev) {
        if (!res) return '';
        const typ = ev.typ || (res.profile ? 'blood' : res.fp ? 'fingerprint' : res.paint ? 'paint' : res.gsr ? 'gsr' : 'casing');
        const tLabel = (typeof EV_TYPE !== 'undefined' && EV_TYPE[typ]) ? EV_TYPE[typ][0] : typ;
        const org = (S.org && S.org.name) ? S.org : (Lab.data && Lab.data.org) || {};
        const logo = org.logo ? `<img src="${esc(org.logo)}" alt="">` : '<i class="fa-solid fa-shield-halved"></i>';
        return `<article class="gut">
            <header class="gut-head">
                <div class="gut-logo">${logo}</div>
                <div class="gut-org"><b>${esc(org.name || 'Polizei')}</b><span>Kriminaltechnisches Institut · Abteilung Forensik</span></div>
                <div class="gut-ref"><div><span>Gutachten-Nr.</span><b>${esc(res.nr || 'KT-' + ev.id)}</b></div><div><span>Datum</span><b>${fmtDate(res.fertig || ev.labor_fertig)}</b></div></div>
            </header>
            <div class="gut-titlebar">
                <h2>${esc(res.title)}</h2>
                <span class="gut-stamp ${res.match ? 'hit' : 'miss'}">${res.match ? 'Treffer' : 'Kein Treffer'}</span>
            </div>
            <section><h4>1 · Untersuchungsauftrag</h4>
                <div class="gut-kv"><div>Asservat</div><div><b>${esc(ev.id)}</b></div><div>Spurenart</div><div>${esc(tLabel)}${res.caliber ? ' · ' + esc(res.caliber) : ''}</div>
                ${ev.ort ? `<div>Fundort</div><div>${esc(ev.ort)}</div>` : ''}${ev.gesichert_von ? `<div>Gesichert</div><div>${esc(ev.gesichert_von)}, ${fmtDate(ev.gesichert_am)}</div>` : ''}
                ${ev.labor_start ? `<div>Eingang Labor</div><div>${fmtDate(ev.labor_start)}</div>` : ''}</div>
            </section>
            ${res.method ? `<section><h4>2 · Untersuchungsmethode</h4><p>${esc(res.method)}</p></section>` : ''}
            <section><h4>${res.method ? '3' : '2'} · Befund</h4>
                ${(typ === 'casing' || typ === 'projectile') && res.seed ? `<figure>${this.striae(res.seed, res.match)}<figcaption>Vergleichsmikroskop: ${typ === 'projectile' ? 'Felder- und Zügeleindrücke am Geschossmantel' : 'Auswerfer- und Stoßbodenspuren'}${res.match ? ' – die Riefen setzen sich über die Trennlinie fort' : ''}</figcaption></figure>` : ''}
                ${res.fp ? `<figure>${this.fingerprint(res.fp)}<figcaption>Daktyloskopischer Vergleich${res.fp.usable && !res.glove ? ' – markierte Minutien (Endungen, Gabelungen)' : ''}</figcaption></figure>` : ''}
                ${res.paint ? `<figure>${this.paint(res.paint)}<figcaption>Querschliff unter dem Auflichtmikroskop, Schichtfolge von außen nach innen</figcaption></figure>` : ''}
                ${res.gsr ? `<figure>${this.gsrSpectrum(res.gsr)}<figcaption>REM/EDX-Summenspektrum der Klebestempel</figcaption></figure>` : ''}
                ${res.profile ? `<figure>${this.epg(res.profile)}<figcaption>Elektropherogramm, 12 STR-Systeme</figcaption></figure>
                    <table class="gut-str"><tr>${res.profile.map(p => `<th>${esc(p[0])}</th>`).join('')}</tr><tr>${res.profile.map(p => `<td>${p[1] ? `${p[1]}, ${p[2]}` : '–'}</td>`).join('')}</tr></table>` : ''}
                <div class="gut-kv">${(res.lines || []).map(l => `<div>${esc(l[0])}</div><div><b>${esc(l[1])}</b></div>`).join('')}</div>
            </section>
            <section class="gut-result ${res.match ? 'hit' : ''}"><h4>${res.method ? '4' : '3'} · Ergebnis</h4><p>${this.summary(res, typ)}</p></section>
            <footer class="gut-foot">
                <div class="gut-sign"><span class="gut-signature">${esc(res.analyst || 'Kriminaltechnik')}</span><span>${esc(res.analyst || 'Sachbearbeitung')}, Sachverständige(r)</span></div>
                <div class="gut-seal">${logo}<span>Kriminal&shy;technik</span></div>
            </footer>
        </article>`;
    },
};

/* ================================================================ LABORTERMINAL */
const Lab = {
    data: null, offset: 0, timer: null, refreshT: null,
    el() { return document.getElementById('labView'); },
    now() { return Math.floor(Date.now() / 1000) + this.offset; },

    open(d) {
        this.set(d);
        const el = this.el();
        el.classList.remove('hidden');
        clearInterval(this.timer); clearInterval(this.refreshT);
        this.timer = setInterval(() => this.tick(), 1000);
        this.refreshT = setInterval(async () => { const n = await post('labRefresh'); if (n && n.lab) this.set(n); }, 15000);
    },

    close() {
        this.el().classList.add('hidden');
        this.el().innerHTML = '';
        clearInterval(this.timer); clearInterval(this.refreshT);
        post('labClose');
    },

    set(d) {
        this.data = d;
        this.offset = (d.now || Math.floor(Date.now() / 1000)) - Math.floor(Date.now() / 1000);
        this.render();
    },

    notice(msg, ok) {
        const n = this.el().querySelector('.lab-notice');
        if (!n) return;
        n.className = 'lab-notice show ' + (ok ? 'ok' : 'err');
        n.textContent = msg;
        clearTimeout(this.nt);
        this.nt = setTimeout(() => n.classList.remove('show'), 5000);
    },

    render() {
        const d = this.data, el = this.el();
        const running = d.lab.filter(l => l.status === 'labor'), done = d.lab.filter(l => l.status === 'ausgewertet');
        const tIcon = t => (EV_TYPE[t] || [0, 'fa-solid fa-box'])[1];
        const tName = t => (EV_TYPE[t] || [t])[0];
        const dur = t => (d.duration || {})[t] || 5;   // Minuten (Config.Lab.duration)
        el.innerHTML = `<div class="lab">
            <header class="lab-top">
                <div class="lab-brand">${d.org && d.org.logo ? `<img src="${esc(d.org.logo)}" alt="">` : '<i class="fa-solid fa-flask"></i>'}
                    <div><b>Kriminaltechnisches Labor</b><span>${esc((d.org && d.org.name) || '')} · Labor-Informationssystem</span></div></div>
                <div class="lab-stats"><div><b>${d.bags.length}</b>zur Abgabe</div><div><b>${running.length}</b>in Auswertung</div><div><b>${done.length}</b>fertig</div></div>
                <div class="lab-user"><i class="fa-solid fa-id-badge"></i>${esc(d.officer || '')}<span class="lab-clock"></span></div>
                <button class="lab-x" data-close title="Schließen (Esc)"><i class="fa-solid fa-xmark"></i></button>
            </header>
            <div class="lab-cols">
                <section class="lab-col">
                    <h3><i class="fa-solid fa-box-archive"></i>Probeneingang <small>Beweistüten in deinem Inventar</small></h3>
                    <div class="lab-list">${d.bags.length ? d.bags.map(b => `
                        <div class="lab-card">
                            <div class="lab-ic ${b.typ}"><i class="${tIcon(b.typ)}"></i></div>
                            <div class="lab-main"><b>${esc(b.id)}</b><span>${tName(b.typ)}${b.ort ? ' · ' + esc(b.ort) : ''}</span>
                                ${b.by ? `<small>gesichert von ${esc(b.by)}, ${fmtDate(b.at)}</small>` : ''}
                                ${b.status && b.status !== 'gesichert' ? `<small class="warn">${b.status === 'labor' ? 'wird bereits ausgewertet' : 'bereits ausgewertet – Ergebnis im MDT'}</small>` : `<small>Auswertung ca. ${dur(b.typ)} Min.</small>`}</div>
                            <button class="lab-btn primary" data-submit="${b.slot}" ${b.status && b.status !== 'gesichert' ? 'disabled' : ''}><i class="fa-solid fa-right-to-bracket"></i>Übergeben</button>
                        </div>`).join('') : '<div class="lab-empty"><i class="fa-solid fa-box-open"></i>Keine gefüllten Beweistüten dabei.<small>Spuren mit der Taschenlampe finden, Fingerabdrücke mit dem Daktyloskopie-Koffer abziehen, Schmauchspuren mit dem Abriebset nehmen.</small></div>'}</div>
                </section>
                <section class="lab-col">
                    <h3><i class="fa-solid fa-microscope"></i>In Auswertung</h3>
                    <div class="lab-list">${running.length ? running.map(l => `
                        <div class="lab-card run" data-run="${esc(l.id)}" data-s="${l.labor_start || 0}" data-e="${l.labor_fertig || 0}">
                            <div class="lab-ic ${l.typ}"><i class="${tIcon(l.typ)}"></i><span class="spin"></span></div>
                            <div class="lab-main"><b>${esc(l.id)}</b><span>${tName(l.typ)}${l.ort ? ' · ' + esc(l.ort) : ''}</span>
                                <div class="lab-prog"><i></i></div><small class="lab-left"></small></div>
                        </div>`).join('') : '<div class="lab-empty"><i class="fa-solid fa-vial"></i>Gerade läuft keine Auswertung.</div>'}</div>
                </section>
                <section class="lab-col">
                    <h3><i class="fa-solid fa-file-circle-check"></i>Gutachten fertig</h3>
                    <div class="lab-list">${done.length ? done.map(l => `
                        <div class="lab-card done ${l.match ? 'hit' : ''}">
                            <div class="lab-ic ${l.typ}"><i class="${tIcon(l.typ)}"></i></div>
                            <div class="lab-main"><b>${esc(l.id)}</b><span>${esc(l.title || tName(l.typ))}</span>
                                <small class="${l.match ? 'ok' : ''}">${l.match ? '<i class="fa-solid fa-circle-check"></i> Verwertbarer Treffer' : 'Kein Treffer'}</small></div>
                            <div class="lab-acts"><button class="lab-btn" data-report="${esc(l.id)}"><i class="fa-solid fa-file-lines"></i>Gutachten</button>
                                <button class="lab-btn" data-retrieve="${esc(l.id)}" title="Beweistüte zurück ins Inventar"><i class="fa-solid fa-box-open"></i>Abholen</button></div>
                        </div>`).join('') : '<div class="lab-empty"><i class="fa-solid fa-hourglass"></i>Noch keine fertigen Gutachten.</div>'}</div>
                </section>
            </div>
            <div class="lab-notice"></div>
            <div class="lab-report hidden"></div>
        </div>`;
        el.querySelector('[data-close]').onclick = () => this.close();
        el.querySelectorAll('[data-submit]').forEach(b => b.onclick = async () => {
            b.disabled = true;
            const r = await post('labSubmit', { slot: Number(b.dataset.submit) });
            if (r && r.data) this.set(r.data);
            this.notice(r ? r.msg : 'Keine Verbindung', r && r.ok);
        });
        el.querySelectorAll('[data-retrieve]').forEach(b => b.onclick = async () => {
            b.disabled = true;
            const r = await post('labRetrieve', { id: b.dataset.retrieve });
            if (r && r.data) this.set(r.data);
            this.notice(r ? r.msg : 'Keine Verbindung', r && r.ok);
        });
        el.querySelectorAll('[data-report]').forEach(b => b.onclick = () => this.report(b.dataset.report));
        this.tick();
    },

    report(id) {
        const l = this.data.lab.find(x => x.id === id);
        if (!l || !l.res) return;
        const box = this.el().querySelector('.lab-report');
        box.classList.remove('hidden');
        box.innerHTML = `<div class="lab-report-in"><div class="lab-report-bar"><b><i class="fa-solid fa-file-lines"></i> Gutachten ${esc(id)}</b>
            <button class="lab-btn" data-rclose><i class="fa-solid fa-xmark"></i>Schließen</button></div>
            <div class="lab-paper">${Gutachten.render(l.res, l)}</div></div>`;
        box.querySelector('[data-rclose]').onclick = () => { box.classList.add('hidden'); box.innerHTML = ''; };
    },

    tick() {
        const el = this.el(), t = this.now();
        const clock = el.querySelector('.lab-clock');
        if (clock) { const d = new Date(); clock.textContent = `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`; }
        let finished = false;
        el.querySelectorAll('[data-run]').forEach(c => {
            const s = Number(c.dataset.s), e = Number(c.dataset.e);
            const p = e > s ? Math.min(1, Math.max(0, (t - s) / (e - s))) : 1;
            c.querySelector('.lab-prog i').style.width = (p * 100).toFixed(1) + '%';
            const left = Math.max(0, e - t);
            c.querySelector('.lab-left').textContent = left > 0 ? `noch ${Math.floor(left / 60)}:${pad(left % 60)} Min. · ${Math.round(p * 100)} %` : 'Gutachten wird erstellt …';
            if (left <= 0) finished = true;
        });
        if (finished && !this.pending) {
            this.pending = true;
            setTimeout(async () => { const n = await post('labRefresh'); this.pending = false; if (n && n.lab && !this.el().classList.contains('hidden')) this.set(n); }, 8000);
        }
    },
};

window.addEventListener('message', ({ data: msg }) => {
    if (msg && msg.type === 'lab') Lab.open(msg.data);
    if (msg && msg.type === 'labForceClose' && !Lab.el().classList.contains('hidden')) {
        Lab.el().classList.add('hidden'); Lab.el().innerHTML = '';
        clearInterval(Lab.timer); clearInterval(Lab.refreshT);
    }
});
document.addEventListener('keydown', e => {
    if (e.key !== 'Escape' || Lab.el().classList.contains('hidden')) return;
    const rep = Lab.el().querySelector('.lab-report:not(.hidden)');
    if (rep) { rep.classList.add('hidden'); rep.innerHTML = ''; return; }
    Lab.close();
});
