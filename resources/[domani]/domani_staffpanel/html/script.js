let panelData = null;
let calls = [];
let groups = [];
let activeTab = 'dashboard';
let dashboard = { stats: {}, jobs: [], gangs: [], peakTimeline: [], orgRanking: { jobs: [], gangs: [] } };
let dashRankView = 'jobs';
let selectedGroupKey = 'staff:administration';
let retention = { stats: {}, players: [] };
let economy = { stats: {}, players: [], organizations: [] };
let economyView = 'players';
let itemCategories = [];
let selectedItemCategoryKey = null;
let selectedItem = null;
let vehicleCategories = [];
let selectedVehicleCategoryKey = null;
let vehiclesRequested = false;
let management = { stats: {}, staff: [] };
let selectedStaffDetail = null;

const app = document.getElementById('app');
const panel = document.getElementById('panel');
const requestModal = document.getElementById('requestModal');
const reviewModal = document.getElementById('reviewModal');
const callsBody = document.getElementById('callsBody');
const searchCall = document.getElementById('searchCall');
const searchGroup = document.getElementById('searchGroup');
const searchMember = document.getElementById('searchMember');
const groupsList = document.getElementById('groupsList');
const membersBody = document.getElementById('membersBody');
const searchRetention = document.getElementById('searchRetention');
const retentionBody = document.getElementById('retentionBody');
const economyBody = document.getElementById('economyBody');
const itemsNav = document.getElementById('itemsNav');
const retentionNav = document.getElementById('retentionNav');
const economyNav = document.getElementById('economyNav');
const itemsCategoryList = document.getElementById('itemsCategoryList');
const itemsGrid = document.getElementById('itemsGrid');
const searchItemCategory = document.getElementById('searchItemCategory');
const vehiclesCategoryList = document.getElementById('vehiclesCategoryList');
const vehiclesGrid = document.getElementById('vehiclesGrid');
const searchVehicleCategory = document.getElementById('searchVehicleCategory');
const searchVehicle = document.getElementById('searchVehicle');
const searchEconomy = document.getElementById('searchEconomy');
const economyPlayersBtn = document.getElementById('economyPlayersBtn');
const economyOrgsBtn = document.getElementById('economyOrgsBtn');
const economyPlayersTable = document.getElementById('economyPlayersTable');
const economyOrgsTable = document.getElementById('economyOrgsTable');
const economyOrgsBody = document.getElementById('economyOrgsBody');
const searchItem = document.getElementById('searchItem');
const itemModal = document.getElementById('itemModal');
const inventoryModal = document.getElementById('inventoryModal');
const managementNav = document.getElementById('managementNav');
const searchManagement = document.getElementById('searchManagement');
const managementBody = document.getElementById('managementBody');
const staffDetailModal = document.getElementById('staffDetailModal');

function nui(name, data = {}) {
    return fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    });
}

function show(el) { el.classList.remove('hidden'); }
function hide(el) { el.classList.add('hidden'); }

function closeAll() {
    hide(app);
    hide(panel);
    hide(requestModal);
    hide(reviewModal);
    hide(itemModal);
    hide(inventoryModal);
    if (staffDetailModal) hide(staffDetailModal);
    nui('close');
}

function updateItemAmountLimit(staff) {
    const input = document.getElementById('itemAmount');
    if (!input) return;

    if (staff && staff.unlimitedItems) {
        input.removeAttribute('max');
        return;
    }

    input.max = String(staff?.itemMaxAmount || 500);
}

function formatRelativeTime(timestamp) {
    const ts = Number(timestamp || 0);
    if (!ts) return '-';
    const secs = Math.max(0, Math.floor(Date.now() / 1000) - ts);
    if (secs < 60) return `há ${secs}s`;
    if (secs < 3600) return `há ${Math.floor(secs / 60)}min`;
    if (secs < 86400) return `há ${Math.floor(secs / 3600)}h`;
    return `há ${Math.floor(secs / 86400)}d`;
}

function updateNavAccess(staff) {
    const rules = {
        retention: !!(staff && staff.canRetention),
        items: !!(staff && staff.canItems),
        vehicles: !!(staff && staff.canVehicles),
        economy: !!(staff && staff.canEconomy),
        management: !!(staff && staff.canManagement),
    };

    Object.entries(rules).forEach(([tab, allowed]) => {
        const btn = document.querySelector(`.nav[data-tab="${tab}"]`);
        if (!btn) return;
        btn.classList.toggle('nav-locked', !allowed);
        btn.title = allowed ? '' : 'Sem permissão para esta aba';
    });

    updateItemAmountLimit(staff);
}

function canAccessTab(tab) {
    const staff = panelData && panelData.staff;
    if (!staff) return tab === 'dashboard' || tab === 'calls' || tab === 'groups';
    if (tab === 'retention') return !!staff.canRetention;
    if (tab === 'items') return !!staff.canItems;
    if (tab === 'vehicles') return !!staff.canVehicles;
    if (tab === 'economy') return !!staff.canEconomy;
    if (tab === 'management') return !!staff.canManagement;
    return true;
}

function setTab(tab) {
    if (!canAccessTab(tab)) {
        return;
    }

    activeTab = tab;

    document.querySelectorAll('.nav[data-tab]').forEach(btn => {
        btn.classList.toggle('active', btn.dataset.tab === tab);
    });

    document.getElementById('dashboardTab').classList.toggle('hidden', tab !== 'dashboard');
    document.getElementById('callsTab').classList.toggle('hidden', tab !== 'calls');
    document.getElementById('groupsTab').classList.toggle('hidden', tab !== 'groups');
    document.getElementById('retentionTab').classList.toggle('hidden', tab !== 'retention');
    document.getElementById('itemsTab').classList.toggle('hidden', tab !== 'items');
    document.getElementById('vehiclesTab').classList.toggle('hidden', tab !== 'vehicles');
    document.getElementById('economyTab').classList.toggle('hidden', tab !== 'economy');
    document.getElementById('managementTab').classList.toggle('hidden', tab !== 'management');

    if (tab === 'dashboard') {
        document.getElementById('pageTitle').innerText = 'Dashboard';
        document.getElementById('pageSubtitle').innerText = 'Visão geral da cidade em tempo real.';
        renderDashboard();
    }

    if (tab === 'calls') {
        document.getElementById('pageTitle').innerText = 'Chamados Staff';
        document.getElementById('pageSubtitle').innerText = 'Atendimento, aceite, finalização e avaliação.';
        renderCalls();
    }

    if (tab === 'groups') {
        document.getElementById('pageTitle').innerText = 'Grupos';
        document.getElementById('pageSubtitle').innerText = 'Membros online, cargos, horas, TP, SPEC e Discord.';
        renderGroups();
    }

    if (tab === 'retention') {
        document.getElementById('pageTitle').innerText = 'Retenção';
        document.getElementById('pageSubtitle').innerText = 'Análise de players recentes e engajamento.';
        renderRetention();
    }

    if (tab === 'economy') {
        document.getElementById('pageTitle').innerText = 'Radar Econômico';
        document.getElementById('pageSubtitle').innerText = 'Patrimônio, rankings e distribuição financeira.';
        renderEconomy();
    }

    if (tab === 'items') {
        document.getElementById('pageTitle').innerText = 'Items';
        document.getElementById('pageSubtitle').innerText = 'Distribuição de items e gestão de inventário.';
        renderItems();
    }

    if (tab === 'vehicles') {
        document.getElementById('pageTitle').innerText = 'Carros';
        document.getElementById('pageSubtitle').innerText = 'Spawne qualquer veículo da cidade, separado por categoria.';
        if (!vehiclesRequested) {
            vehiclesRequested = true;
            nui('requestVehicles');
        }
        renderVehicles();
    }

    if (tab === 'management') {
        document.getElementById('pageTitle').innerText = 'Gestão Staff';
        document.getElementById('pageSubtitle').innerText = 'Desempenho operacional e histórico da equipe.';
        renderManagement();
    }
}

