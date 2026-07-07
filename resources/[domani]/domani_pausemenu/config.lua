Config = {}

Config.ServerName = 'Seu Servidor RP'

--- Links externos (NUI abre via invokeNative).
Config.Links = {
    discord = 'https://discord.gg/SEU_INVITE',
    shop = 'https://example.com/loja',
    rules = 'https://example.com/regras',
}

--- Item de dinheiro sujo (ox_inventory).
Config.DirtyMoneyItem = 'black_money'

--- Desativa o menu ESC nativo do GTA.
Config.DisableDefaultPause = true

--- Tecla alternativa (além do ESC).
Config.OpenKey = 'P'

--- Blur de tela ao abrir (nativo FiveM).
Config.ScreenBlur = true

--- Música ambiente opcional (arquivo em html/assets/).
Config.AmbientMusic = {
    enabled = false,
    file = 'ambient.mp3',
    volume = 0.12,
}

--- Intervalo de atualização dos dados enquanto o menu está aberto (ms).
Config.RefreshInterval = 5000

--- Notícias do carrossel (type: event | update | maintenance | jobs | news).
Config.News = {
    {
        type = 'event',
        title = 'Dominação — Porto de LS',
        description = 'Evento de facções ativo na zona portuária. Consulte o Discord para horários.',
        date = '05/07/2026',
    },
    {
        type = 'update',
        title = 'Domani Premium Appearance',
        description = 'Novo sistema de lojas, barbearia, tatuagem e creator com identidade Domani.',
        date = '02/07/2026',
    },
    {
        type = 'maintenance',
        title = 'Servidor em Desenvolvimento',
        description = 'Beta aberta para testes. Reporte bugs no Discord da staff.',
        date = '01/07/2026',
    },
    {
        type = 'jobs',
        title = 'Vagas — Polícia Civil',
        description = 'Recrutamento aberto. Candidate-se pelo Discord ou City Hall.',
        date = '04/07/2026',
    },
    {
        type = 'news',
        title = 'Bem-vindo à Domani Roleplay',
        description = 'Cada escolha tem o seu preço. Respeite as regras e divirta-se.',
        date = '01/07/2026',
    },
}

--- Anúncios banner (opcional — exibidos acima do rodapé).
Config.Announcements = {
    {
        title = 'ALPHA PACK',
        subtitle = 'Benefícios exclusivos em breve na loja oficial.',
        cta = 'LOJA DOMANI',
        link = 'shop',
    },
}

--- Redes sociais (rodapé).
Config.Social = {
    discord = 'https://discord.gg/SEU_INVITE',
    instagram = 'https://instagram.com/seu_servidor',
    tiktok = 'https://tiktok.com/@seu_servidor',
    youtube = 'https://youtube.com/@seu_servidor',
}

--- Paleta visual (alinhada à logo azul Domani).
Config.Theme = {
    primary = '#56B8FF',
    secondary = '#3A8FE8',
    glow = 'rgba(86, 184, 255, 0.22)',
}

--- Caminhos dos assets NUI (substitua pelos arquivos finais em html/assets/).
Config.Assets = {
    logo = 'assets/logo.svg',
    mapBg = 'assets/domani-map.svg',
    discordBg = 'assets/domani-discord.svg',
    settingsBg = 'assets/domani-settings.svg',
    shopBg = 'assets/domani-shop.svg',
    eventsBg = 'assets/domani-events.svg',
    characterFrame = 'assets/logo.svg',
}

--- Eventos da cidade (painel direito + card de eventos).
Config.CityEvents = {
    {
        name = 'Dominação — Porto',
        location = 'Porto de Los Santos',
        status = 'Ativo',
        time = '20:00 — 22:00',
        countdown = '01:42:18',
    },
    {
        name = 'Corrida de Rua',
        location = 'Centro',
        status = 'Em breve',
        time = 'Sábado 21:00',
        countdown = nil,
    },
}
