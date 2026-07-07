(() => {
  const app = document.getElementById('app');
  const modal = document.getElementById('modal');
  const modalTitle = document.getElementById('modalTitle');
  const modalText = document.getElementById('modalText');
  const modalCancel = document.getElementById('modalCancel');
  const modalConfirm = document.getElementById('modalConfirm');
  const audio = document.getElementById('ambientAudio');
  let links = {}, social = {}, confirmAction = null, clockTimer = null;

  const $ = (id) => document.getElementById(id);
  const set = (id, value) => {
    const el = $(id);
    if (!el) return;
    const text = value ?? '—';
    el.textContent = text;
    if (el.title !== undefined) el.title = String(text);
  };
  const money = (v) => {
    if (v === null || v === undefined || v === '') return 'R$ 0';
    if (typeof v === 'string') {
      if (v.startsWith('R$')) return v;
      return `R$ ${v}`;
    }
    return `R$ ${v}`;
  };
  const post = (action, data = {}) => fetch(`https://${GetParentResourceName()}/${action}`, { method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify(data) }).catch(() => {});
  const openUrl = (url) => { if (url && window.invokeNative) window.invokeNative('openUrl', url); };

  function tick(){
    const now = new Date();
    set('hdrTime', now.toLocaleTimeString('pt-BR',{hour:'2-digit',minute:'2-digit'}));
    set('hdrDate', now.toLocaleDateString('pt-BR',{day:'2-digit',month:'2-digit',year:'numeric'}));
  }

  function show(){
    app.classList.remove('hidden');
    app.setAttribute('aria-hidden','false');
    tick();
    if (!clockTimer) clockTimer = setInterval(tick, 1000);
    if (audio && audio.src) audio.play().catch(()=>{});
  }

  function hide(){
    app.classList.add('hidden');
    app.setAttribute('aria-hidden','true');
    if (audio) audio.pause();
    closeModal();
  }

  function renderPlayer(data = {}){
    set('hdrName', data.name || 'Jogador');
    set('hdrId', data.serverId || '—');
    set('hdrCid', data.citizenid || '—');
    set('hdrOnline', `${data.online?.current ?? 0}/${data.online?.max ?? 48}`);
    set('hdrPing', `${data.ping ?? 0}ms`);
    set('valPassport', data.citizenid || '—');
    set('valCash', money(data.cash));
    set('valBank', money(data.bank));
    set('valDirty', money(data.dirty));
    set('valJob', data.job || 'Desempregado');
    set('valGang', data.gang || 'Sem Facção');
    set('valPhone', data.phone || '—');
    set('charName', data.name || 'Jogador');
    set('charId', data.serverId || '—');
    set('charGrade', data.jobGrade || data.job || '—');
    set('charGang', data.gang || '—');
    set('charOnline', data.onlineTime || '00m');
    set('charBirth', data.birthdate || '—');
    set('finCash', money(data.cash));
    set('finBank', money(data.bank));
    set('finDirty', money(data.dirty));
    if (data.mugshot) $('charPhoto').innerHTML = `<img src="${data.mugshot}" alt="Personagem">`;
  }

  function renderEvents(items = []){
    const box = $('activeEvents');
    if (!box) return;
    box.innerHTML = '';
    if (!items.length) {
      box.innerHTML = '<div class="event-card"><strong>Nenhum evento ativo</strong><small>Fique de olho nas novidades.</small></div>';
      return;
    }
    items.slice(0,3).forEach(ev => {
      const active = String(ev.status || '').toLowerCase().includes('ativo');
      box.insertAdjacentHTML('beforeend', `<article class="event-card">
        <span class="event-status ${active ? '' : 'soon'}">${ev.status || 'Em breve'}</span>
        <strong>${ev.name || 'Evento'}</strong>
        <small>◎ ${ev.location || 'Los Santos'}</small>
        <small>◷ ${ev.time || 'Horário a definir'}</small>
        ${ev.countdown ? `<b>◉ ${ev.countdown}</b>` : ''}
      </article>`);
    });
  }

  function applyTheme(theme = {}){
    const root = document.documentElement;
    if (theme.primary) root.style.setProperty('--accent', theme.primary);
    if (theme.secondary) root.style.setProperty('--accent-2', theme.secondary);
    if (theme.glow) root.style.setProperty('--accent-glow', theme.glow);
  }

  function applyConfig(config = {}){
    applyTheme(config.theme || {});
    links = config.links || {};
    social = config.social || {};
    if (config.assets?.logo) $('brandLogo').src = config.assets.logo;
    if (config.music?.enabled && config.music.file) {
      audio.src = `assets/${config.music.file}`;
      audio.volume = config.music.volume || .12;
    }
    renderEvents(config.cityEvents || []);
    const socials = Object.keys(social).filter(k => social[k]).map(k => k.toUpperCase()).join(' · ');
    if (socials) $('footerSocial').textContent = `SIGA-NOS · ${socials}`;
  }

  function ask(title, text, action){
    confirmAction = action;
    modalTitle.textContent = title;
    modalText.textContent = text;
    modal.classList.remove('hidden');
  }
  function closeModal(){ modal.classList.add('hidden'); confirmAction = null; }

  function action(type){
    if (type === 'continue') return post('continue');
    if (type === 'map') return post('openMap');
    if (type === 'settings') return post('openSettings');
    if (type === 'inventory') return post('openInventory');
    if (type === 'discord') return openUrl(links.discord);
    if (type === 'rules') return openUrl(links.rules || links.discord);
    if (type === 'shop') return openUrl(links.shop || links.discord);
    if (type === 'news') return openUrl(links.discord);
    if (type === 'disconnect') return ask('Desconectar da cidade', 'Você será removido da Domani Roleplay. Confirmar saída?', () => post('disconnect'));
    if (type === 'quit') return ask('Sair do FiveM', 'Tem certeza que deseja fechar o FiveM?', () => post('quitGame'));
  }

  document.addEventListener('click', (e) => {
    const btn = e.target.closest('[data-action]');
    if (btn) action(btn.dataset.action);
  });
  modalCancel.addEventListener('click', closeModal);
  modalConfirm.addEventListener('click', () => { const fn = confirmAction; closeModal(); if (fn) fn(); });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') post('close'); });

  window.addEventListener('message', (event) => {
    const msg = event.data || {};
    if (msg.action === 'open') show();
    if (msg.action === 'close') hide();
    if (msg.action === 'updateData') { applyConfig(msg.config || {}); renderPlayer(msg.data || {}); }
  });
})();