function setStaffAvatarFallback(name) {
    const fallback = document.getElementById('staffAvatarFallback');
    if (!fallback) return;
    const initial = String(name || 'S').trim().charAt(0).toUpperCase() || 'S';
    fallback.innerText = initial;
}

function setStaffMugshot(src) {
    const img = document.getElementById('staffAvatarImg');
    const fallback = document.getElementById('staffAvatarFallback');
    if (!img) return;

    if (src) {
        img.onload = () => {
            img.classList.remove('hidden');
            if (fallback) fallback.classList.add('hidden');
        };
        img.onerror = () => {
            img.classList.add('hidden');
            if (fallback) fallback.classList.remove('hidden');
        };
        img.src = src;
        return;
    }

    img.removeAttribute('src');
    img.classList.add('hidden');
    if (fallback) fallback.classList.remove('hidden');
}

function renderStaffCard(staff) {
    const name = (staff && staff.name) ? staff.name : '—';
    const role = (staff && staff.label) ? staff.label : '—';

    document.getElementById('staffName').innerText = name;
    document.getElementById('staffRole').innerText = role;
    setStaffAvatarFallback(name);
}

function renderPanel() {
    if (!panelData) return;

    renderStaffCard(panelData.staff);
    document.getElementById('openCalls').innerText = panelData.stats.openCalls || 0;
    document.getElementById('acceptedCalls').innerText = panelData.stats.acceptedCalls || 0;
    document.getElementById('onlineStaff').innerText = panelData.stats.onlineStaff || 0;

    if (!selectedGroupKey || !groups.some(g => g.key === selectedGroupKey)) {
        const adminGroup = groups.find(g => g.key === 'staff:administration' || g.kind === 'staff');
        selectedGroupKey = adminGroup ? adminGroup.key : (groups[0] && groups[0].key);
    }

    if (activeTab === 'dashboard') renderDashboard();
    if (activeTab === 'calls') renderCalls();
    if (activeTab === 'groups') renderGroups();
    if (activeTab === 'retention') renderRetention();
    if (activeTab === 'economy') renderEconomy();
    if (activeTab === 'items') renderItems();
    if (activeTab === 'vehicles') renderVehicles();
    if (activeTab === 'management') renderManagement();
}

function renderCalls() {
    const term = (searchCall.value || '').toLowerCase();
    callsBody.innerHTML = '';

    const filtered = calls.filter(c => {
        const hay = `${c.id} ${c.requester_id} ${c.requester_name} ${c.message} ${c.status} ${c.staff_name || ''}`.toLowerCase();
        return hay.includes(term);
    });

    if (filtered.length === 0) {
        callsBody.innerHTML = `<tr><td colspan="7" class="empty-cell">Nenhum chamado ativo.</td></tr>`;
        return;
    }

    filtered.forEach(call => {
        const tr = document.createElement('tr');
        const statusClass = call.status === 'open' ? 'status-open' : 'status-accepted';
        const statusLabel = call.status === 'open' ? 'Aberto' : 'Em atendimento';

        let actions = '';
        if (call.status === 'open') {
            actions += `<button class="small-btn accept" onclick="acceptCall(${call.id})">Aceitar</button>`;
        } else {
            actions += `<button class="small-btn finish" onclick="finishCall(${call.id})">Finalizar</button>`;
        }

        actions += `<button class="small-btn" onclick="tpCall(${call.id})">TP</button>`;
        if (panelData && panelData.staff && panelData.staff.canSpec) {
            actions += `<button class="small-btn spec" onclick="specCall(${call.requester_id})">SPEC</button>`;
        }

        tr.innerHTML = `
            <td>#${call.id}</td>
            <td>${call.requester_id}</td>
            <td>${escapeHtml(call.requester_name || '-')}</td>
            <td class="message-cell" title="${escapeHtml(call.message || '')}">${escapeHtml(call.message || '')}</td>
            <td class="${statusClass}">${statusLabel}</td>
            <td>${escapeHtml(call.staff_name || '-')}</td>
            <td>${actions}</td>
        `;

        callsBody.appendChild(tr);
    });
}

