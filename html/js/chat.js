/* Dienst-Chat, Kennzeichenscanner-Anzeige, Lagebild */

/* ================================================================ DIENST-CHAT */
S.chat = [];
S.chatLoaded = false;

WM.register({
    id: 'chat', title: 'Dienst-Chat', icon: 'fa-solid fa-comments', color: '#2b8a9e', w: 560, h: 640,
    badge: () => S.chatUnread || 0,
    render(body, win) {
        S.chatUnread = 0;
        setTimeout(() => WM.renderTasks(), 0);
        body.innerHTML = `<div class="col chat">
            <div class="chat-log" data-log></div>
            <form class="chat-form" data-form><input class="inp" maxlength="400" placeholder="Nachricht an alle Beamten im Dienst"><button class="btn primary" title="Senden"><i class="fa-solid fa-paper-plane"></i></button></form>
        </div>`;
        const log = body.querySelector('[data-log]'), form = body.querySelector('[data-form]'), input = form.querySelector('input');

        const line = m => {
            if (m.system) return `<div class="chat-sys"><i class="fa-solid fa-robot"></i><span>${esc(m.text)}</span><time>${fmtTime(m.time)}</time></div>`;
            const mine = m.src === S.me.src;
            return `<div class="chat-msg ${mine ? 'mine' : ''}"><div class="chat-meta"><b>${esc(m.callsign || m.author)}</b>${m.callsign ? ` <span>${esc(m.author)}</span>` : ''}<time>${fmtTime(m.time)}</time></div><div class="chat-bubble">${esc(m.text)}</div></div>`;
        };
        const draw = () => {
            const atBottom = log.scrollHeight - log.scrollTop - log.clientHeight < 40;
            log.innerHTML = S.chat.length ? S.chat.map(line).join('') : '<div class="empty"><i class="fa-regular fa-comments"></i>Noch keine Nachrichten in dieser Schicht.</div>';
            if (atBottom || !draw.done) log.scrollTop = log.scrollHeight;
            draw.done = true;
        };
        form.onsubmit = async e => {
            e.preventDefault();
            const text = input.value.trim();
            if (!text) return;
            input.value = '';
            if (!await api('chatSend', { text })) input.value = text;
        };
        win.on('chat', draw);
        if (!S.chatLoaded) api('chatList', {}, true).then(list => { if (list) { S.chat = list; S.chatLoaded = true; draw(); } });
        draw();
        setTimeout(() => input.focus(), 50);
    },
});

function chatIncoming(msg) {
    if (S.chat.some(m => m.id === msg.id)) return;
    S.chat.push(msg);
    if (S.chat.length > 150) S.chat.shift();
    Bus.emit('chat', msg);
    const open = WM.wins.some(w => w.appId === 'chat' && !w.el.classList.contains('min'));
    if (!open && msg.src !== S.me.src) S.chatUnread = (S.chatUnread || 0) + 1;
    if (S.open && !open && msg.src !== S.me.src) toast('Dienst-Chat', `${msg.system ? 'System' : (msg.callsign || msg.author)}: ${msg.text}`, 'info', 4500);
}

/* ================================================================ KENNZEICHENSCANNER */
function plateHtml(r, label) {
    if (!r) return `<span class="anpr-label">${label}</span><div class="plate empty"><span class="eu">D</span><b>– – –</b></div><span class="anpr-speed"></span>`;
    return `<span class="anpr-label">${label}</span><div class="plate ${r.flag ? 'hit' : ''}"><span class="eu">D</span><b>${esc(r.plate)}</b></div><span class="anpr-speed">${r.speed} km/h</span>${r.flag ? `<div class="anpr-flag"><i class="fa-solid fa-triangle-exclamation"></i>${esc(r.flag)}</div>` : ''}`;
}

function anprUpdate(d) {
    const box = document.getElementById('anpr');
    box.classList.toggle('hidden', !d.show);
    if (!d.show) return;
    document.getElementById('anprOwn').textContent = `${d.own} km/h`;
    document.getElementById('anprFront').innerHTML = plateHtml(d.front, 'Vorne');
    document.getElementById('anprRear').innerHTML = plateHtml(d.rear, 'Hinten');
    box.classList.toggle('alert', !!((d.front && d.front.flag) || (d.rear && d.rear.flag)));
}

/* ================================================================ LAGEBILD (Desktop) */
function renderLage() {
    const box = document.getElementById('lage');
    if (!box || !S.open) return;
    const open = S.dispatch.calls.filter(c => c.status === 'offen');
    const p1 = open.filter(c => c.priority === 1).length;
    const units = S.dispatch.units;
    const free = units.filter(u => u.status === 1 || u.status === 2).length;
    const busy = units.filter(u => [3, 4, 7, 8, 9].includes(u.status)).length;
    const sos = units.filter(u => u.status === 0);
    const newest = open.slice().sort((a, b) => b.created - a.created)[0];
    const light = document.getElementById('lagelicht');
    if (light) light.className = sos.length ? 'sos' : (p1 ? 'p1' : '');
    box.classList.remove('hidden');
    box.innerHTML = `
        <div class="lage-title">Lage</div>
        ${sos.length ? `<div class="lage-sos"><i class="fa-solid fa-triangle-exclamation"></i>NOTRUF ${sos.map(u => esc(u.callsign)).join(', ')}</div>` : ''}
        <div class="lage-grid">
            <button data-open="leitstelle"><b>${open.length}</b>offene Einsätze${p1 ? `<em>${p1} × Prio 1</em>` : ''}</button>
            <button data-open="leitstelle"><b>${free}<small>/${units.length}</small></b>Einheiten frei</button>
            <button data-open="livemap"><b>${busy}</b>im Einsatz</button>
        </div>
        ${newest ? `<button class="lage-new" data-call="${newest.id}"><span>Neuester Einsatz</span>#${newest.id} ${esc(newest.title)}<small>${esc(newest.street)}, ${ago(newest.created)}</small></button>` : ''}`;
    box.querySelectorAll('[data-open]').forEach(b => b.onclick = () => WM.open(b.dataset.open));
    const n = box.querySelector('[data-call]');
    if (n) n.onclick = () => WM.open('leitstelle', { call: Number(n.dataset.call) });
}
Bus.on('dispatch', renderLage);
setInterval(renderLage, 30000);
