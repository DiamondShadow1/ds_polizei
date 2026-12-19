/* Aktenaustausch mit DOJ und Krankenhaus – Programm im MDT (Inhalt kommt aus der Resource ds_akten) */
/* Lädt die Oberfläche aus ds_akten nach, falls sie beim Start noch nicht da war (Startreihenfolge egal) */
function loadAktenApp() {
    if (window.AktenApp) return Promise.resolve(true);
    if (window.__akLoad) return window.__akLoad;
    window.__akLoad = new Promise(res => {
        if (!document.querySelector('link[href*="cfx-nui-ds_akten"]')) {
            const l = document.createElement('link'); l.rel = 'stylesheet'; l.href = 'https://cfx-nui-ds_akten/html/akten.css'; document.head.appendChild(l);
        }
        const s = document.createElement('script');
        s.src = 'https://cfx-nui-ds_akten/html/akten.js?t=' + Date.now();
        s.onload = () => res(!!window.AktenApp);
        s.onerror = () => { window.__akLoad = null; res(false); };
        document.head.appendChild(s);
    });
    return window.__akLoad;
}

WM.register({
    id: 'aktenaustausch', title: 'Aktenaustausch', icon: 'fa-solid fa-right-left', color: '#3d6fb0', w: 1240, h: 780,
    async render(body) {
        body.style.padding = '0';
        if (!(await loadAktenApp())) {
            body.innerHTML = `<div class="empty"><i class="fa-solid fa-plug-circle-xmark"></i>${t('Der Aktenaustausch (ds_akten) läuft nicht.')}</div>`;
            return;
        }
        AktenApp.mount(body, (action, data) => post('akten', { action, data }), { accent: '#3d7be0', takeTarget: 'an Akte anhängen: Nr. (optional)' });
    },
});