function renderGroups() {
    const term = (searchGroup.value || '').toLowerCase();
    groupsList.innerHTML = '';

    const visibleGroups = groups.filter(g => `${g.label} ${g.kind}`.toLowerCase().includes(term));

    if (visibleGroups.length === 0) {
        groupsList.innerHTML = `<div class="empty-list">Nenhum grupo encontrado.</div>`;
    }

    visibleGroups.forEach(group => {
        const item = document.createElement('button');
        item.className = 'group-item' + (group.key === selectedGroupKey ? ' active' : '');
        item.innerHTML = `<span>${escapeHtml(group.label)}</span><strong>${group.online || 0}</strong>`;
        item.onclick = () => {
            selectedGroupKey = group.key;
            renderGroups();
        };
        groupsList.appendChild(item);
    });

    const selected = groups.find(g => g.key === selectedGroupKey) || groups[0];
    if (!selected) {
        membersBody.innerHTML = `<tr><td colspan="5" class="empty-cell">Nenhum grupo carregado.</td></tr>`;
        return;
    }

    selectedGroupKey = selected.key;
    document.getElementById('selectedGroupTitle').innerText = selected.label;
    document.getElementById('selectedGroupSubtitle').innerText = selected.kind === 'staff'
        ? `${selected.online || 0} staff online · ordenados por cargo`
        : `${selected.online || 0} online · líderes e chefes no topo`;

    const memberTerm = (searchMember.value || '').toLowerCase();
    const members = (selected.members || []).filter(m => {
        const hay = `${m.citizenid || ''} ${m.id || ''} ${m.name || ''} ${m.rank || ''} ${m.gradeLevel || ''} ${m.hoursShort || m.hours || ''} ${m.discord || ''} ${m.country || ''}`.toLowerCase();
        return hay.includes(memberTerm);
    });

    membersBody.innerHTML = '';

    if (members.length === 0) {
        const emptyMsg = selected.kind === 'staff'
            ? 'Nenhum staff online no momento.'
            : 'Nenhum membro online neste grupo.';
        membersBody.innerHTML = `<tr><td colspan="5" class="empty-cell">${emptyMsg}</td></tr>`;
        return;
    }

    members.forEach(member => {
        const tr = document.createElement('tr');
        const discord = member.discord && member.discord !== '-' ? member.discord : '';
        const canSpec = panelData && panelData.staff && panelData.staff.canSpec;
        const sessionId = member.source || member.id;
        const gradeLevel = member.gradeLevel ?? member.level ?? 0;
        const displayName = member.name || '-';

        tr.innerHTML = `
            <td class="col-country"><span class="country-flag" title="${escapeHtml(member.country || 'XX')}">${countryFlag(member.country)}</span></td>
            <td class="col-id">${escapeHtml(member.citizenid || '-')}</td>
            <td class="col-name"><span class="rank-prefix">${escapeHtml(String(gradeLevel))}</span><span class="rank-sep">|</span><span class="member-name">${escapeHtml(displayName)}</span></td>
            <td class="col-hours">${escapeHtml(member.hoursShort || member.hours || '0m')}</td>
        `;

        const tdActions = document.createElement('td');
        tdActions.className = 'col-actions group-actions-cell';

        tdActions.appendChild(createGroupActionButton('tp', 'Teleportar até o jogador', 'TP', () => groupTp(sessionId)));

        tdActions.appendChild(createGroupActionButton('copy-id', 'Copiar CitizenID', 'ID', () => copyCitizenId(member.citizenid)));

        if (discord) {
            tdActions.appendChild(createGroupActionButton('copy-discord', 'Copiar Discord ID', 'DC', () => copyDiscordId(discord)));
        }

        if (canSpec) {
            tdActions.appendChild(createGroupActionButton('spec', 'Espectar jogador', '👁', () => groupSpec(sessionId)));
        }

        tr.appendChild(tdActions);
        membersBody.appendChild(tr);
    });
}


function renderRetention() {
    if (!panelData || !panelData.staff || !panelData.staff.canRetention) {
        retentionBody.innerHTML = `<tr><td colspan="9" class="empty-cell">Sem permissão para visualizar esta seção.</td></tr>`;
        return;
    }

    if (!retention) retention = { stats: {}, players: [] };

    const stats = retention.stats || {};
    const players = retention.players || [];

    document.getElementById('retOnlineTotal').innerText = `${stats.onlinePlayers || 0} / ${stats.totalPlayers || 0}`;
    document.getElementById('retOnlinePercent').innerText = `${stats.onlinePercent || 0}% online`;
    document.getElementById('retRetentionPercent').innerText = `${stats.retentionPercent || 0}%`;
    document.getElementById('retRetainedCount').innerText = `${stats.retainedPlayers || 0} players com 10h+`;
    document.getElementById('retUnder10h').innerText = stats.under10h || 0;
    document.getElementById('retHiredInfo').innerText = `${stats.hiredUnder10h || 0} contratados | ${stats.withoutJobUnder10h || 0} sem emprego`;

    const term = (searchRetention.value || '').toLowerCase();
    retentionBody.innerHTML = '';

    const filtered = players.filter(p => {
        const hay = `${p.id} ${p.name} ${p.discord} ${p.org} ${p.rank} ${p.risk} ${p.hours} ${p.lastLogin}`.toLowerCase();
        return hay.includes(term);
    });

    if (filtered.length === 0) {
        retentionBody.innerHTML = `<tr><td colspan="9" class="empty-cell">Nenhum player recente abaixo de 10h encontrado.</td></tr>`;
        return;
    }

    filtered.forEach(player => {
        const tr = document.createElement('tr');
        const hiredLabel = player.hired ? '<span class="pill good">Sim</span>' : '<span class="pill bad">Não</span>';
        const riskClass = player.risk === 'alto' ? 'risk-high' : (player.risk === 'medio' ? 'risk-mid' : 'risk-low');
        const logs = (player.lastLogins || []).map((log, idx) => {
            return `#${idx + 1} ${escapeHtml(formatDateTime(log.login))} (${escapeHtml(log.duration || '0m')})`;
        }).join('<br>');

        const discord = player.discord && player.discord !== '-' ? player.discord : '-';

        tr.innerHTML = `
            <td>${player.id || '-'}</td>
            <td>${escapeHtml(player.name || '-')}</td>
            <td>${escapeHtml(player.hours || '0m')}</td>
            <td>${escapeHtml(player.lastLogin || '-')}</td>
            <td>${hiredLabel}</td>
            <td>${escapeHtml(player.org || '-')}<br><small>${escapeHtml(player.rank || '-')}</small></td>
            <td></td>
            <td><span class="risk ${riskClass}">${escapeHtml(player.risk || 'baixo')}</span></td>
            <td class="logs-cell">${logs || '-'}</td>
        `;

        appendDiscordCell(tr.children[6], discord);
        retentionBody.appendChild(tr);
    });
}


function renderDashboardOrgList(containerId, items, emptyText) {
    const container = document.getElementById(containerId);
    if (!container) return;
    container.innerHTML = '';

    const list = items || [];
    if (!list.length) {
        container.innerHTML = `<div class="empty-cell">${emptyText}</div>`;
        return;
    }

    const maxOnline = Math.max(...list.map(i => Number(i.online || 0)), 1);

    list.slice(0, 12).forEach(item => {
        const online = Number(item.online || 0);
        const total = Number(item.total || 0);
        const pct = Math.max(4, Math.round((online / maxOnline) * 100));
        const row = document.createElement('div');
        row.className = 'dash-org-item';
        row.innerHTML = `
            <span>${escapeHtml(item.label || item.key || '-')}</span>
            <span class="dash-org-count">${online} online</span>
            <small>${total > 0 ? `${total} cadastrados` : 'Sem total DB'}</small>
            <div class="dash-org-bar"><i style="width:${pct}%"></i></div>
        `;
        container.appendChild(row);
    });
}

