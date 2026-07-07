const panel = document.getElementById('panel');
const titleEl = document.getElementById('title');
const listEl = document.getElementById('list');

let closeTimer = null;

function hidePanel() {
    panel.classList.add('hidden');
    panel.classList.remove('login');
    listEl.innerHTML = '';
    titleEl.textContent = '';
    if (closeTimer) {
        clearTimeout(closeTimer);
        closeTimer = null;
    }
}

function appendLines(item, lines) {
    for (let i = 0; i < lines.length; i++) {
        const line = document.createElement('div');
        line.className = 'item-line';
        const text = lines[i] || '';
        const splitAt = text.indexOf(': ');
        if (splitAt > 0) {
            line.innerHTML = `<b>${text.slice(0, splitAt + 1)}</b> ${text.slice(splitAt + 2)}`;
        } else {
            line.textContent = text;
        }
        item.appendChild(line);
    }
}

function showPanel(data) {
    hidePanel();

    titleEl.textContent = data.title || 'Informacoes';
    listEl.innerHTML = '';

    if (data.panelType === 'login') {
        panel.classList.add('login');
    }

    const entries = data.entries || [];
    for (let i = 0; i < entries.length; i++) {
        const entry = entries[i];

        if (entry.separator) {
            const section = document.createElement('div');
            section.className = 'section';
            section.textContent = entry.title || '';
            listEl.appendChild(section);
            continue;
        }

        const item = document.createElement('div');
        item.className = 'item';
        if (entry.session) item.classList.add('session');
        if (entry.footer) item.classList.add('footer');

        const title = document.createElement('div');
        title.className = 'item-title';
        title.textContent = entry.title || '-';
        item.appendChild(title);

        if (Array.isArray(entry.lines) && entry.lines.length > 0) {
            appendLines(item, entry.lines);
        } else if (entry.subtitle && entry.subtitle !== '') {
            const sub = document.createElement('div');
            sub.className = 'item-sub';
            sub.textContent = entry.subtitle;
            item.appendChild(sub);
        }

        listEl.appendChild(item);
    }

    panel.classList.remove('hidden');

    const ms = Number(data.autoCloseMs) || 10000;
    closeTimer = setTimeout(hidePanel, ms);
}

window.addEventListener('message', (event) => {
    const data = event.data;
    if (!data || !data.action) return;

    if (data.action === 'open') {
        showPanel(data);
    }

    if (data.action === 'close') {
        hidePanel();
    }
});
