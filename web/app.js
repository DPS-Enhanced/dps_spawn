// dps_spawn screen. The game sends 'welcome', 'open' and 'close'; this page sends back 'look'
// (which card you are on) and 'spawn' (which one you picked).

const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'dps_spawn';

const TAGS = { continue: 'Continue', job: 'Job', public: 'Public', home: 'Home' };

const welcome = document.getElementById('welcome');
const picker = document.getElementById('picker');
const cards = document.getElementById('cards');

let spawns = [];
let selected = 0;
let chosen = false;

function send(name, data) {
    return fetch(`https://${resource}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data),
    }).catch(() => {});
}

// The colours are set in style.css, from version 2 of the DPS look, the same values the HUD
// uses. The theme the game sends from dps_lib still holds version 1's colours, so it is not
// applied here. When dps_lib carries version 2, this screen can take its colours from it again.

function select(index, tellGame) {
    if (!spawns.length || chosen) return;
    selected = (index + spawns.length) % spawns.length;

    [...cards.children].forEach((card, i) => card.classList.toggle('selected', i === selected));
    cards.children[selected].scrollIntoView({ block: 'nearest' });

    if (tellGame) send('look', { index: selected });
}

function choose() {
    if (!spawns.length || chosen) return;
    chosen = true;
    send('spawn', { index: selected });
}

function render() {
    cards.replaceChildren();

    spawns.forEach((spawn, index) => {
        const card = document.createElement('li');
        card.className = `card kind-${spawn.kind}`;

        const tag = document.createElement('span');
        tag.className = 'tag';
        tag.textContent = TAGS[spawn.kind] || 'Spawn';

        const text = document.createElement('div');
        const label = document.createElement('div');
        label.className = 'label';
        label.textContent = spawn.label;
        text.append(label);

        if (spawn.detail) {
            const detail = document.createElement('div');
            detail.className = 'detail';
            detail.textContent = spawn.detail;
            text.append(detail);
        }

        card.append(tag, text);
        // One click looks, a second click on the same card starts there.
        card.addEventListener('click', () => (index === selected ? choose() : select(index, true)));
        cards.append(card);
    });
}

window.addEventListener('message', ({ data }) => {
    if (data.action === 'welcome') {
        document.getElementById('welcome-name').textContent = data.serverName || '';
        document.getElementById('welcome-player').textContent = data.firstName ? `Good to have you, ${data.firstName}.` : '';
        welcome.hidden = false;
    } else if (data.action === 'open') {
        spawns = data.spawns || [];
        chosen = false;
        document.getElementById('server-name').textContent = data.serverName || '';
        render();
        welcome.hidden = true;
        picker.hidden = false;
        select(0, false);
    } else if (data.action === 'close') {
        picker.hidden = true;
        welcome.hidden = true;
        spawns = [];
    }
});

// ---------- The character screen ----------
// The game sends 'chars' with the list. This page sends back 'charLook' (which card you are
// on), 'charPlay', 'charNew' and 'charDelete'. A character is { name, job, line, photo }.
// An empty slot is { empty: true }.

const chars = document.getElementById('chars');
const charCards = document.getElementById('char-cards');

let people = [];
let person = 0;
let picked = false;
let canDelete = false;

// A photo is only ever one the game made, or one packed into the message. Never a web address.
function safePhoto(photo) {
    return typeof photo === 'string' && /^(https:\/\/nui-img\/[\w\-/.]+(\?t=\d+)?|data:image\/(png|jpeg|webp);base64,[\w\-/+=.]+)$/.test(photo) ? photo : null;
}

// Is there anything to see? A blank photo is see-through, or one flat colour from side to side.
function isBlank(pixels) {
    let seen = 0, sum = 0, squares = 0;
    for (let i = 0; i < pixels.length; i += 4) {
        if (pixels[i + 3] < 16) continue;
        const light = 0.299 * pixels[i] + 0.587 * pixels[i + 1] + 0.114 * pixels[i + 2];
        seen += 1;
        sum += light;
        squares += light * light;
    }
    if (seen < pixels.length / 4 / 20) return true;
    const mean = sum / seen;
    return Math.sqrt(Math.max(0, squares / seen - mean * mean)) < 4;
}

// The game asks if a photo it made is any good. The answer carries a copy, so the card no longer
// needs the game to hold on to the photo.
function checkPhoto(id, url) {
    const src = safePhoto(url);
    if (!src) return send('photoChecked', { id, result: 'missing' });

    const image = new Image();
    image.crossOrigin = 'anonymous';
    image.onerror = () => send('photoChecked', { id, result: 'missing' });
    image.onload = () => {
        if (!image.naturalWidth) return send('photoChecked', { id, result: 'missing' });
        try {
            const canvas = document.createElement('canvas');
            canvas.width = image.naturalWidth;
            canvas.height = image.naturalHeight;
            const pen = canvas.getContext('2d');
            pen.drawImage(image, 0, 0);
            if (isBlank(pen.getImageData(0, 0, canvas.width, canvas.height).data)) return send('photoChecked', { id, result: 'blank' });
            return send('photoChecked', { id, result: 'good', copy: canvas.toDataURL('image/png') });
        } catch {
            return send('photoChecked', { id, result: 'unread' });
        }
    };
    image.src = src;
}

window.addEventListener('message', ({ data }) => {
    if (data.action === 'photoCheck') checkPhoto(data.id, data.url);
});

function lookAt(index, tellGame) {
    if (!people.length || picked) return;
    person = (index + people.length) % people.length;

    [...charCards.children].forEach((card, i) => card.classList.toggle('selected', i === person));
    charCards.children[person].scrollIntoView({ block: 'nearest' });

    const empty = !!people[person].empty;
    document.getElementById('chars-go').textContent = empty ? 'Create' : 'Play';
    document.getElementById('chars-delete-hint').hidden = empty || !canDelete;

    if (tellGame) send('charLook', { index: person });
}

function go() {
    if (!people.length || picked) return;
    picked = true;
    send(people[person].empty ? 'charNew' : 'charPlay', { index: person });
}

function renderPeople() {
    charCards.replaceChildren();

    people.forEach((one, index) => {
        const card = document.createElement('li');
        card.className = one.empty ? 'card kind-new' : 'card';

        const photo = document.createElement('span');
        photo.className = 'photo';
        const src = one.empty ? null : safePhoto(one.photo);
        if (one.empty) photo.textContent = '+';
        else if (src) photo.style.backgroundImage = `url("${src}")`;
        else photo.classList.add('none');

        const who = document.createElement('div');
        who.className = 'who';
        const label = document.createElement('div');
        label.className = 'label';
        label.textContent = one.empty ? 'Empty slot' : one.name;
        who.append(label);

        if (one.empty || one.line) {
            const detail = document.createElement('div');
            detail.className = 'detail';
            detail.textContent = one.empty ? 'Create a new character' : one.line;
            who.append(detail);
        }

        card.append(photo, who);

        if (!one.empty && one.job) {
            const tag = document.createElement('span');
            tag.className = 'tag';
            tag.textContent = one.job;
            who.append(tag);
        }

        card.addEventListener('click', () => (index === person ? go() : lookAt(index, true)));
        charCards.append(card);
    });
}

window.addEventListener('message', ({ data }) => {
    if (data.action === 'chars') {
        people = Array.isArray(data.characters) ? data.characters : [];
        picked = false;
        canDelete = !!data.canDelete;
        document.getElementById('chars-server-name').textContent = data.serverName || '';
        renderPeople();
        chars.hidden = false;
        lookAt(0, false);
    } else if (data.action === 'charsClose') {
        chars.hidden = true;
        people = [];
    }
});

window.addEventListener('keydown', (event) => {
    if (chars.hidden) return;

    if (event.key === 'ArrowUp' || event.key === 'w') lookAt(person - 1, true);
    else if (event.key === 'ArrowDown' || event.key === 's') lookAt(person + 1, true);
    else if (event.key === 'Enter') go();
    else if (event.key === 'Delete' && canDelete && !picked && people[person] && !people[person].empty) send('charDelete', { index: person });
    else return;

    event.preventDefault();
});

// In a browser only, never in game: "#show=chars" on the address opens the character screen
// with made-up people, so a browser with no window can take a picture of it.
if (typeof GetParentResourceName !== 'function' && window.location.hash === '#show=chars') {
    document.body.style.background = 'linear-gradient(180deg, #5d7fa8 0%, #c4a68c 58%, #46454b 60%, #2f2f35 100%)';
    window.postMessage({
        action: 'chars',
        serverName: 'Del Perro Sands',
        canDelete: true,
        characters: [
            { name: 'Marcus Vale', job: 'LSPD', line: 'Sergeant · Born 12 Apr 1990' },
            { name: 'Dana Reyes', job: 'EMS', line: 'Paramedic · Born 3 Sep 1996' },
            { name: 'Tommy Okafor', job: 'Civilian', line: 'Born 21 Jan 2001' },
            { empty: true },
        ],
    }, '*');
}

// The same for the spawn picker: "#show=picker". In a browser only, never in game.
if (typeof GetParentResourceName !== 'function' && window.location.hash === '#show=picker') {
    document.body.style.background = 'linear-gradient(180deg, #5d7fa8 0%, #c4a68c 58%, #46454b 60%, #2f2f35 100%)';
    window.postMessage({
        action: 'open',
        serverName: 'Del Perro Sands',
        spawns: [
            { kind: 'continue', label: 'Continue', detail: 'Where you left off' },
            { kind: 'job', label: 'Mission Row Police Station', detail: 'Police' },
            { kind: 'public', label: 'Legion Square', detail: 'City centre' },
            { kind: 'public', label: 'Paleto Bay', detail: 'North county' },
            { kind: 'home', label: '12 Grove Street', detail: 'Your property' },
        ],
    }, '*');
}

window.addEventListener('keydown', (event) => {
    if (picker.hidden) return;

    if (event.key === 'ArrowUp' || event.key === 'w') select(selected - 1, true);
    else if (event.key === 'ArrowDown' || event.key === 's') select(selected + 1, true);
    else if (event.key === 'Enter') choose();
    else return;

    event.preventDefault();
});

// ---------- The information screen ----------
// The game sends 'info' with a line (and sometimes a name) when it goes dark, and 'infoClose'
// when there is something to see again. After 15 seconds a second line says it is still working.

const info = document.getElementById('info');
const infoSlow = document.getElementById('info-slow');
const INFO_SLOW_MS = 15000;
let infoTimer = null;

window.addEventListener('message', ({ data }) => {
    if (data.action === 'info') {
        document.getElementById('info-server').textContent = data.serverName || '';
        document.getElementById('info-line').textContent = data.line || '';
        document.getElementById('info-name').textContent = data.name || '';
        infoSlow.textContent = data.slow || '';
        if (info.hidden) {
            infoSlow.hidden = true;
            clearTimeout(infoTimer);
            infoTimer = setTimeout(() => { infoSlow.hidden = false; }, INFO_SLOW_MS);
        }
        info.hidden = false;
    } else if (data.action === 'infoClose') {
        clearTimeout(infoTimer);
        info.hidden = true;
    }
});