function drawPeakChart(timeline) {
    const svg = document.getElementById('dashPeakChart');
    if (!svg) return;

    const points = (timeline && timeline.length ? timeline : [{ value: 0 }]).map(p => ({
        value: Number(p.value || 0)
    }));

    const width = 800;
    const height = 220;
    const padX = 20;
    const padY = 24;
    const maxVal = Math.max(...points.map(p => p.value), 1);
    const step = points.length > 1 ? (width - padX * 2) / (points.length - 1) : 0;

    const coords = points.map((p, i) => {
        const x = padX + step * i;
        const y = height - padY - ((p.value / maxVal) * (height - padY * 2));
        return { x, y, value: p.value };
    });

    const line = coords.map((c, i) => `${i === 0 ? 'M' : 'L'} ${c.x.toFixed(1)} ${c.y.toFixed(1)}`).join(' ');
    const area = `${line} L ${coords[coords.length - 1].x.toFixed(1)} ${height - padY} L ${coords[0].x.toFixed(1)} ${height - padY} Z`;
    const dots = coords.map(c => `<circle class="chart-dot" cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="3.5" />`).join('');

    svg.innerHTML = `
        <defs>
            <linearGradient id="peakGradient" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stop-color="#52525b" stop-opacity="0.35" />
                <stop offset="100%" stop-color="#52525b" stop-opacity="0" />
            </linearGradient>
        </defs>
        <path class="chart-area" d="${area}" />
        <path class="chart-line" d="${line}" style="fill:none;stroke:#a1a1aa;stroke-width:1.5" />
        ${dots}
    `;
}

function renderDashboardRanking() {
    const container = document.getElementById('dashOrgRanking');
    if (!container) return;
    container.innerHTML = '';

    const list = dashRankView === 'gangs'
        ? (dashboard.orgRanking && dashboard.orgRanking.gangs) || []
        : (dashboard.orgRanking && dashboard.orgRanking.jobs) || [];

    if (!list.length) {
        container.innerHTML = '<div class="empty-cell">Sem histórico suficiente ainda. O ranking aparece após alguns snapshots.</div>';
        return;
    }

    list.slice(0, 10).forEach((item, index) => {
        const row = document.createElement('div');
        row.className = 'dash-rank-item';
        row.innerHTML = `
            <span class="dash-rank-pos">#${index + 1}</span>
            <span class="dash-rank-name">${escapeHtml(item.label || item.key || '-')}</span>
            <span class="dash-rank-avg">${Number(item.avgDailyOnline || 0).toFixed(1)} méd.</span>
            <span class="dash-rank-peak">pico ${item.peakOnline || 0}</span>
        `;
        container.appendChild(row);
    });
}

function renderDashboard() {
    if (!dashboard || !dashboard.stats) dashboard = { stats: {}, jobs: [], gangs: [], peakTimeline: [], orgRanking: { jobs: [], gangs: [] } };
    const s = dashboard.stats;

    const setText = (id, value) => { const el = document.getElementById(id); if (el) el.innerText = value; };

    setText('dashOnlinePlayers', s.onlinePlayers || 0);
    setText('dashTotalPlayers', `de ${s.totalPlayers || 0} registrados`);
    setText('dashActiveJobs', s.activeJobs || 0);
    setText('dashTotalJobs', `de ${s.totalJobs || 0} jobs`);
    setText('dashActiveGangs', s.activeGangs || 0);
    setText('dashTotalGangs', `de ${s.totalGangs || 0} gangs`);
    setText('dashOpenCalls', s.openCalls || 0);
    setText('dashOnlineStaff', `${s.onlineStaff || 0} staff online`);

    setText('dashTotalMoney', formatMoney(s.totalMoney || 0));
    setText('dashTotalCash', formatMoney(s.totalCash || 0));
    setText('dashTotalBank', formatMoney(s.totalBank || 0));
    setText('dashCashPercent', `${s.cashPercent || 0}%`);
    setText('dashBankPercent', `${s.bankPercent || 0}%`);
    setText('dashPeakToday', s.peakToday || 0);
    setText('dashPeakAllTime', s.peakAllTime || 0);

    const donut = document.getElementById('dashEconomyDonut');
    if (donut) donut.style.setProperty('--cash-p', s.cashPercent || 0);

    setText('dashJobsMeta', `${s.activeJobs || 0} ativos`);
    setText('dashGangsMeta', `${s.activeGangs || 0} ativas`);

    renderDashboardOrgList('dashJobsList', dashboard.jobs, 'Nenhum job online.');
    renderDashboardOrgList('dashGangsList', dashboard.gangs, 'Nenhuma gang online.');
    drawPeakChart(dashboard.peakTimeline || []);
    renderDashboardRanking();
}


function formatMoney(value) {
    const number = Number(value || 0);
    return '$' + number.toLocaleString('pt-BR');
}

function formatDateTime(value) {
    if (!value || value === '-') return '-';

    const str = String(value).trim();
    const mysql = str.match(/^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})/);
    if (mysql) {
        return `${mysql[3]}/${mysql[2]}/${mysql[1]} ${mysql[4]}:${mysql[5]}`;
    }

    let number = Number(value);
    if (!number || isNaN(number)) {
        return str;
    }

    if (number < 10000000000) {
        number = number * 1000;
    }

    const date = new Date(number);
    if (isNaN(date.getTime())) {
        return str;
    }

    return date.toLocaleString('pt-BR', {
        day: '2-digit',
        month: '2-digit',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit'
    });
}

function countryFlag(code) {
    if (!code || code === 'XX') return '🌐';
    if (code === 'LOCAL') return '🏠';
    const normalized = String(code).toUpperCase();
    if (normalized.length !== 2) return '🌐';
    const base = 127397;
    return String.fromCodePoint(...normalized.split('').map(ch => base + ch.charCodeAt(0)));
}

function copyTextValue(text, label) {
    const value = String(text || '').trim();
    if (!value || value === '-') return;
    nui('copyText', { text: value, label: label || 'Texto' });
}

function copyCitizenId(citizenid) {
    copyTextValue(citizenid, 'CitizenID');
}

function copyDiscordId(discord) {
    copyTextValue(discord, 'Discord ID');
}

function createGroupActionButton(className, title, label, onClick) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = `group-action-btn ${className}`;
    btn.title = title;
    btn.setAttribute('aria-label', title);
    btn.textContent = label;
    btn.onclick = (event) => {
        event.stopPropagation();
        onClick();
    };
    return btn;
}

