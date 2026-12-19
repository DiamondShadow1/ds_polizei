/* Start, Nachrichten vom Spiel, Dock, Startsequenz */
function pref(key, def = '') { try { return localStorage.getItem(key) ?? def; } catch (e) { return def; } }
function setPref(key, val) { try { localStorage.setItem(key, val); } catch (e) {} }

// Hintergrund: 'auto' = Bild aus der Config (Config.MDT.wallpaper), sonst Polizeiblau
function applyWallpaper() {
    const wall = document.querySelector('.wall');
    let w = pref('dsp_wall', 'auto');
    const img = S.org && S.org.wallpaper;
    if (w === 'auto') w = img ? 'w-photo' : '';
    if (w === 'w-photo' && !img) w = '';
    wall.className = 'wall ' + w;
    wall.style.backgroundImage = w === 'w-photo' ? `url("${img}")` : '';
    document.getElementById('desktop').classList.toggle('photo', w === 'w-photo');
}

function applyTheme() {
    document.getElementById('device').classList.toggle('theme-light', pref('dsp_theme') === 'light');
}

function updateTray() {
    const me = S.dispatch.units.find(u => u.src === S.me.src);
    const unit = document.getElementById('trayUnit');
    unit.innerHTML = me ? `${esc(me.callsign)} ${fmsChip(me.status)}` : (S.me.callsign ? esc(S.me.callsign) : '');
    const duty = document.getElementById('trayDuty');
    duty.classList.toggle('on', !!S.dutyStart);
    duty.innerHTML = S.dutyStart ? `<i class="fa-solid fa-user-clock"></i> ${fmtDuration(now() - S.dutyStart)}` : 'nicht im Dienst';
    const d = new Date();
    document.getElementById('trayClock').innerHTML = `${pad(d.getHours())}:${pad(d.getMinutes())}<small>${pad(d.getDate())}.${pad(d.getMonth() + 1)}.${d.getFullYear()}</small>`;
    const days = ['Sonntag', 'Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag'];
    const months = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
    document.getElementById('deskClock').innerHTML = `<b>${pad(d.getHours())}:${pad(d.getMinutes())}</b><span>${I18N.lang === 'de' ? `${days[d.getDay()]}, ${d.getDate()}. ${months[d.getMonth()]}` : d.toLocaleDateString(I18N.lang === 'pl' ? 'pl-PL' : 'en-US', { weekday: 'long', day: 'numeric', month: 'long' })}</span>
        <em class="${S.dutyStart ? '' : 'off'}"><i class="fa-solid fa-circle"></i>${S.dutyStart ? `Im Dienst seit ${fmtTime(S.dutyStart)} Uhr${me ? ', ' + esc(me.callsign) : ''}` : 'Nicht eingestempelt'}</em>`;
}

/* Startsequenz: einmal pro Sitzung beim ersten Öffnen */
let booted = false;
function boot() {
    const el = document.getElementById('boot');
    if (booted) return;
    booted = true;
    el.className = '';
    el.innerHTML = `<div class="boot-in">
        <div class="boot-logo">${S.org.logo ? `<img src="${esc(S.org.logo)}" alt="">` : DEFAULT_LOGO}</div>
        <div class="boot-org">${esc(S.org.name)}</div>
        <div class="boot-bar"><i></i></div>
        <div class="boot-lines"></div>
    </div>`;
    const lines = el.querySelector('.boot-lines');
    const steps = [
        [250, '<i class="fa-solid fa-check"></i>Verbindung zum Einsatzleitrechner hergestellt'],
        [650, `<i class="fa-solid fa-check"></i>Dienstausweis geprüft: ${esc(S.me.gradeLabel || '')} ${esc(S.me.name)}`],
        [1050, '<i class="fa-solid fa-check"></i>Lagebild und Einheiten geladen'],
    ];
    const timers = steps.map(([t, html]) => setTimeout(() => lines.appendChild(h(`<div>${html}</div>`)), t));
    const finish = () => {
        timers.forEach(clearTimeout);
        el.classList.add('out');
        setTimeout(() => el.classList.add('hidden'), 460);
    };
    timers.push(setTimeout(() => lines.appendChild(h(`<div class="boot-hello">Willkommen${S.me.callsign ? ', ' + esc(S.me.callsign) : ''}.</div>`)), 1400));
    timers.push(setTimeout(finish, 2100));
    el.onclick = finish;
}

