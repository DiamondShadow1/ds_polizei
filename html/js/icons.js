/* Programm-Symbole (ab 5.1): eigene Duotone-Glyphen auf leuchtenden Kacheln.
   Klassen in den SVGs: i-w = weiß, i-w2 = halbtransparent, i-d = dunkle Kachelfarbe, i-g = Gold, i-r = Rot, i-b = Blau.
   Unbekannte Programme (z. B. eigene Erweiterungen) behalten ihr Font-Awesome-Symbol. */
const APP_ICONS = {
    streife: `<path class="i-w" d="M6 29c0-1.6.9-2.9 2.3-3.4l3.6-1.3 4.3-5.3c.9-1.1 2.2-1.7 3.6-1.7h9.6c1.6 0 3 .8 3.9 2l3.4 4.8 2.7.6c1.6.4 2.6 1.7 2.6 3.3v3.6c0 1-.8 1.8-1.8 1.8H7.8c-1 0-1.8-.8-1.8-1.8z"/>
        <rect class="i-r" x="17" y="10" width="7" height="4" rx="1.5"/><rect class="i-b" x="24" y="10" width="7" height="4" rx="1.5"/>
        <circle class="i-d" cx="14" cy="34" r="4"/><circle class="i-d" cx="34" cy="34" r="4"/><rect class="i-d" x="19" y="21" width="10" height="3" rx="1.5" opacity=".6"/>`,
    aktenaustausch: `<rect class="i-w2" x="4" y="9" width="19" height="25" rx="2.6"/><rect class="i-d" x="8" y="15" width="11" height="2.2" rx="1.1"/><rect class="i-d" x="8" y="20" width="8" height="2.2" rx="1.1" opacity=".6"/>
        <rect class="i-w" x="25" y="14" width="19" height="25" rx="2.6"/><rect class="i-d" x="29" y="20" width="11" height="2.2" rx="1.1"/><rect class="i-d" x="29" y="25" width="8" height="2.2" rx="1.1" opacity=".6"/>
        <path class="i-g" d="M14 38.5h7.5v-2.8l5 4.3-5 4.3V41.5H14z"/><path class="i-g" d="M34 9.5h-7.5V6.7l-5 4.3 5 4.3v-2.8H34z"/>`,
    personen: `<rect class="i-w2" x="7" y="9" width="34" height="5" rx="2.5"/><rect class="i-w" x="5" y="12" width="38" height="27" rx="5"/>
        <rect class="i-d" x="9" y="17" width="12" height="16" rx="2.5"/><circle class="i-w2" cx="15" cy="23" r="3.4"/><path class="i-w2" d="M9.8 33c.7-3.6 2.8-5.3 5.2-5.3s4.5 1.7 5.2 5.3z"/>
        <rect class="i-d" x="24" y="18" width="14" height="2.6" rx="1.3"/><rect class="i-d" x="24" y="23.5" width="10" height="2.6" rx="1.3" opacity=".6"/><rect class="i-d" x="24" y="29" width="12" height="2.6" rx="1.3" opacity=".6"/>
        <path class="i-g" d="M37 31.5l1.3 2.6 2.9.4-2.1 2 .5 2.9-2.6-1.4-2.6 1.4.5-2.9-2.1-2 2.9-.4z"/>`,
    fahrzeuge: `<path class="i-w" d="M6 28.5c0-1.6.9-2.9 2.3-3.4l3.6-1.3 4.3-5.3c.9-1.1 2.2-1.7 3.6-1.7h9.6c1.6 0 3 .8 3.9 2l3.4 4.8 2.7.6c1.6.4 2.6 1.7 2.6 3.3v3.6c0 1-.8 1.8-1.8 1.8H7.8c-1 0-1.8-.8-1.8-1.8z"/>
        <path class="i-d" d="M17.4 19.6c.4-.6 1.1-.9 1.8-.9h4.3v5.1h-9.2zM25.4 18.7h4c.8 0 1.5.4 1.9 1l2.6 4.1h-8.5z"/>
        <circle class="i-d" cx="14" cy="32.5" r="4.6"/><circle class="i-w2" cx="14" cy="32.5" r="1.9"/><circle class="i-d" cx="33" cy="32.5" r="4.6"/><circle class="i-w2" cx="33" cy="32.5" r="1.9"/>
        <circle class="i-w" cx="35" cy="14" r="7.2"/><circle class="i-d" cx="35" cy="14" r="4.6"/><circle class="i-w2" cx="33.4" cy="12.4" r="1.4"/><rect class="i-w" x="39.6" y="18.4" width="3.4" height="8" rx="1.7" transform="rotate(-45 41.3 22.4)"/>`,
    akten: `<path class="i-w2" d="M5 13.5C5 11.6 6.6 10 8.5 10h9l3.6 3.6H39.5c1.9 0 3.5 1.6 3.5 3.5V36c0 1.9-1.6 3.5-3.5 3.5h-31C6.6 39.5 5 37.9 5 36z"/>
        <rect class="i-w" x="11" y="7" width="24" height="20" rx="2" transform="rotate(-6 23 17)"/><rect class="i-w" x="14" y="8.5" width="24" height="20" rx="2" transform="rotate(4 26 18.5)" opacity=".9"/>
        <rect class="i-d" x="18" y="13" width="15" height="2.2" rx="1.1" transform="rotate(4 25.5 14)"/><rect class="i-d" x="17.7" y="17.5" width="11" height="2.2" rx="1.1" transform="rotate(4 23 18.6)" opacity=".6"/>
        <path class="i-w" d="M5 21.5c0-1.4 1.1-2.5 2.5-2.5h33c1.4 0 2.5 1.1 2.5 2.5V36c0 1.9-1.6 3.5-3.5 3.5h-31C6.6 39.5 5 37.9 5 36z"/>
        <rect class="i-d" x="17" y="25" width="14" height="5" rx="2.5"/><rect class="i-g" x="17" y="25" width="5" height="5" rx="2.5"/>`,
    fahndung: `<rect class="i-w" x="9" y="5" width="30" height="38" rx="3"/><rect class="i-r" x="9" y="5" width="30" height="8" rx="3"/><rect class="i-r" x="9" y="9" width="30" height="4"/>
        <rect class="i-w" x="14" y="7.6" width="20" height="2.6" rx="1.3"/>
        <circle class="i-d" cx="24" cy="22.5" r="5"/><path class="i-d" d="M14.5 36c1-5.6 4.8-8.4 9.5-8.4s8.5 2.8 9.5 8.4z"/>
        <rect class="i-d" x="14" y="38" width="20" height="2" rx="1" opacity=".5"/>
        <path class="i-g" d="M39.5 26.5l1.6 3.3 3.6.5-2.6 2.5.6 3.6-3.2-1.7-3.2 1.7.6-3.6-2.6-2.5 3.6-.5z"/>`,
    gesetzbuch: `<path class="i-w2" d="M9 9.5c0-1.9 1.6-3.5 3.5-3.5H37v32H12.5C10.6 38 9 39.6 9 41.5z"/>
        <path class="i-w" d="M12.5 6H39v30H12.5C10.6 36 9 37.6 9 39.5V9.5C9 7.6 10.6 6 12.5 6z"/><path class="i-w2" d="M12.5 38H39v4H12.5a2 2 0 010-4z"/>
        <rect class="i-g" x="14" y="6" width="3" height="30"/>
        <path d="M22 14.5h12M24 14.5l-2.6 6.2M24 14.5l2.6 6.2M32 14.5l-2.6 6.2M32 14.5l2.6 6.2" style="fill:none;stroke:var(--d);stroke-width:1.5;stroke-linecap:round"/>
        <path class="i-d" d="M21.2 20.7a2.8 1.6 0 005.6 0zM29.2 20.7a2.8 1.6 0 005.6 0z"/><rect class="i-d" x="27.2" y="13" width="1.6" height="13" rx=".8"/><rect class="i-d" x="23.5" y="26" width="9" height="2.2" rx="1.1"/>
        <rect class="i-g" x="20" y="30.6" width="15" height="1.8" rx=".9" opacity=".8"/>`,
    bussgeld: `<path class="i-w" d="M10 5h28v35l-3.5-2.5-3.5 2.5-3.5-2.5-3.5 2.5-3.5-2.5-3.5 2.5-3.5-2.5L10 40z"/>
        <rect class="i-d" x="15" y="11" width="18" height="2.6" rx="1.3"/><rect class="i-d" x="15" y="16.5" width="12" height="2.6" rx="1.3" opacity=".55"/><rect class="i-d" x="15" y="21.5" width="14" height="2.6" rx="1.3" opacity=".55"/>
        <rect class="i-d" x="15" y="27" width="18" height="1.6" rx=".8" opacity=".35"/>
        <circle class="i-g" cx="33.5" cy="33" r="8.5"/><path class="i-d" d="M34.6 27.6v1.3c1.4.3 2.4 1.2 2.6 2.4l-1.9.4c-.2-.8-.9-1.2-1.9-1.2-1.1 0-1.8.5-1.8 1.2 0 .6.4.9 2.1 1.3 2.4.5 3.6 1.3 3.6 3.1 0 1.4-1 2.5-2.7 2.8v1.4h-1.8V39c-1.7-.3-2.8-1.3-3-2.8l2-.4c.2 1 1 1.5 2.1 1.5 1.2 0 1.9-.5 1.9-1.2 0-.6-.5-1-2.2-1.4-2.3-.5-3.5-1.3-3.5-3 0-1.4 1-2.4 2.6-2.7v-1.4z"/>`,
    beweise: `<path class="i-w2" d="M8 15l16-7 16 7-16 7z"/><path class="i-w" d="M8 15l16 7v19L8 34z"/><path class="i-w" d="M40 15L24 22v19l16-7z" opacity=".82"/>
        <path class="i-d" d="M24 22v19" stroke="rgba(0,0,0,.18)" stroke-width="1"/>
        <rect class="i-d" x="11.5" y="23.5" width="1.4" height="7" transform="skewY(26)" opacity=".7"/><rect class="i-d" x="14" y="24.6" width="2.2" height="7" transform="skewY(26)" opacity=".7"/><rect class="i-d" x="17.3" y="26.2" width="1.2" height="7" transform="skewY(26)" opacity=".7"/>
        <path class="i-g" d="M30 26.5l9-4.2c.7-.3 1.5 0 1.8.7l2.1 4.6c.3.7 0 1.5-.7 1.8l-9 4.2z"/><circle class="i-d" cx="40.2" cy="26" r="1.1"/>
        <path d="M30 26.5c-3 1-5.5 0-7-2" fill="none" stroke="#fff" stroke-width="1.3" stroke-linecap="round" opacity=".8"/>`,
    dienst: `<circle class="i-w" cx="22" cy="24" r="16"/><circle class="i-w2" cx="22" cy="24" r="12.5"/><circle class="i-w" cx="22" cy="24" r="11"/>
        <rect class="i-d" x="21" y="15" width="2.2" height="10" rx="1.1"/><rect class="i-d" x="21" y="23" width="2.2" height="7.5" rx="1.1" transform="rotate(-58 22 24)"/><circle class="i-d" cx="22" cy="24" r="2"/>
        <circle class="i-d" cx="22" cy="14.6" r=".9" opacity=".5"/><circle class="i-d" cx="31.4" cy="24" r=".9" opacity=".5"/><circle class="i-d" cx="22" cy="33.4" r=".9" opacity=".5"/><circle class="i-d" cx="12.6" cy="24" r=".9" opacity=".5"/>
        <path class="i-g" d="M37 27l2.6 1.2 2.9-.4.4 2.9 1.9 2.2-1.9 2.2-.4 2.9-2.9-.4L37 39l-2.6-1.2-2.9.4-.4-2.9-1.9-2.2 1.9-2.2.4-2.9 2.9.4z"/><path class="i-d" d="M37 30.2l1 2 2.2.3-1.6 1.6.4 2.2-2-1-2 1 .4-2.2-1.6-1.6 2.2-.3z"/>`,
    einstellungen: `<path class="i-w" d="M21 5h6l1 5a14 14 0 0 1 3.9 2.3l4.8-1.7 3 5.2-3.8 3.3a14 14 0 0 1 0 4.5l3.8 3.3-3 5.2-4.8-1.7a14 14 0 0 1-3.9 2.3l-1 5h-6l-1-5a14 14 0 0 1-3.9-2.3l-4.8 1.7-3-5.2 3.8-3.3a14 14 0 0 1 0-4.5L6.3 15.8l3-5.2 4.8 1.7A14 14 0 0 1 18 10z" transform="translate(0 2.5)"/>
        <circle class="i-d" cx="24" cy="24" r="7.2"/><circle class="i-w2" cx="24" cy="24" r="3.4"/>`,
    waffenkammer: `<rect class="i-w2" x="5" y="7" width="38" height="34" rx="4"/><rect class="i-d" x="8" y="10" width="32" height="28" rx="2.5" opacity=".55"/>
        <path class="i-w" d="M9 17.5h21l2-1.6h6.6v3.6H34l-.8 1.7h-4.6l-1.2 2.6h-3.6l1-2.6H18.4l-1.6 4.1h-5.4l1.5-4.1H9z"/>
        <path class="i-w" d="M9 29.5h21l2-1.6h6.6v3.6H34l-.8 1.7h-4.6l-1.2 2.6h-3.6l1-2.6H18.4l-1.6 4.1h-5.4l1.5-4.1H9z" opacity=".75"/>
        <rect class="i-g" x="33" y="33.5" width="9" height="7.5" rx="1.6"/><path d="M35 33.5v-2.2a2.5 2.5 0 0 1 5 0v2.2" fill="none" stroke="#ffd27a" stroke-width="1.6"/>`,
    fuhrpark: `<rect class="i-r" x="15" y="6" width="9" height="5" rx="2"/><rect class="i-b" x="24" y="6" width="9" height="5" rx="2"/>
        <ellipse cx="19.5" cy="8.5" rx="9" ry="4.5" fill="#ff5a6a" opacity=".28"/><ellipse cx="28.5" cy="8.5" rx="9" ry="4.5" fill="#5aa8ff" opacity=".28"/>
        <path class="i-w" d="M9 22l3.4-8.2c.6-1.4 2-2.3 3.5-2.3h16.2c1.5 0 2.9.9 3.5 2.3L39 22c1.8.6 3 2.3 3 4.2V35c0 1.1-.9 2-2 2H8c-1.1 0-2-.9-2-2v-8.8c0-1.9 1.2-3.6 3-4.2z"/>
        <path class="i-d" d="M13.5 21.5l2.4-6c.2-.5.7-.8 1.2-.8h13.8c.5 0 1 .3 1.2.8l2.4 6z"/>
        <rect class="i-d" x="9.5" y="25.5" width="7" height="3.6" rx="1.8"/><rect class="i-d" x="31.5" y="25.5" width="7" height="3.6" rx="1.8"/><rect class="i-d" x="19" y="30" width="10" height="3" rx="1" opacity=".7"/>
        <rect class="i-d" x="8" y="37" width="7" height="5" rx="1.5"/><rect class="i-d" x="33" y="37" width="7" height="5" rx="1.5"/>`,
    waffen: `<path class="i-w" d="M6 14.5c0-1.1.9-2 2-2h28.5l1.5-1.5h3.5v6H33l-1.3 3.3h-8l-2.2 1.4-3.6 9.6c-.3.8-1.1 1.3-2 1.3h-5.6c-1.3 0-2.2-1.3-1.8-2.5l3.2-9H8c-1.1 0-2-.9-2-2z"/>
        <path class="i-d" d="M20.5 21.3h3.2l-1 3.6c-.2.6-.7 1-1.3 1h-2.4z" opacity=".75"/><rect class="i-d" x="10" y="15" width="20" height="1.8" rx=".9" opacity=".45"/>
        <rect class="i-w2" x="23" y="29" width="21" height="13" rx="2.5"/>
        <path class="i-d" d="M26 32h1.2v7H26zm2.4 0h.8v7h-.8zm1.9 0h1.6v7h-1.6zm2.6 0h.8v7h-.8zm1.8 0h1.4v7h-1.4zm2.4 0h.8v7h-.8zm1.8 0h1.6v7h-1.6z"/>`,
    gewahrsam: `<rect class="i-w2" x="7" y="5" width="34" height="38" rx="3"/><rect class="i-d" x="10.5" y="8.5" width="27" height="31" rx="1.5" opacity=".7"/>
        <rect class="i-w" x="13" y="8.5" width="3" height="31" rx="1.5"/><rect class="i-w" x="19.5" y="8.5" width="3" height="31" rx="1.5"/><rect class="i-w" x="26" y="8.5" width="3" height="31" rx="1.5"/><rect class="i-w" x="32.5" y="8.5" width="3" height="31" rx="1.5"/>
        <rect class="i-w" x="10.5" y="15" width="27" height="2.6" rx="1.3"/><rect class="i-w" x="10.5" y="30" width="27" height="2.6" rx="1.3"/>
        <rect class="i-g" x="31" y="20" width="9" height="8" rx="1.6"/><circle class="i-d" cx="35.5" cy="23.6" r="1.4"/><rect class="i-d" x="35" y="24" width="1" height="2.4"/>`,
    personal: `<circle class="i-w2" cx="33" cy="15" r="5.5"/><path class="i-w2" d="M24.5 35c.5-7 4-10.5 8.5-10.5S41 28 41.5 35z"/>
        <circle class="i-w" cx="19" cy="16.5" r="7"/><path class="i-w" d="M6.5 39c.7-9 5.6-13.4 12.5-13.4S30.8 30 31.5 39z"/>
        <circle class="i-g" cx="36" cy="35" r="7.5"/><path class="i-d" d="M36 30.4l1.3 2.6 2.9.4-2.1 2 .5 2.9-2.6-1.4-2.6 1.4.5-2.9-2.1-2 2.9-.4z"/>`,
    notizen: `<path class="i-w" d="M8 9c0-1.7 1.3-3 3-3h26c1.7 0 3 1.3 3 3v20.5L28.5 41H11c-1.7 0-3-1.3-3-3z"/><path class="i-w2" d="M28.5 41V32.5c0-1.7 1.3-3 3-3H40z"/>
        <rect class="i-d" x="13" y="13" width="20" height="2.4" rx="1.2" opacity=".7"/><rect class="i-d" x="13" y="18.5" width="16" height="2.4" rx="1.2" opacity=".5"/><rect class="i-d" x="13" y="24" width="12" height="2.4" rx="1.2" opacity=".5"/>
        <path class="i-g" d="M33.5 6.5l6.2 6.2-14.5 14.5-7.6 1.4 1.4-7.6z"/><path class="i-d" d="M19.3 24.5l4.2 4.2-5.9 1.7z" opacity=".55"/><path class="i-r" d="M35.8 4.2a2 2 0 0 1 2.8 0l3.4 3.4a2 2 0 0 1 0 2.8l-2.3 2.3-6.2-6.2z"/>`,
    bodycam: `<rect class="i-w2" x="18" y="3" width="12" height="6" rx="2"/><rect class="i-w" x="10" y="7" width="28" height="35" rx="6"/>
        <circle class="i-d" cx="24" cy="20" r="8.6"/><circle class="i-w2" cx="24" cy="20" r="5.4"/><circle class="i-d" cx="24" cy="20" r="3.3"/><circle class="i-w" cx="22.4" cy="18.4" r="1.2"/>
        <circle class="i-r" cx="15.5" cy="34.5" r="2.6"/><rect class="i-d" x="21" y="32.5" width="12" height="4" rx="2" opacity=".6"/>
        <circle cx="15.5" cy="34.5" r="4.4" fill="none" stroke="#ff5a6a" stroke-width="1" opacity=".55"/>`,
    chat: `<path class="i-w2" d="M18 8h21c2.2 0 4 1.8 4 4v12c0 2.2-1.8 4-4 4h-2v5l-6-5H18c-2.2 0-4-1.8-4-4V12c0-2.2 1.8-4 4-4z"/>
        <path class="i-w" d="M9 16h20c2.2 0 4 1.8 4 4v11c0 2.2-1.8 4-4 4H17l-7 6v-6H9c-2.2 0-4-1.8-4-4V20c0-2.2 1.8-4 4-4z"/>
        <circle class="i-d" cx="12.5" cy="25.5" r="2.1"/><circle class="i-d" cx="19" cy="25.5" r="2.1"/><circle class="i-d" cx="25.5" cy="25.5" r="2.1"/>`,
    leitstelle: `<path d="M9 24a15 15 0 0 1 30 0" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>
        <rect class="i-w" x="5" y="22" width="9" height="14" rx="4"/><rect class="i-w" x="34" y="22" width="9" height="14" rx="4"/>
        <path d="M38.5 36c0 4-4 6.5-10 6.5" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/><rect class="i-g" x="22" y="40" width="8" height="5" rx="2.5"/>
        <path d="M20 13.5a6 6 0 0 1 8 0M17 10a11 11 0 0 1 14 0" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" opacity=".55"/>
        <circle class="i-r" cx="24" cy="17.5" r="2"/>`,
    brett: `<rect class="i-w2" x="4" y="8" width="40" height="32" rx="3.5"/><rect class="i-d" x="7" y="11" width="34" height="26" rx="2" opacity=".55"/>
        <rect class="i-w" x="10" y="14" width="13" height="15" rx="1" transform="rotate(-5 16.5 21.5)"/><rect class="i-w" x="25" y="16" width="13" height="17" rx="1" transform="rotate(4 31.5 24.5)"/>
        <rect class="i-d" x="12" y="19" width="9" height="1.6" rx=".8" transform="rotate(-5 16.5 20)" opacity=".6"/><rect class="i-d" x="12.4" y="22.5" width="7" height="1.6" rx=".8" transform="rotate(-5 16 23.3)" opacity=".5"/>
        <rect class="i-d" x="27" y="21.5" width="9" height="1.6" rx=".8" transform="rotate(4 31.5 22.3)" opacity=".6"/><rect class="i-d" x="27" y="25" width="7" height="1.6" rx=".8" transform="rotate(4 30.5 25.8)" opacity=".5"/>
        <circle class="i-r" cx="16" cy="14.5" r="2.4"/><circle class="i-g" cx="31.8" cy="16.5" r="2.4"/>`,
    statistik: `<rect class="i-d" x="5" y="40" width="38" height="2.4" rx="1.2" opacity=".5"/>
        <rect class="i-w2" x="8" y="28" width="7" height="12" rx="1.8"/><rect class="i-w" x="17.5" y="20" width="7" height="20" rx="1.8"/><rect class="i-w2" x="27" y="25" width="7" height="15" rx="1.8"/><rect class="i-w" x="36" y="14" width="6" height="26" rx="1.8"/>
        <path d="M8 21l9.5-7 9.5 4.5L40 7" fill="none" stroke="#ffd27a" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
        <circle class="i-g" cx="40" cy="7" r="3"/><circle class="i-g" cx="17.5" cy="14" r="2"/><circle class="i-g" cx="27" cy="18.5" r="2"/>`,
    vollzug: `<path class="i-w2" d="M5 40V22l5-3 5 3v18z"/><path class="i-w2" d="M33 40V22l5-3 5 3v18z"/>
        <path class="i-w" d="M24 4l13 5v13c0 9-6 15.5-13 18.5C17 37.5 11 31 11 22V9z"/>
        <rect class="i-d" x="17" y="14" width="2.6" height="17" rx="1.3"/><rect class="i-d" x="22.7" y="14" width="2.6" height="20" rx="1.3"/><rect class="i-d" x="28.4" y="14" width="2.6" height="17" rx="1.3"/>
        <rect class="i-d" x="15" y="20.5" width="18" height="2.2" rx="1.1" opacity=".55"/>
        <rect class="i-r" x="6.5" y="24" width="3" height="3" rx=".8"/><rect class="i-b" x="38.5" y="24" width="3" height="3" rx=".8"/>`,
    ermittlung: `<circle class="i-w" cx="20" cy="20" r="14"/><circle class="i-d" cx="20" cy="20" r="10.5"/>
        <g fill="none" stroke="#fff" stroke-width="1.5" stroke-linecap="round" opacity=".9">
            <path d="M14.5 22.5c0-4 2.5-6.8 5.5-6.8s5.5 2.8 5.5 6.8"/><path d="M17 25.5c-.2-1-.3-2-.3-3 0-2.4 1.4-4 3.3-4s3.3 1.6 3.3 4c0 1.6-.2 3-.7 4.4"/>
            <path d="M20 21.8c0 2-.4 3.8-1.2 5.3"/><path d="M12.6 18.6c1.3-3.2 4-5.2 7.4-5.2 3.3 0 6 1.9 7.3 5"/></g>
        <rect class="i-w" x="29" y="30" width="6" height="15" rx="3" transform="rotate(-45 32 37.5)"/><rect class="i-g" x="28.9" y="28" width="6.2" height="4" rx="1.2" transform="rotate(-45 32 30)"/>`,
    dateien: `<rect class="i-w" x="8" y="5" width="32" height="38" rx="3.5"/>
        <rect class="i-d" x="11" y="8.5" width="26" height="9.5" rx="1.8" opacity=".35"/><rect class="i-d" x="11" y="19.5" width="26" height="9.5" rx="1.8" opacity=".35"/><rect class="i-d" x="11" y="30.5" width="26" height="9.5" rx="1.8" opacity=".35"/>
        <rect class="i-d" x="19.5" y="12" width="9" height="2.6" rx="1.3"/><rect class="i-d" x="19.5" y="23" width="9" height="2.6" rx="1.3"/><rect class="i-d" x="19.5" y="34" width="9" height="2.6" rx="1.3"/>
        <rect class="i-g" x="14" y="19" width="12" height="4" rx="1" transform="rotate(-8 20 21)"/>`,
    verkehr: `<path d="M8 33a16 16 0 1 1 32 0" fill="none" stroke="rgba(255,255,255,.45)" stroke-width="5" stroke-linecap="round"/>
        <path d="M8 33a16 16 0 0 1 22.5-14.6" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>
        <path d="M35.5 21.5a16 16 0 0 1 4.5 11.5" fill="none" stroke="#ff5a6a" stroke-width="5" stroke-linecap="round"/>
        <path class="i-r" d="M24 33l11-12-1.6 3.4L26 35.2z"/><circle class="i-w" cx="24" cy="33" r="4.2"/><circle class="i-d" cx="24" cy="33" r="1.8"/>
        <rect class="i-w2" x="14" y="39" width="20" height="4" rx="2"/>`,
    livemap: `<path class="i-w2" d="M5 12l12-5 14 5 12-5v29l-12 5-14-5-12 5z"/><path class="i-w" d="M17 7l14 5v29l-14-5z"/>
        <path class="i-d" d="M5 26c4-1 7 2 12 1M31 22c4 2 8 0 12 1" fill="none" stroke-width="1.6" stroke="rgba(0,0,0,.25)"/>
        <path class="i-r" d="M24 8c-5 0-8.5 3.6-8.5 8.3 0 5.6 8.5 14.2 8.5 14.2s8.5-8.6 8.5-14.2C32.5 11.6 29 8 24 8z"/><circle class="i-w" cx="24" cy="16.4" r="3.4"/>`,
};

// Farbe aufhellen/abdunkeln (#rrggbb, f > 0 heller, f < 0 dunkler)
function shade(hex, f) {
    const m = /^#?([0-9a-f]{6})$/i.exec(hex || '');
    if (!m) return hex;
    const n = parseInt(m[1], 16);
    const ch = s => { const c = (n >> s) & 255; return Math.round(f >= 0 ? c + (255 - c) * f : c * (1 + f)); };
    return '#' + [16, 8, 0].map(s => ch(s).toString(16).padStart(2, '0')).join('');
}

// Kachel für ein Programm; size: 'desk' | 'dock' | 'menu' | 'bar'
function appIcon(app, size = 'dock') {
    const c = app.color || '#3d5a80';
    const vars = `--c:${c};--l:${shade(c, 0.32)};--d:${shade(c, -0.45)}`;
    const svg = APP_ICONS[app.id];
    const glyph = svg
        ? `<svg viewBox="0 0 48 48" aria-hidden="true">${svg}</svg>`
        : `<i class="${app.icon}"></i>`;
    return `<span class="ai ai-${size}" style="${vars}">${glyph}<b class="ai-shine"></b></span>`;
}