function appendDiscordCell(td, discord) {
    td.className = 'discord-cell';
    if (!discord || discord === '-') {
        td.textContent = '-';
        return;
    }

    const idSpan = document.createElement('span');
    idSpan.className = 'discord-id-text selectable-text';
    idSpan.textContent = discord;
    idSpan.title = discord;

    const copyBtn = document.createElement('button');
    copyBtn.type = 'button';
    copyBtn.className = 'small-btn discord copy-icon-btn';
    copyBtn.textContent = '📋';
    copyBtn.title = 'Copiar Discord ID';
    copyBtn.onclick = (event) => {
        event.stopPropagation();
        copyDiscordId(discord);
    };

    td.appendChild(idSpan);
    td.appendChild(copyBtn);
}

function renderEconomy() {
    if (!panelData || !panelData.staff || !panelData.staff.canEconomy) {
        economyBody.innerHTML = `<tr><td colspan="10" class="empty-cell">Sem permissão para visualizar esta seção.</td></tr>`;
        if (economyOrgsBody) economyOrgsBody.innerHTML = `<tr><td colspan="9" class="empty-cell">Sem permissão para visualizar esta seção.</td></tr>`;
        return;
    }

    if (!economy) economy = { stats: {}, players: [], organizations: [] };

    const stats = economy.stats || {};
    const players = economy.players || [];
    const organizations = economy.organizations || [];

    document.getElementById('ecoTotalMoney').innerText = formatMoney(stats.totalMoney || 0);
    document.getElementById('ecoPlayersCount').innerText = `${stats.playersCount || 0} players monitorados`;
    document.getElementById('ecoAverageMoneyBig').innerText = formatMoney(stats.averageMoney || 0);
    document.getElementById('ecoOrganizationsCount').innerText = `${stats.organizationsCount || 0} organizações monitoradas`;
    document.getElementById('ecoDirtyTotal').innerText = formatMoney(stats.dirtyTotal || 0);
    document.getElementById('ecoRichestInfo').innerText = `Maior patrimônio: ${stats.richestName || '-'} (${formatMoney(stats.richestTotal || 0)})`;

    if (economyPlayersBtn) economyPlayersBtn.classList.toggle('active', economyView === 'players');
    if (economyOrgsBtn) economyOrgsBtn.classList.toggle('active', economyView === 'orgs');
    if (economyPlayersTable) economyPlayersTable.classList.toggle('hidden', economyView !== 'players');
    if (economyOrgsTable) economyOrgsTable.classList.toggle('hidden', economyView !== 'orgs');

    const term = (searchEconomy.value || '').toLowerCase();

    economyBody.innerHTML = '';
    if (economyOrgsBody) economyOrgsBody.innerHTML = '';

    const filteredPlayers = players.filter(p => {
        const hay = `${p.position} ${p.id} ${p.name} ${p.organization || ''} ${p.orgRank || ''} ${p.wallet} ${p.bank} ${p.dirty} ${p.total} ${p.lastLogin} ${p.online ? 'online' : 'offline'}`.toLowerCase();
        return hay.includes(term);
    });

    if (filteredPlayers.length === 0) {
        economyBody.innerHTML = `<tr><td colspan="10" class="empty-cell">Nenhum dado econômico encontrado.</td></tr>`;
    } else {
        filteredPlayers.forEach(player => {
            const tr = document.createElement('tr');
            const status = player.online ? '<span class="pill good">Online</span>' : '<span class="pill neutral">Offline</span>';
            const alertClass = player.alert === 'high' ? 'money-high' : (player.alert === 'mid' ? 'money-mid' : 'money-normal');
            const orgText = player.contracted ? `${player.organization || '-'} / ${player.orgRank || '-'}` : 'Desempregado';

            tr.innerHTML = `
                <td>${player.position || '-'}</td>
                <td>${player.id || '-'}</td>
                <td>${escapeHtml(player.name || '-')}</td>
                <td>${escapeHtml(orgText)}</td>
                <td>${formatMoney(player.wallet || 0)}</td>
                <td>${formatMoney(player.bank || 0)}</td>
                <td>${formatMoney(player.dirty || 0)}</td>
                <td><span class="${alertClass}">${formatMoney(player.total || 0)}</span></td>
                <td>${escapeHtml(formatDateTime(player.lastLogin))}</td>
                <td>${status}</td>
            `;

            economyBody.appendChild(tr);
        });
    }

    const filteredOrgs = organizations.filter(org => {
        const hay = `${org.position} ${org.name} ${org.key} ${org.members} ${org.wallet} ${org.bank} ${org.dirty} ${org.total} ${org.average} ${org.richestName}`.toLowerCase();
        return hay.includes(term);
    });

    if (economyOrgsBody) {
        if (filteredOrgs.length === 0) {
            economyOrgsBody.innerHTML = `<tr><td colspan="9" class="empty-cell">Nenhuma organização com patrimônio encontrado.</td></tr>`;
        } else {
            filteredOrgs.forEach(org => {
                const tr = document.createElement('tr');
                tr.innerHTML = `
                    <td>${org.position || '-'}</td>
                    <td>${escapeHtml(org.name || '-')}</td>
                    <td>${org.members || 0}</td>
                    <td>${formatMoney(org.wallet || 0)}</td>
                    <td>${formatMoney(org.bank || 0)}</td>
                    <td>${formatMoney(org.dirty || 0)}</td>
                    <td><span class="money-high">${formatMoney(org.total || 0)}</span></td>
                    <td>${formatMoney(org.average || 0)}</td>
                    <td>${escapeHtml(org.richestName || '-')} ${org.richestId ? `(ID ${org.richestId})` : ''}</td>
                `;
                economyOrgsBody.appendChild(tr);
            });
        }
    }
}


