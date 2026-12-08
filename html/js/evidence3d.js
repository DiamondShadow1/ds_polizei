/* 3D-Ansichten für Asservate (three.js): einzelnes Beweisstück und Tatort-Rekonstruktion */
const Ev3D = (() => {
    const T = () => window.THREE;

    function canvasTex(w, hgt, draw) {
        const c = document.createElement('canvas');
        c.width = w; c.height = hgt;
        draw(c.getContext('2d'), w, hgt);
        const tex = new (T().CanvasTexture)(c);
        tex.colorSpace = T().SRGBColorSpace;
        tex.anisotropy = 4;
        return tex;
    }

    /** Grundgerüst: Renderer, Kamera, Licht, Orbit-Steuerung, Render-Schleife */
    function stage(el, { fov = 35, autoRotate = false } = {}) {
        const THREE = T();
        const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
        renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
        renderer.toneMapping = THREE.ACESFilmicToneMapping;
        renderer.toneMappingExposure = 1.05;
        renderer.shadowMap.enabled = true;
        renderer.shadowMap.type = THREE.PCFShadowMap;   // PCFSoftShadowMap gibt es in neueren three.js-Versionen nicht mehr
        // FiveM (Chromium/ANGLE unter DirectX) meldet sonst harmlose Shader-Hinweise wie "X4122 … double precision" in der F8-Konsole
        renderer.debug.checkShaderErrors = false;
        el.appendChild(renderer.domElement);

        const scene = new THREE.Scene();
        const pmrem = new THREE.PMREMGenerator(renderer);
        scene.environment = pmrem.fromScene(new THREE.RoomEnvironment(), 0.04).texture;

        const camera = new THREE.PerspectiveCamera(fov, 1, 0.01, 500);
        const controls = new THREE.OrbitControls(camera, renderer.domElement);
        controls.enableDamping = true;
        controls.dampingFactor = 0.08;
        controls.autoRotate = autoRotate;
        controls.autoRotateSpeed = 1.2;
        controls.addEventListener('start', () => { controls.autoRotate = false; });

        const key = new THREE.DirectionalLight(0xffffff, 2.2);
        key.position.set(4, 8, 5);
        key.castShadow = true;
        key.shadow.mapSize.set(1024, 1024);
        scene.add(key, new THREE.HemisphereLight(0xdfe8ff, 0x2a2622, 0.6));

        const resize = () => {
            const w = el.clientWidth || 300, hgt = el.clientHeight || 200;
            renderer.setSize(w, hgt, false);
            renderer.domElement.style.width = '100%';
            renderer.domElement.style.height = '100%';
            camera.aspect = w / hgt;
            camera.updateProjectionMatrix();
        };
        const ro = new ResizeObserver(resize);
        ro.observe(el);
        resize();

        let alive = true;
        const tickers = [];
        const loop = t => {
            if (!alive) return;
            if (!el.isConnected) return dispose();
            tickers.forEach(f => f(t));
            controls.update();
            renderer.render(scene, camera);
            requestAnimationFrame(loop);
        };
        requestAnimationFrame(loop);

        function dispose() {
            if (!alive) return;
            alive = false;
            ro.disconnect();
            controls.dispose();
            scene.traverse(o => {
                if (o.geometry) o.geometry.dispose();
                if (o.material) [].concat(o.material).forEach(m => { if (m.map) m.map.dispose(); m.dispose(); });
            });
            pmrem.dispose();
            renderer.dispose();
            renderer.domElement.remove();
        }
        return { THREE, renderer, scene, camera, controls, key, tickers, dispose };
    }

    /* ------------------------------------------------------------ Modelle */
    function casingKind(caliber) {
        const c = String(caliber || '');
        if (/Kaliber 12/.test(c)) return 'shotgun';
        if (/×|BMG/.test(c)) return 'rifle';
        return 'pistol';
    }

    function headstampTexture(caliber, fired) {
        return canvasTex(512, 512, (g, w) => {
            g.fillStyle = '#c9a24b'; g.fillRect(0, 0, w, w);
            // feine Drehriefen
            for (let r = 20; r < 256; r += 3) { g.strokeStyle = `rgba(90,60,10,${0.05 + Math.random() * 0.06})`; g.beginPath(); g.arc(256, 256, r, 0, Math.PI * 2); g.stroke(); }
            // Zündhütchen
            g.fillStyle = '#b8b2a6'; g.beginPath(); g.arc(256, 256, 70, 0, Math.PI * 2); g.fill();
            g.strokeStyle = '#6f5a2c'; g.lineWidth = 6; g.stroke();
            if (fired) { g.fillStyle = '#6d675d'; g.beginPath(); g.arc(262, 250, 16, 0, Math.PI * 2); g.fill(); }
            // Bodenprägung im Kreis
            const text = `${String(caliber || '').toUpperCase()}  •  KM  •  ${String(caliber || '').toUpperCase()}  •  `;
            g.fillStyle = '#5b4214'; g.font = 'bold 34px Barlow, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
            const step = (Math.PI * 2) / text.length;
            for (let i = 0; i < text.length; i++) {
                const a = i * step - Math.PI / 2;
                g.save(); g.translate(256 + Math.cos(a) * 165, 256 + Math.sin(a) * 165); g.rotate(a + Math.PI / 2); g.fillText(text[i], 0, 0); g.restore();
            }
        });
    }

    function makeCasing(THREE, caliber, scale = 1) {
        const kind = casingKind(caliber);
        const group = new THREE.Group();
        const brass = new THREE.MeshStandardMaterial({ color: 0xc9a24b, metalness: 1, roughness: 0.28, side: THREE.DoubleSide });
        let pts, R;
        if (kind === 'rifle') {
            R = 0.48;
            pts = [[0.001, 0], [0.48, 0], [0.48, 0.12], [0.41, 0.14], [0.41, 0.24], [0.48, 0.28], [0.45, 3.6], [0.32, 3.9], [0.32, 4.5], [0.29, 4.5], [0.29, 3.9], [0.42, 3.6], [0.44, 0.4], [0.001, 0.4]];
        } else if (kind === 'shotgun') {
            R = 1.1;
            pts = [[0.001, 0], [1.1, 0], [1.1, 0.12], [1.02, 0.14], [1.02, 0.85], [0.95, 0.85], [0.95, 0.3], [0.001, 0.3]];
            const hull = new THREE.LatheGeometry([[1.0, 0.8], [1.0, 6.2], [0.75, 6.5], [0.72, 6.5], [0.94, 6.15], [0.94, 0.8]].map(p => new THREE.Vector2(p[0], p[1])), 48);
            group.add(new THREE.Mesh(hull, new THREE.MeshStandardMaterial({ color: 0x9c1f1f, roughness: 0.55, metalness: 0, side: THREE.DoubleSide })));
        } else {
            R = 0.49;
            pts = [[0.001, 0], [0.49, 0], [0.49, 0.12], [0.42, 0.14], [0.42, 0.22], [0.48, 0.26], [0.47, 1.92], [0.44, 1.92], [0.44, 0.35], [0.001, 0.35]];
        }
        group.add(new THREE.Mesh(new THREE.LatheGeometry(pts.map(p => new THREE.Vector2(p[0], p[1])), 64), brass));
        const base = new THREE.Mesh(new THREE.CircleGeometry(R * 0.995, 64), new THREE.MeshStandardMaterial({ map: headstampTexture(caliber, true), metalness: 0.9, roughness: 0.35 }));
        base.rotation.x = Math.PI / 2;
        base.position.y = -0.002;
        group.add(base);
        group.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
        group.scale.setScalar(scale);
        group.userData.length = kind === 'rifle' ? 4.5 : kind === 'shotgun' ? 6.5 : 1.92;
        return group;
    }

    function blobShape(THREE, r, rough = 0.25, seed = 1) {
        const s = new THREE.Shape();
        const n = 28;
        let rnd = seed;
        const rand = () => { rnd = (rnd * 9301 + 49297) % 233280; return rnd / 233280; };
        const off = Array.from({ length: n }, () => 1 + (rand() - 0.5) * rough * 2);
        const pts = off.map((k, i) => { const a = (i / n) * Math.PI * 2; return new THREE.Vector2(Math.cos(a) * k * r, Math.sin(a) * k * r); });
        s.moveTo(pts[0].x, pts[0].y);
        s.splineThru(pts.slice(1).concat([pts[0]]));
        return s;
    }

    function makeBlood(THREE, seed = 7) {
        const group = new THREE.Group();
        // Spurenträger: Stück Asphalt
        const asphalt = canvasTex(512, 512, (g, w) => {
            g.fillStyle = '#3b3b3d'; g.fillRect(0, 0, w, w);
            for (let i = 0; i < 9000; i++) { const v = 40 + Math.random() * 70; g.fillStyle = `rgb(${v},${v},${v + 3})`; g.fillRect(Math.random() * w, Math.random() * w, 1 + Math.random() * 3, 1 + Math.random() * 3); }
        });
        const slab = new THREE.Mesh(new THREE.BoxGeometry(7, 0.7, 5), new THREE.MeshStandardMaterial({ map: asphalt, roughness: 0.95 }));
        slab.position.y = -0.35;
        slab.receiveShadow = true; slab.castShadow = true;
        group.add(slab);
        const wet = new THREE.MeshStandardMaterial({ color: 0x3a0303, roughness: 0.16, metalness: 0.05 });
        const drops = [[0, 0, 1.0], [1.5, 0.6, 0.32], [-1.3, -0.8, 0.26], [2.2, 1.1, 0.16], [0.9, -1.3, 0.2], [-2.0, 0.9, 0.12], [2.7, 1.5, 0.09]];
        drops.forEach(([x, z, r], i) => {
            const geo = new THREE.ExtrudeGeometry(blobShape(THREE, r, i ? 0.1 : 0.22, seed + i * 13), { curveSegments: 96, depth: Math.max(0.03, r * 0.08), bevelEnabled: true, bevelThickness: r * 0.05, bevelSize: r * 0.06, bevelSegments: 2 });
            const m = new THREE.Mesh(geo, wet);
            m.rotation.x = -Math.PI / 2;
            m.position.set(x, 0.005, z);
            group.add(m);
        });
        return group;
    }

    function makeRuler(THREE, length = 10) {
        const tex = canvasTex(1024, 128, (g, w, hh) => {
            g.fillStyle = '#f2d23c'; g.fillRect(0, 0, w, hh);
            g.fillStyle = '#111';
            for (let mm = 0; mm <= length * 10; mm++) {
                const x = 12 + mm * ((w - 24) / (length * 10));
                const len = mm % 10 === 0 ? 60 : mm % 5 === 0 ? 40 : 22;
                g.fillRect(x - 1, 0, 2, len);
                if (mm % 10 === 0 && mm > 0 && mm < length * 10) { g.font = 'bold 34px Barlow, sans-serif'; g.textAlign = 'center'; g.fillText(String(mm / 10), x, 104); }
            }
            g.font = 'bold 26px Barlow, sans-serif'; g.textAlign = 'left'; g.fillText('cm', 22, 104);
        });
        const m = new THREE.Mesh(new THREE.BoxGeometry(length + 0.25, 0.06, 1.3), [
            new THREE.MeshStandardMaterial({ color: 0xd9bb30 }), new THREE.MeshStandardMaterial({ color: 0xd9bb30 }),
            new THREE.MeshStandardMaterial({ map: tex, roughness: 0.6 }), new THREE.MeshStandardMaterial({ color: 0xd9bb30 }),
            new THREE.MeshStandardMaterial({ color: 0xd9bb30 }), new THREE.MeshStandardMaterial({ color: 0xd9bb30 }),
        ]);
        m.receiveShadow = true;
        return m;
    }

    function mat(THREE, size, color = 0x2c3440) {
        const tex = canvasTex(512, 512, (g, w) => {
            g.fillStyle = '#2c3440'; g.fillRect(0, 0, w, w);
            g.strokeStyle = 'rgba(255,255,255,.06)'; g.lineWidth = 2;
            for (let i = 0; i <= w; i += 32) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i, w); g.stroke(); g.beginPath(); g.moveTo(0, i); g.lineTo(w, i); g.stroke(); }
        });
        tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
        tex.repeat.set(size / 16, size / 16);
        const m = new THREE.Mesh(new THREE.PlaneGeometry(size, size), new THREE.MeshStandardMaterial({ map: tex, roughness: 0.9 }));
        m.rotation.x = -Math.PI / 2;
        m.receiveShadow = true;
        return m;
    }

    /* ------------------------------------------------------------ Weitere Spurenarten */
    function makeProjectile(THREE, scale = 1) {
        const g = new THREE.Group();
        const cu = new THREE.MeshStandardMaterial({ color: 0xb87333, metalness: 0.85, roughness: 0.35 });
        const body = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.45, 0.9, 28), cu);
        g.add(body);
        // aufgepilzte Spitze
        const mush = new THREE.Mesh(new THREE.SphereGeometry(0.62, 28, 14, 0, Math.PI * 2, 0, Math.PI / 2), cu);
        mush.scale.set(1, 0.45, 1);
        mush.position.y = 0.45;
        g.add(mush);
        const lead = new THREE.Mesh(new THREE.CircleGeometry(0.34, 20), new THREE.MeshStandardMaterial({ color: 0x6d7178, roughness: 0.6, metalness: 0.4 }));
        lead.rotation.x = -Math.PI / 2;
        lead.position.y = 0.73;
        g.add(lead);
        // Zug- und Feldeindrücke
        for (let i = 0; i < 6; i++) {
            const groove = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.86, 0.02), new THREE.MeshStandardMaterial({ color: 0x7a4a22, roughness: 0.6 }));
            const a = i / 6 * Math.PI * 2;
            groove.position.set(Math.cos(a) * 0.45, 0, Math.sin(a) * 0.45);
            groove.rotation.y = -a;
            groove.rotation.z = 0.12;
            g.add(groove);
        }
        g.scale.setScalar(scale);
        g.traverse(o => { if (o.isMesh) o.castShadow = true; });
        return g;
    }

    function fingerprintTexture(seed) {
        return canvasTex(512, 640, g => {
            g.fillStyle = '#f7f5ef'; g.fillRect(0, 0, 512, 640);
            g.fillStyle = '#1c2a44'; g.font = 'bold 26px Barlow, sans-serif'; g.fillText(t('SPURENSICHERUNGSFOLIE'), 28, 48);
            g.font = '20px Barlow, sans-serif'; g.fillStyle = '#5b6576'; g.fillText(t('Daktyloskopische Spur'), 28, 78);
            g.save(); g.translate(256, 360);
            g.strokeStyle = 'rgba(20,20,24,.82)'; g.lineWidth = 3.2;
            let s = seed % 97 + 3;
            for (let i = 1; i < 26; i++) {
                s = (s * 16807) % 2147483647;
                g.beginPath();
                g.ellipse(Math.sin(i) * 4, i * 1.2, i * 7.2, i * 8.6, 0, Math.PI * (0.05 + (s % 10) / 100), Math.PI * (2 - (s % 7) / 60));
                g.stroke();
            }
            g.restore();
        });
    }

    function makeLiftCard(THREE, seed) {
        const card = new THREE.Mesh(new THREE.BoxGeometry(3.2, 0.03, 4), [
            new THREE.MeshStandardMaterial({ color: 0xeeeeea }), new THREE.MeshStandardMaterial({ color: 0xeeeeea }),
            new THREE.MeshStandardMaterial({ map: fingerprintTexture(seed), roughness: 0.6 }), new THREE.MeshStandardMaterial({ color: 0xdcdcd6 }),
            new THREE.MeshStandardMaterial({ color: 0xeeeeea }), new THREE.MeshStandardMaterial({ color: 0xeeeeea }),
        ]);
        card.castShadow = true;
        return card;
    }

    function makePaint(THREE, rgb, seed = 3) {
        const g = new THREE.Group();
        const col = new THREE.Color(`rgb(${(rgb || [120, 120, 120]).join(',')})`);
        let r = seed % 233280 || 7;
        const rand = () => { r = (r * 9301 + 49297) % 233280; return r / 233280; };
        for (let i = 0; i < 7; i++) {
            const shape = blobShape(THREE, 0.25 + rand() * 0.35, 0.45, i + seed);
            const geo = new THREE.ExtrudeGeometry(shape, { depth: 0.04, bevelEnabled: false });
            const m = new THREE.Mesh(geo, [new THREE.MeshStandardMaterial({ color: col, metalness: 0.35, roughness: 0.25 }), new THREE.MeshStandardMaterial({ color: 0x9a9890 })]);
            m.rotation.x = -Math.PI / 2;
            m.position.set((rand() - 0.5) * 2.4, 0.02 + i * 0.002, (rand() - 0.5) * 2.4);
            m.rotation.z = rand() * 6;
            m.castShadow = true;
            g.add(m);
        }
        return g;
    }

    function makeSwab(THREE) {
        const g = new THREE.Group();
        const alu = new THREE.MeshStandardMaterial({ color: 0xc9ced6, metalness: 0.9, roughness: 0.25 });
        const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.18, 0.18, 1.4, 20), alu);
        stem.position.y = 0.7;
        const head = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.75, 0.16, 36), alu);
        head.position.y = 1.45;
        const tape = new THREE.Mesh(new THREE.CylinderGeometry(0.66, 0.66, 0.02, 36), new THREE.MeshStandardMaterial({ color: 0x151515, roughness: 0.9 }));
        tape.position.y = 1.54;
        g.add(stem, head, tape);
        g.traverse(o => { if (o.isMesh) o.castShadow = true; });
        return g;
    }

    /* ------------------------------------------------------------ Einzelnes Asservat */
    function object(el, ev) {
        const st = stage(el, { autoRotate: true });
        const { THREE, scene, camera, controls } = st;
        scene.add(mat(THREE, 60));

        let focusY = 0.6, dist = 9;
        if (ev.typ === 'casing') {
            const c = makeCasing(THREE, ev.caliber, 1.6);
            const L = c.userData.length * 1.6;
            const R = casingKind(ev.caliber) === 'shotgun' ? 1.1 * 1.6 : 0.5 * 1.6;
            c.rotation.z = Math.PI / 2;      // liegt auf der Seite
            c.rotation.y = 0.5;
            c.position.set(L * 0.45, R, 0);
            scene.add(c);
            focusY = R;
            dist = Math.max(8, L * 2.1);
            const ruler = makeRuler(THREE, 10);
            ruler.position.set(0, 0.03, 3.2);
            scene.add(ruler);
        } else if (ev.typ === 'projectile') {
            const p = makeProjectile(THREE, 1.4);
            p.rotation.z = Math.PI / 2.3;
            p.position.set(0, 0.75, 0);
            scene.add(p);
            const ruler = makeRuler(THREE, 10);
            ruler.position.set(0, 0.03, 3.2);
            scene.add(ruler);
            focusY = 0.7; dist = 8;
        } else if (ev.typ === 'fingerprint') {
            const c = makeLiftCard(THREE, (ev.id || 'X').charCodeAt(4) * 31 || 9);
            c.position.y = 0.05;
            c.rotation.y = 0.25;
            scene.add(c);
            focusY = 0.1; dist = 9;
        } else if (ev.typ === 'paint') {
            scene.add(makePaint(THREE, ev.rgb, (ev.id || 'X').charCodeAt(3) || 5));
            const ruler = makeRuler(THREE, 10);
            ruler.position.set(0, 0.03, 2.6);
            scene.add(ruler);
            focusY = 0.1; dist = 8;
        } else if (ev.typ === 'gsr') {
            const sw = makeSwab(THREE);
            scene.add(sw);
            const sw2 = makeSwab(THREE);
            sw2.position.set(2, 0, 0.5);
            sw2.rotation.y = 0.6;
            scene.add(sw2);
            focusY = 0.9; dist = 8;
        } else {
            const b = makeBlood(THREE, (ev.id || 'X').charCodeAt(3) || 7);
            b.position.y = 0.7;
            scene.add(b);
            const ruler = makeRuler(THREE, 10);
            ruler.position.set(0, 0.03, 4.2);
            scene.add(ruler);
            focusY = 0.7;
            dist = 13;
        }
        camera.position.set(dist * 0.55, dist * 0.55, dist * 0.75);
        controls.target.set(0, focusY, 0.6);
        controls.minDistance = 3;
        controls.maxDistance = 40;
        controls.maxPolarAngle = Math.PI * 0.49;
        return st.dispose;
    }

    /* ------------------------------------------------------------ Tatort */
    function numberSprite(THREE, text, active) {
        const tex = canvasTex(128, 128, (g) => {
            g.fillStyle = active ? '#ffffff' : '#ffd400';
            g.beginPath(); g.moveTo(64, 6); g.lineTo(122, 118); g.lineTo(6, 118); g.closePath(); g.fill();
            g.strokeStyle = '#111'; g.lineWidth = 5; g.stroke();
            g.fillStyle = '#111'; g.font = 'bold 52px Barlow, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
            g.fillText(text, 64, 84);
        });
        const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, depthTest: false, sizeAttenuation: false }));
        s.renderOrder = 10;
        return s;
    }

    function textSprite(THREE, text, color = '#e8edf4') {
        const tex = canvasTex(256, 64, g => { g.fillStyle = color; g.font = 'bold 40px Barlow, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, 128, 32); });
        const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, depthTest: false, transparent: true }));
        s.scale.set(4, 1, 1);
        return s;
    }

    function crimeScene(el, data, onPick) {
        const st = stage(el, { fov: 45 });
        const { THREE, scene, camera, controls, renderer, tickers } = st;
        const items = data.items || [];
        // Mittelpunkt der Spuren als Zentrum der Szene
        const cx = items.length ? items.reduce((a, i) => a + i.x, 0) / items.length : 0;
        const cy = items.length ? items.reduce((a, i) => a + i.y, 0) / items.length : 0;
        items.forEach(i => { i.x -= cx; i.y -= cy; });
        let ext = 3;
        items.forEach(i => { ext = Math.max(ext, Math.abs(i.x), Math.abs(i.y)); });
        const size = Math.ceil(ext * 2 + 6);

        // Boden + 1-m-Raster
        const ground = new THREE.Mesh(new THREE.PlaneGeometry(size, size), new THREE.MeshStandardMaterial({ color: 0x343a42, roughness: 0.95 }));
        ground.rotation.x = -Math.PI / 2;
        ground.receiveShadow = true;
        scene.add(ground);
        const grid = new THREE.GridHelper(size, size, 0x6f7f95, 0x4a5462);
        grid.position.y = 0.01;
        scene.add(grid);

        // Absperrband als Rahmen
        const tape = canvasTex(256, 32, g => { for (let x = 0; x < 256; x += 32) { g.fillStyle = '#e8e8e8'; g.fillRect(x, 0, 16, 32); g.fillStyle = '#1d56a3'; g.fillRect(x + 16, 0, 16, 32); } });
        tape.wrapS = THREE.RepeatWrapping;
        const half = size / 2 - 1;
        [[0, -half, 0], [0, half, 0], [-half, 0, Math.PI / 2], [half, 0, Math.PI / 2]].forEach(([x, z, r]) => {
            const t = tape.clone(); t.needsUpdate = true; t.repeat.set((size - 2) / 1.2, 1);
            const m = new THREE.Mesh(new THREE.PlaneGeometry(size - 2, 0.12), new THREE.MeshBasicMaterial({ map: t, side: THREE.DoubleSide }));
            m.position.set(x, 1.0, z); m.rotation.y = r; scene.add(m);
            for (const s of [-1, 1]) {
                const post = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.04, 1.05), new THREE.MeshStandardMaterial({ color: 0x9aa3ad }));
                post.position.set(x + (r ? 0 : s * (size / 2 - 1)), 0.52, z + (r ? s * (size / 2 - 1) : 0));
                scene.add(post);
            }
        });

        // Nordpfeil (GTA +Y = Norden → three -Z)
        const north = textSprite(THREE, 'N ↑', '#9fc4ff');
        north.position.set(0, 0.6, -half - 0.8);
        scene.add(north);

        const pickables = [];
        let selectedRing = null;
        items.forEach((it, idx) => {
            const g = new THREE.Group();
            g.position.set(it.x, Math.max(0, it.z) * 0.3, -it.y);   // Höhenunterschiede leicht gestaucht
            const active = it.id === data.center;
            if (it.typ === 'casing') {
                const c = makeCasing(THREE, '9 mm', 0.09);
                c.rotation.z = Math.PI / 2;
                c.rotation.y = idx * 1.3;
                c.position.y = 0.045;
                g.add(c);
            } else if (it.typ === 'projectile') {
                const p = makeProjectile(THREE, 0.12);
                p.position.y = 0.06;
                g.add(p);
            } else if (it.typ === 'paint') {
                const p = makePaint(THREE, null, idx + 3);
                p.scale.setScalar(0.25);
                g.add(p);
            } else if (it.typ === 'fingerprint' || it.typ === 'gsr') {
                const m = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.04, 0.6), new THREE.MeshStandardMaterial({ color: it.typ === 'gsr' ? 0xc9ced6 : 0xf2f2ee }));
                m.position.y = 0.03;
                g.add(m);
            } else {
                const b = new THREE.Mesh(new THREE.CircleGeometry(0.35, 24), new THREE.MeshStandardMaterial({ color: 0x5a0808, roughness: 0.15 }));
                b.rotation.x = -Math.PI / 2;
                b.position.y = 0.02;
                g.add(b);
            }
            // Spurentafel
            const tent = new THREE.Mesh(new THREE.ConeGeometry(0.22, 0.4, 3), new THREE.MeshStandardMaterial({ color: active ? 0xffffff : 0xffd400, roughness: 0.5 }));
            tent.position.set(0.45, 0.2, 0);
            tent.castShadow = true;
            g.add(tent);
            const label = numberSprite(THREE, String(idx + 1), active);
            label.scale.set(0.075, 0.075, 1);
            label.position.set(0.45, 0.85, 0);
            g.add(label);
            const hit = new THREE.Mesh(new THREE.SphereGeometry(0.75, 8, 8), new THREE.MeshBasicMaterial({ visible: false }));
            hit.position.set(0.25, 0.4, 0);
            hit.userData.id = it.id;
            g.add(hit);
            pickables.push(hit);
            if (active) {
                selectedRing = new THREE.Mesh(new THREE.RingGeometry(0.55, 0.7, 40), new THREE.MeshBasicMaterial({ color: 0x3d9bff, transparent: true, opacity: 0.9, side: THREE.DoubleSide }));
                selectedRing.rotation.x = -Math.PI / 2;
                selectedRing.position.y = 0.03;
                g.add(selectedRing);
            }
            scene.add(g);
            it.number = idx + 1;
        });
        if (selectedRing) tickers.push(t => { const s = 1 + 0.15 * Math.sin(t / 250); selectedRing.scale.set(s, s, s); });

        const d = Math.max(6, ext * 1.5);
        camera.position.set(d * 0.55, d * 0.7, d * 0.85);
        controls.target.set(0, 0, 0);
        controls.maxPolarAngle = Math.PI * 0.47;
        controls.minDistance = 3;
        controls.maxDistance = size * 2;

        // Klick auf eine Spurentafel
        const ray = new THREE.Raycaster(), v = new THREE.Vector2();
        let down = null;
        renderer.domElement.addEventListener('pointerdown', e => { down = [e.clientX, e.clientY]; });
        renderer.domElement.addEventListener('pointerup', e => {
            if (!down || Math.hypot(e.clientX - down[0], e.clientY - down[1]) > 4) return;
            const r = renderer.domElement.getBoundingClientRect();
            v.set(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1);
            ray.setFromCamera(v, camera);
            const hit = ray.intersectObjects(pickables)[0];
            if (hit && onPick) onPick(hit.object.userData.id);
        });
        return st.dispose;
    }

    function available() {
        try { return !!window.THREE && !!document.createElement('canvas').getContext('webgl2'); } catch (e) { return false; }
    }

    return { object, crimeScene, available };
})();