function openMDT(data) {
    const modeChanged = S.mode !== data.mode;
    Object.assign(S, {
        open: true, mode: data.mode, me: data.me, org: data.org, fms: data.fms, partner: data.partner || null, fines: data.fines,
        recordTypes: data.recordTypes, map: data.map, dutyStart: data.dutyStart, extra: data.extra || {},
        timeOffset: data.serverTime - Math.floor(Date.now() / 1000),
    });
    if (modeChanged) WM.closeAll();
    const dev = document.getElementById('device');
    dev.classList.toggle('console', data.mode === 'console');
    dev.classList.toggle('full', data.mode === 'console' && !!data.consoleFull);
    dev.classList.remove('hidden');
    document.getElementById('wallOrg').textContent = S.org.name;
    document.getElementById('wallLogo').innerHTML = S.org.logo ? `<img src="${esc(S.org.logo)}" alt="">` : DEFAULT_LOGO;
    const startBtn = document.getElementById('startBtn');
    startBtn.classList.toggle('crest', !!S.org.logo);
    startBtn.innerHTML = S.org.logo ? `<img src="${esc(S.org.logo)}" alt="">` : '<span class="start-logo"></span>';
    applyWallpaper();
    applyTheme();
    WM.renderTasks();
    Desk.init();
    updateTray();
    Radio.labelKeys();
    boot();
    api('dispatchSnapshot', {}, true).then(s => { if (s) { S.dispatch = s; Bus.emit('dispatch'); updateTray(); } });
    if (!S.chatLoaded) api('chatList', {}, true).then(list => { if (list) { S.chat = list; S.chatLoaded = true; Bus.emit('chat'); } });
    renderLage();
    loadBoard();
    if (data.mode === 'console' && !WM.wins.some(w => w.appId === 'leitstelle')) WM.open('leitstelle');
}

function closeMDT() {
    WM.toggleStart(false);
    post('close');
}

window.addEventListener('message', ({ data: msg }) => {
    const d = msg.data;
    switch (msg.type) {
        case 'open': openMDT(d); break;
        case 'close':
            S.open = false;
            document.getElementById('device').classList.add('hidden');
            break;
        case 'dispatch':
            S.dispatch = d;
            Bus.emit('dispatch');
            if (S.open) { updateTray(); WM.renderTasks(); }
            break;
        case 'positions':
            S.positions = d || [];
            Bus.emit('positions');
            break;
        case 'newCall':
            if (S.open) toast(`Neuer Einsatz #${d.id}`, `${d.title} – ${d.street}`, d.priority === 1 ? 'error' : 'warning', 8000);
            break;
        case 'toast':
            if (S.open) toast(d.title, d.text, d.type || 'info');
            Bus.emit('toast', d);
            break;
        case 'duty':
            S.dutyStart = d.onDuty ? d.start : null;
            if (S.me) S.me.onDuty = d.onDuty;
            Bus.emit('duty');
            if (S.open) updateTray();
            break;
        case 'radioState': Radio.update(d); break;
        case 'radioFlash': Radio.flash(d.text, d.sub, d.hold || 2500); break;
        case 'dispatchMe': if (S.open) updateTray(); break;
        case 'chat': chatIncoming(d); if (S.open) WM.renderTasks(); break;
        case 'anpr': anprUpdate(d); break;
        case 'bodycam': BC.message(d); break;
        case 'lidar': Lidar.update(d); break;
        case 'radarFlash': Lidar.flash(); break;
        case 'radarCapture': Bus.emit('radar', d); break;
        case 'jail': JailHud.update(d); break;
        case 'pulse': Pulse.message(d); break;
        case 'i18n': S.i18n = Object.assign(S.i18n || {}, d); I18N.load(d.lang, d.dict); break;
    }
});

document.addEventListener('keydown', e => {
    if (BC.keydown(e)) { e.preventDefault(); return; }
    if (Radio.keydown(e)) { e.preventDefault(); return; }
    if (e.key !== 'Escape' || !S.open) return;
    const modal = document.querySelector('.modal-back');
    if (modal) { modal.remove(); return; }
    const dm = document.getElementById('deskMenu');
    if (dm && !dm.classList.contains('hidden')) { Desk.hideMenu(); return; }
    if (!document.getElementById('startmenu').classList.contains('hidden')) { WM.toggleStart(false); return; }
    closeMDT();
});

document.getElementById('startBtn').onclick = e => { e.stopPropagation(); WM.toggleStart(); };
document.getElementById('powerBtn').onclick = closeMDT;
document.getElementById('desktop').addEventListener('mousedown', e => {
    if (!e.target.closest('#startmenu') && !e.target.closest('#startBtn')) WM.toggleStart(false);
});

// Reihenfolge im Dock
// (Apps ohne festen Platz kommen automatisch dazu, damit nie eine verschwindet)
WM.order = (() => {
    const fixed = ['leitstelle', 'livemap', 'bodycam', 'chat', 'personen', 'fahrzeuge', 'waffen', 'waffenkammer', 'fuhrpark', 'akten', 'fahndung', 'bussgeld', 'verkehr', 'beweise', 'ermittlung', 'gewahrsam', 'personal', 'dienst', 'brett', 'statistik', 'dateien', 'notizen', 'einstellungen'];
    const rest = Object.keys(WM.apps).filter(id => !fixed.includes(id) && id !== 'einstellungen');
    const list = fixed.filter(id => WM.apps[id] && id !== 'einstellungen').concat(rest);
    if (WM.apps.einstellungen) list.push('einstellungen');
    return list;
})();

Radio.init();
applyWallpaper();
setInterval(() => { if (S.open) updateTray(); }, 1000);
post('ready').then(r => { if (r && r.lang) { S.i18n = r; I18N.load(r.lang, r.dict); } });