function renderItems() {
    if (!panelData || !panelData.staff || !panelData.staff.canItems) {
        itemsGrid.innerHTML = `<div class="empty-list">Sem permissão para visualizar esta seção.</div>`;
        return;
    }

    if (!selectedItemCategoryKey && itemCategories.length > 0) {
        selectedItemCategoryKey = itemCategories[0].key;
    }

    const catTerm = (searchItemCategory.value || '').toLowerCase();
    itemsCategoryList.innerHTML = '';

    const visibleCategories = itemCategories.filter(c => `${c.label} ${c.key}`.toLowerCase().includes(catTerm));

    if (visibleCategories.length === 0) {
        itemsCategoryList.innerHTML = `<div class="empty-list">Nenhuma categoria encontrada.</div>`;
    }

    visibleCategories.forEach(category => {
        const item = document.createElement('button');
        item.className = 'group-item' + (category.key === selectedItemCategoryKey ? ' active' : '');
        item.innerHTML = `<span>${escapeHtml(category.label)}</span><strong>${(category.items || []).length}</strong>`;
        item.onclick = () => {
            selectedItemCategoryKey = category.key;
            renderItems();
        };
        itemsCategoryList.appendChild(item);
    });

    const selected = itemCategories.find(c => c.key === selectedItemCategoryKey) || itemCategories[0];
    itemsGrid.innerHTML = '';

    if (!selected) {
        document.getElementById('selectedItemCategoryTitle').innerText = 'Items';
        document.getElementById('selectedItemCategorySubtitle').innerText = 'Nenhuma categoria carregada.';
        itemsGrid.innerHTML = `<div class="empty-list">Nenhum item configurado.</div>`;
        return;
    }

    selectedItemCategoryKey = selected.key;
    document.getElementById('selectedItemCategoryTitle').innerText = `${selected.label} (${(selected.items || []).length})`;
    document.getElementById('selectedItemCategorySubtitle').innerText = 'Clique no item e informe o ID do jogador alvo.';

    const itemTerm = (searchItem.value || '').toLowerCase();
    const items = (selected.items || []).filter(i => `${i.label} ${i.item}`.toLowerCase().includes(itemTerm));

    if (items.length === 0) {
        itemsGrid.innerHTML = `<div class="empty-list">Nenhum item encontrado nesta categoria.</div>`;
        return;
    }

    items.forEach(info => {
        const card = document.createElement('button');
        card.className = 'item-card';
        card.innerHTML = `
            <strong>${escapeHtml(info.label || info.item)}</strong>
            <span>${escapeHtml(info.item || '-')}</span>
        `;
        card.onclick = () => openItemModal(info);
        itemsGrid.appendChild(card);
    });
}

function renderVehicles() {
    if (!panelData || !panelData.staff || !panelData.staff.canVehicles) {
        vehiclesGrid.innerHTML = `<div class="empty-list">Sem permissão para visualizar esta seção.</div>`;
        return;
    }

    if (!vehicleCategories.length) {
        vehiclesCategoryList.innerHTML = '';
        vehiclesGrid.innerHTML = `<div class="empty-list">Carregando veículos da cidade...</div>`;
        return;
    }

    if (!selectedVehicleCategoryKey && vehicleCategories.length > 0) {
        selectedVehicleCategoryKey = vehicleCategories[0].key;
    }

    const catTerm = (searchVehicleCategory.value || '').toLowerCase();
    vehiclesCategoryList.innerHTML = '';

    const visibleCategories = vehicleCategories.filter(c => `${c.label} ${c.key}`.toLowerCase().includes(catTerm));

    if (visibleCategories.length === 0) {
        vehiclesCategoryList.innerHTML = `<div class="empty-list">Nenhuma categoria encontrada.</div>`;
    }

    visibleCategories.forEach(category => {
        const item = document.createElement('button');
        item.className = 'group-item' + (category.key === selectedVehicleCategoryKey ? ' active' : '');
        item.innerHTML = `<span>${escapeHtml(category.label)}</span><strong>${(category.items || []).length}</strong>`;
        item.onclick = () => {
            selectedVehicleCategoryKey = category.key;
            renderVehicles();
        };
        vehiclesCategoryList.appendChild(item);
    });

    const selected = vehicleCategories.find(c => c.key === selectedVehicleCategoryKey) || vehicleCategories[0];
    vehiclesGrid.innerHTML = '';

    if (!selected) {
        document.getElementById('selectedVehicleCategoryTitle').innerText = 'Carros';
        document.getElementById('selectedVehicleCategorySubtitle').innerText = 'Nenhuma categoria carregada.';
        vehiclesGrid.innerHTML = `<div class="empty-list">Nenhum veículo disponível.</div>`;
        return;
    }

    selectedVehicleCategoryKey = selected.key;
    document.getElementById('selectedVehicleCategoryTitle').innerText = `${selected.label} (${(selected.items || []).length})`;
    document.getElementById('selectedVehicleCategorySubtitle').innerText = 'Clique no veículo para confirmar o spawn (você entra dentro).';

    const term = (searchVehicle.value || '').toLowerCase();
    const list = (selected.items || []).filter(v => `${v.label} ${v.model}`.toLowerCase().includes(term));

    if (list.length === 0) {
        vehiclesGrid.innerHTML = `<div class="empty-list">Nenhum veículo encontrado nesta categoria.</div>`;
        return;
    }

    list.forEach(info => {
        const card = document.createElement('button');
        card.className = 'item-card vehicle-card';
        const thumb = info.image
            ? `<div class="vehicle-thumb"><img src="${escapeHtml(info.image)}" alt="" loading="lazy" onerror="this.parentElement.classList.add('no-img'); this.remove();" /></div>`
            : `<div class="vehicle-thumb no-img"></div>`;
        card.innerHTML = `
            ${thumb}
            <strong>${escapeHtml(info.label || info.model)}</strong>
            <span>${escapeHtml(info.model || '-')}</span>
        `;
        card.onclick = () => confirmSpawnVehicle(info);
        vehiclesGrid.appendChild(card);
    });
}

function confirmSpawnVehicle(info) {
    if (!info || !info.model) return;
    nui('spawnVehicle', { model: info.model, label: info.label || info.model });
}



function scoreClass(score) {
    if (score === null || score === undefined || score === '-') return 'score-none';
    const n = Number(score || 0);
    if (n < 6) return 'score-bad';
    if (n < 8) return 'score-mid';
    return 'score-good';
}

function statusPill(status) {
    if (status === 'ativo') return '<span class="pill good">Ativo</span>';
    if (status === 'paisana') return '<span class="pill neutral">Paisana</span>';
    return '<span class="pill bad">Offline</span>';
}

function renderManagement() {
    if (!panelData || !panelData.staff || !panelData.staff.canManagement) {
        if (managementBody) managementBody.innerHTML = `<tr><td colspan="10" class="empty-cell">Sem permissão para visualizar esta seção.</td></tr>`;
        return;
    }

    if (!management) management = { stats: {}, staff: [] };
    const stats = management.stats || {};
    const staffList = management.staff || [];

    document.getElementById('mgmtTotalStaff').innerText = stats.totalStaff || 0;
    document.getElementById('mgmtOnlineStaff').innerText = `${stats.onlineStaff || 0} online`;
    document.getElementById('mgmtActiveStaff').innerText = stats.activeStaff || 0;
    document.getElementById('mgmtTotalCalls').innerText = stats.totalCalls || 0;
    document.getElementById('mgmtAvgScores').innerText = `Atendimento ${stats.avgStaffScore || '-'} | Cidade ${stats.avgCityScore || '-'}`;
    document.getElementById('mgmtPunishments').innerText = (Number(stats.totalAdvs || 0) + Number(stats.totalBans || 0));

    const term = (searchManagement && searchManagement.value || '').toLowerCase();
    managementBody.innerHTML = '';

    const filtered = staffList.filter(s => {
        const hay = `${s.id} ${s.name} ${s.staffRole} ${s.status} ${s.cityHours} ${s.lastLogin} ${s.calls} ${s.advs} ${s.bans}`.toLowerCase();
        return hay.includes(term);
    });

    if (filtered.length === 0) {
        managementBody.innerHTML = `<tr><td colspan="10" class="empty-cell">Nenhum staff encontrado.</td></tr>`;
        return;
    }

    filtered.forEach(staff => {
        const tr = document.createElement('tr');
        tr.className = 'clickable-row';
        const score = staff.avgStaffScore === null || staff.avgStaffScore === undefined ? '-' : staff.avgStaffScore;
        tr.innerHTML = `
            <td>${staff.id || '-'}</td>
            <td>${escapeHtml(staff.name || '-')}</td>
            <td>${escapeHtml(staff.staffRole || '-')}</td>
            <td>${statusPill(staff.status || 'offline')}</td>
            <td>${escapeHtml(staff.cityHours || '0m')}</td>
            <td>${staff.calls || 0}</td>
            <td><span class="score-pill ${scoreClass(score)}">${score}</span></td>
            <td>${staff.advs || 0}</td>
            <td>${staff.bans || 0}</td>
            <td>${escapeHtml(formatDateTime(staff.lastLogin))}</td>
        `;
        tr.onclick = () => openStaffDetail(staff.id);
        managementBody.appendChild(tr);
    });
}

function detailRow(label, value) {
    return `<div class="detail-row"><span>${escapeHtml(label)}</span><strong>${value}</strong></div>`;
}

function openStaffDetail(staffId) {
    const staff = (management.staff || []).find(s => Number(s.id) === Number(staffId));
    if (!staff) return;

    selectedStaffDetail = staff;
    document.getElementById('staffDetailTitle').innerText = `${staff.name || 'Staff'} | ID ${staff.id || '-'}`;
    document.getElementById('staffDetailSubtitle').innerText = `${staff.staffRole || '-'} • ${staff.status || 'offline'}`;

    const calls = (staff.lastCalls || []).map(c => {
        return `<div class="last-call"><strong>#${c.id || '-'} • ID ${c.requesterId || '-'}</strong><span>${escapeHtml(c.requesterName || '-')}</span><small>${escapeHtml(c.finishedAt || '-')}</small></div>`;
    }).join('') || '<div class="empty-list">Nenhum atendimento recente.</div>';

    document.getElementById('staffDetailContent').innerHTML = `
        <div class="detail-grid">
            <section class="detail-box">
                <h3>Informações do player</h3>
                ${detailRow('Nome', escapeHtml(staff.name || '-'))}
                ${detailRow('ID', staff.id || '-')}
                ${detailRow('Discord ID', escapeHtml(staff.discord || '-'))}
                ${detailRow('Emprego', escapeHtml(staff.organization || 'Desempregado'))}
                ${detailRow('Cargo no emprego', escapeHtml(staff.orgRank || 'Sem emprego'))}
                ${detailRow('Tempo na cidade', escapeHtml(staff.cityHours || '0m'))}
                ${detailRow('Último login', escapeHtml(formatDateTime(staff.lastLogin)))}
                ${detailRow('Patrimônio', formatMoney(staff.patrimony || 0))}
                ${detailRow('Carteira', formatMoney(staff.wallet || 0))}
                ${detailRow('Banco', formatMoney(staff.bank || 0))}
                ${detailRow('Dinheiro sujo', formatMoney(staff.dirty || 0))}
            </section>
            <section class="detail-box">
                <h3>Informações staff</h3>
                ${detailRow('Cargo staff', escapeHtml(staff.staffRole || '-'))}
                ${detailRow('Status staff', statusPill(staff.status || 'offline'))}
                ${detailRow('Tempo no cargo', escapeHtml(staff.roleTime || 'Sem histórico'))}
                ${detailRow('Início no cargo', escapeHtml(staff.roleStartedAt || '-'))}
                ${detailRow('Chamados atendidos', staff.calls || 0)}
                ${detailRow('Nota média atendimento', `<span class="score-pill ${scoreClass(staff.avgStaffScore)}">${staff.avgStaffScore ?? '-'}</span>`)}
                ${detailRow('Nota média cidade', `<span class="score-pill ${scoreClass(staff.avgCityScore)}">${staff.avgCityScore ?? '-'}</span>`)}
                ${detailRow('Tempo médio resposta', escapeHtml(staff.avgResponse || '0m'))}
                ${detailRow('Tempo médio atendimento', escapeHtml(staff.avgService || '0m'))}
                ${detailRow('ADVs aplicadas', staff.advs || 0)}
                ${detailRow('BANs aplicados', staff.bans || 0)}
            </section>
        </div>
        <section class="detail-box last-calls-box">
            <h3>Últimos atendimentos</h3>
            ${calls}
        </section>
    `;

    show(staffDetailModal);
}

function openItemModal(info) {
    selectedItem = info;
    document.getElementById('itemModalText').innerText = `Enviar ${info.label || info.item} para um jogador.`;
    document.getElementById('itemModalCode').innerText = info.item || '-';
    document.getElementById('itemTargetId').value = panelData?.staff?.source || panelData?.staff?.id || '';
    document.getElementById('itemAmount').value = 1;
    show(itemModal);
}

function openInventoryManagerModal() {
    if (!panelData || !panelData.staff || !panelData.staff.canItems) return;
    document.getElementById('inventoryTargetId').value = '';
    show(inventoryModal);
}

function escapeHtml(str) {
    return String(str)
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#039;');
}

window.acceptCall = function(id) { nui('acceptCall', { callId: id }); };
window.finishCall = function(id) { nui('finishCall', { callId: id }); };
window.specCall = function(targetId) { nui('specCall', { targetId }); };
window.tpCall = function(id) { nui('tpCall', { callId: id }); };
window.groupTp = function(targetId) { nui('groupTp', { targetId }); };
window.groupSpec = function(targetId) { nui('groupSpec', { targetId }); };
window.copyDiscord = copyDiscordId;

window.addEventListener('message', (event) => {
    const msg = event.data;

    if (msg.type === 'openPanel') {
        show(app); show(panel); hide(requestModal); hide(reviewModal);
        vehiclesRequested = false;
        if (msg.preview) renderStaffCard(msg.preview);
        setTab('dashboard');
    }

    if (msg.type === 'vehicleCatalog') {
        vehicleCategories = msg.vehicles || [];
        if (!vehicleCategories.some(c => c.key === selectedVehicleCategoryKey)) {
            selectedVehicleCategoryKey = vehicleCategories[0] && vehicleCategories[0].key;
        }
        if (activeTab === 'vehicles') renderVehicles();
    }

    if (msg.type === 'staffProfile') {
        if (msg.name) renderStaffCard({ name: msg.name, label: msg.label || document.getElementById('staffRole').innerText });
        if (msg.mugshot) setStaffMugshot(msg.mugshot);
    }

    if (msg.type === 'panelData') {
        panelData = msg;
        calls = msg.calls || [];
        groups = msg.groups || [];
        retention = msg.retention || { stats: {}, players: [] };
        economy = msg.economy || { stats: {}, players: [], organizations: [] };
        management = msg.management || { stats: {}, staff: [] };
        itemCategories = msg.items || [];
        dashboard = msg.dashboard || { stats: {}, jobs: [], gangs: [], peakTimeline: [], orgRanking: { jobs: [], gangs: [] } };
        updateNavAccess(msg.staff);
        renderPanel();
    }

    if (msg.type === 'forceClose') {
        hide(app);
        hide(panel);
        hide(requestModal);
        hide(reviewModal);
        hide(itemModal);
        hide(inventoryModal);
    }

    if (msg.type === 'openRequest') {
        show(app); show(requestModal); hide(panel); hide(reviewModal);
        document.getElementById('requestMessage').value = '';
    }

    if (msg.type === 'openReview') {
        show(app); show(reviewModal); hide(panel); hide(requestModal);
        const staffName = msg.data && msg.data.staffName ? msg.data.staffName : 'Staff Domani';
        document.getElementById('reviewStaffName').innerText = `Como foi o atendimento de ${staffName}?`;
        document.getElementById('staffScore').value = 10;
        document.getElementById('cityScore').value = 10;
        document.getElementById('staffScoreLabel').innerText = '10';
        document.getElementById('cityScoreLabel').innerText = '10';
    }
});

document.querySelectorAll('.nav[data-tab]').forEach(btn => {
    btn.addEventListener('click', () => {
        if (btn.classList.contains('nav-locked')) return;
        setTab(btn.dataset.tab);
    });
});

document.getElementById('closePanel').addEventListener('click', closeAll);
document.getElementById('cancelRequest').addEventListener('click', closeAll);
document.getElementById('refreshBtn').addEventListener('click', () => nui('refresh'));
if (document.getElementById('refreshPanelBtn')) document.getElementById('refreshPanelBtn').addEventListener('click', () => nui('refresh'));
if (document.getElementById('dashRankJobsBtn')) document.getElementById('dashRankJobsBtn').addEventListener('click', () => {
    dashRankView = 'jobs';
    document.getElementById('dashRankJobsBtn').classList.add('active');
    document.getElementById('dashRankGangsBtn').classList.remove('active');
    renderDashboardRanking();
});
if (document.getElementById('dashRankGangsBtn')) document.getElementById('dashRankGangsBtn').addEventListener('click', () => {
    dashRankView = 'gangs';
    document.getElementById('dashRankGangsBtn').classList.add('active');
    document.getElementById('dashRankJobsBtn').classList.remove('active');
    renderDashboardRanking();
});
document.getElementById('refreshGroupsBtn').addEventListener('click', () => nui('refresh'));
document.getElementById('refreshRetentionBtn').addEventListener('click', () => nui('refresh'));
document.getElementById('refreshItemsBtn').addEventListener('click', () => nui('refresh'));
document.getElementById('refreshEconomyBtn').addEventListener('click', () => nui('refresh'));
if (document.getElementById('refreshManagementBtn')) document.getElementById('refreshManagementBtn').addEventListener('click', () => nui('refresh'));
searchCall.addEventListener('input', renderCalls);
searchGroup.addEventListener('input', renderGroups);
searchMember.addEventListener('input', renderGroups);
searchRetention.addEventListener('input', renderRetention);
searchEconomy.addEventListener('input', renderEconomy);
if (searchManagement) searchManagement.addEventListener('input', renderManagement);
if (economyPlayersBtn) economyPlayersBtn.addEventListener('click', () => { economyView = 'players'; renderEconomy(); });
if (economyOrgsBtn) economyOrgsBtn.addEventListener('click', () => { economyView = 'orgs'; renderEconomy(); });
searchItemCategory.addEventListener('input', renderItems);
searchItem.addEventListener('input', renderItems);
if (searchVehicleCategory) searchVehicleCategory.addEventListener('input', renderVehicles);
if (searchVehicle) searchVehicle.addEventListener('input', renderVehicles);
if (document.getElementById('refreshVehiclesBtn')) {
    document.getElementById('refreshVehiclesBtn').addEventListener('click', () => {
        vehiclesRequested = true;
        nui('requestVehicles');
    });
}

document.getElementById('sendRequest').addEventListener('click', () => {
    const message = document.getElementById('requestMessage').value || '';
    nui('submitCall', { message });
    closeAll();
});

document.getElementById('staffScore').addEventListener('input', (e) => {
    document.getElementById('staffScoreLabel').innerText = e.target.value;
});

document.getElementById('cityScore').addEventListener('input', (e) => {
    document.getElementById('cityScoreLabel').innerText = e.target.value;
});

document.getElementById('sendReview').addEventListener('click', () => {
    nui('submitReview', {
        staffScore: Number(document.getElementById('staffScore').value),
        cityScore: Number(document.getElementById('cityScore').value)
    });
    closeAll();
});

if (document.getElementById('closeStaffDetail')) document.getElementById('closeStaffDetail').addEventListener('click', () => hide(staffDetailModal));

document.getElementById('cancelItemGive').addEventListener('click', () => {
    selectedItem = null;
    hide(itemModal);
});

document.getElementById('confirmItemGive').addEventListener('click', () => {
    if (!selectedItem) return;
    const targetId = Number(document.getElementById('itemTargetId').value || 0);
    const amount = Number(document.getElementById('itemAmount').value || 0);
    if (!targetId || targetId <= 0) return;
    nui('giveItemToPlayer', { targetId, itemName: selectedItem.item, amount });
    selectedItem = null;
    hide(itemModal);
});

if (document.getElementById('openInventoryModalBtn')) {
    document.getElementById('openInventoryModalBtn').addEventListener('click', openInventoryManagerModal);
}

if (document.getElementById('cancelInventoryOpen')) {
    document.getElementById('cancelInventoryOpen').addEventListener('click', () => hide(inventoryModal));
}

if (document.getElementById('confirmInventoryOpen')) {
    document.getElementById('confirmInventoryOpen').addEventListener('click', () => {
        const targetId = String(document.getElementById('inventoryTargetId').value || '').trim();
        if (!targetId) return;
        hide(inventoryModal);
        hide(itemModal);
        hide(panel);
        hide(app);
        nui('openPlayerInventory', { targetId });
    });
}

document.addEventListener('keyup', (e) => {
    if (e.key === 'Escape') closeAll();
});
