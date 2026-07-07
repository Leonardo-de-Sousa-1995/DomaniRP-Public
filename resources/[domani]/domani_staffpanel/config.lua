DomaniStaffPanel = {}

-- Framework alvo desta versão.
DomaniStaffPanel.Framework = 'qbox'

-- Mantém o painel Domani, mas usa os comandos da base Qbox enviada.
DomaniStaffPanel.OpenCommand = 'dashboard'
DomaniStaffPanel.OpenAliases = { 'painelstaff' }
DomaniStaffPanel.OpenKey = 'F1'

DomaniStaffPanel.RequestCommand = 'chamado'
DomaniStaffPanel.RequestAliases = { 'staff' }

DomaniStaffPanel.Webhook = ''
DomaniStaffPanel.RefreshSeconds = 15
DomaniStaffPanel.RefreshCooldownSeconds = 3
DomaniStaffPanel.PanelCacheSeconds = 20
DomaniStaffPanel.StaffCallCooldownSeconds = 30
DomaniStaffPanel.NotifyPreviewLength = 90
DomaniStaffPanel.OwnerCitizenId = '1000'
DomaniStaffPanel.PlayersTable = 'players'
DomaniStaffPanel.UseDatabaseTotalMembers = true
DomaniStaffPanel.RetentionMaxHours = 10

-- Hierarquia DomaniRP: CEO > COO > MASTER > SENIOR > PLENO > JUNIOR
DomaniStaffPanel.Ranks = {
    junior = { level = 1, label = 'Junior' },
    pleno = { level = 2, label = 'Pleno' },
    senior = { level = 3, label = 'Senior' },
    master = { level = 4, label = 'Master' },
    coo = { level = 5, label = 'COO' },
    ceo = { level = 6, label = 'CEO' },
}

-- Cargo mínimo por funcionalidade (usa hierarquia: cargo superior herda acesso)
DomaniStaffPanel.Permissions = {
    openDashboard = 'junior',
    calls = 'junior',
    groups = 'junior',
    retention = 'pleno',
    items = 'coo',
    vehicles = 'senior',
    staffManagement = 'senior',
    spectate = 'senior',
    acceptCall = 'junior',
    teleportToPlayer = 'junior',
    finalizeAnyCall = 'master',
    economy = 'senior',
}

-- Jobs e gangs da base DomaniRP
DomaniStaffPanel.Groups = {
    { label = 'Iniciante', name = 'unemployed', type = 'Legal', source = 'job' },
    { label = 'Bolsa Família', name = 'desempregado', type = 'Legal', source = 'job' },
    { label = 'LSPD', name = 'police', type = 'Legal', source = 'job' },
    { label = 'BCSO', name = 'bcso', type = 'Legal', source = 'job' },
    { label = 'SASP', name = 'sasp', type = 'Legal', source = 'job' },
    { label = 'Hospital', name = 'ambulance', type = 'Legal', source = 'job' },
    { label = 'Mecânica', name = 'mechanic', type = 'Legal', source = 'job' },
    { label = 'Taxi', name = 'taxi', type = 'Legal', source = 'job' },
    { label = 'Ônibus', name = 'bus', type = 'Legal', source = 'job' },
    { label = 'Imobiliária', name = 'realestate', type = 'Legal', source = 'job' },
    { label = 'Concessionária', name = 'cardealer', type = 'Legal', source = 'job' },
    { label = 'Juiz', name = 'judge', type = 'Legal', source = 'job' },
    { label = 'Advogado', name = 'lawyer', type = 'Legal', source = 'job' },
    { label = 'Repórter', name = 'reporter', type = 'Legal', source = 'job' },
    { label = 'Caminhoneiro', name = 'trucker', type = 'Legal', source = 'job' },
    { label = 'Reboque', name = 'tow', type = 'Legal', source = 'job' },
    { label = 'Lixeiro', name = 'garbage', type = 'Legal', source = 'job' },
    { label = 'Vinícola', name = 'vineyard', type = 'Legal', source = 'job' },
    { label = 'Hotdog', name = 'hotdog', type = 'Legal', source = 'job' },
    { label = 'Ballas', name = 'ballas', type = 'Ilegal', source = 'gang' },
    { label = 'Vagos', name = 'vagos', type = 'Ilegal', source = 'gang' },
    { label = 'Cartel', name = 'cartel', type = 'Ilegal', source = 'gang' },
    { label = 'Brasil', name = 'brasil', type = 'Ilegal', source = 'gang' },
    { label = 'Colombia', name = 'colombia', type = 'Ilegal', source = 'gang' },
    { label = 'Argentina', name = 'argentina', type = 'Ilegal', source = 'gang' },
    { label = 'Mexico', name = 'mexico', type = 'Ilegal', source = 'gang' },
    { label = 'Israel', name = 'israel', type = 'Ilegal', source = 'gang' },
    { label = 'Turkia', name = 'turkia', type = 'Ilegal', source = 'gang' },
    { label = 'Italia', name = 'italia', type = 'Ilegal', source = 'gang' },
}

DomaniStaffPanel.GroupsRefreshSeconds = 8
DomaniStaffPanel.FixedGroupOrder = { 'job:unemployed', 'job:desempregado' }
DomaniStaffPanel.AdministrationGroupLabel = 'Administração'

-- Validação de item no ox_inventory antes de spawnar
DomaniStaffPanel.StrictItemValidation = true

-----------------------------------------------------------------------------------------------------------------------------------------
-- ABA ITEMS (CEO / COO)
-----------------------------------------------------------------------------------------------------------------------------------------

DomaniStaffPanel.ItemsRequiredLevel = 'coo'
-- Limite de quantidade por spawn (COO). CEO não tem limite.
DomaniStaffPanel.ItemMaxAmount = 500

-- Carrega automaticamente todos os itens do ox_inventory (Qbox)
DomaniStaffPanel.UseOxInventoryCatalog = true

-- Itens bloqueados no spawn via painel (segurança)
DomaniStaffPanel.BlockedSpawnItems = {}

-- Lista manual legada (usada só se UseOxInventoryCatalog = false)
DomaniStaffPanel.ItemCategories = {}


-----------------------------------------------------------------------------------------------------------------------------------------
-- ABA CARROS (spawn de veículos com foto) — SENIOR+
-----------------------------------------------------------------------------------------------------------------------------------------

-- Cargo mínimo para abrir a aba Carros e spawnar. Mantido igual ao comando /car
-- do domani_admin (senior), que é quem executa o spawn de fato.
DomaniStaffPanel.VehiclesRequiredLevel = 'senior'

-- Fotos dos veículos geradas pelo uz_AutoShot (servidas via cfx-nui).
-- URL final: https://cfx-nui-<resource>/<path>/<model>.<format>
DomaniStaffPanel.VehicleImage = {
    enable = true,
    resource = 'uz_AutoShot',
    path = 'shots/vehicles',
    format = 'png',
}

-- Categorias que NÃO devem aparecer na aba (ex.: trens não são dirigíveis).
-- Deixe vazio { } para exibir absolutamente todos os veículos da cidade.
DomaniStaffPanel.VehicleHiddenCategories = {
    trains = true,
}

-- Rótulos amigáveis (pt-BR) por categoria do qbx_core.
DomaniStaffPanel.VehicleCategoryLabels = {
    compacts = 'Populares / Compactos',
    sedans = 'Sedans',
    coupes = 'Cupês',
    muscle = 'Muscle',
    sportsclassics = 'Clássicos Esportivos',
    sports = 'Esportivos',
    super = 'Superesportivos',
    suvs = 'SUVs',
    offroad = 'Off-road',
    vans = 'Vans',
    commercial = 'Comerciais',
    industrial = 'Industriais',
    utility = 'Utilitários',
    service = 'Serviço',
    emergency = 'Emergência',
    military = 'Militar',
    motorcycles = 'Motos',
    openwheel = 'Fórmula / Open Wheel',
    cycles = 'Bicicletas',
    boats = 'Barcos',
    helicopters = 'Helicópteros',
    planes = 'Aviões',
    trains = 'Trens',
    blindados = 'Blindados VIP',
}

-- Ordem preferida das categorias na lista (não listadas vão para o fim, alfabético).
DomaniStaffPanel.VehicleCategoryOrder = {
    'blindados',
    'compacts', 'sedans', 'coupes', 'muscle', 'sportsclassics', 'sports', 'super',
    'suvs', 'offroad', 'vans', 'commercial', 'industrial', 'utility',
    'service', 'emergency', 'military', 'motorcycles', 'openwheel', 'cycles',
    'boats', 'helicopters', 'planes',
}

-----------------------------------------------------------------------------------------------------------------------------------------
-- V6 - RADAR ECONÔMICO
-----------------------------------------------------------------------------------------------------------------------------------------

-- Acesso ao Radar Econômico: Senior+
DomaniStaffPanel.EconomyRequiredLevel = 'senior'
DomaniStaffPanel.EconomyLimit = 100
DomaniStaffPanel.EconomyOrgLimit = 100
DomaniStaffPanel.DirtyMoneyItem = 'black_money'


-----------------------------------------------------------------------------------------------------------------------------------------
-- V7 - GESTÃO STAFF
-----------------------------------------------------------------------------------------------------------------------------------------

-- Gestão Staff: Senior+
DomaniStaffPanel.StaffManagementRequiredLevel = 'senior'
DomaniStaffPanel.StaffManagementLimit = 100

-----------------------------------------------------------------------------------------------------------------------------------------
-- SPECTATE
-----------------------------------------------------------------------------------------------------------------------------------------

DomaniStaffPanel.SpectateCancelKey = 'F6'
DomaniStaffPanel.SpectateDefaultDistance = 6.0
DomaniStaffPanel.SpectateMinDistance = 2.5
DomaniStaffPanel.SpectateMaxDistance = 35.0
DomaniStaffPanel.SpectateDefaultPitch = 25.0   -- inclinação inicial (graus; positivo = acima do alvo)
DomaniStaffPanel.SpectatePitchMin = -80.0
DomaniStaffPanel.SpectatePitchMax = 80.0
DomaniStaffPanel.SpectateLookSensitivity = 5.0
DomaniStaffPanel.SpectateFocusHeight = 0.65    -- altura do ponto focal no ped (torso/cabeça)
-- Distância máxima do alvo onde o staff é posicionado (dentro do stream OneSync)
DomaniStaffPanel.SpectateStreamDistance = 280.0
DomaniStaffPanel.SpectateStreamMargin = 20.0

-----------------------------------------------------------------------------------------------------------------------------------------
-- DASHBOARD INICIAL
-----------------------------------------------------------------------------------------------------------------------------------------

DomaniStaffPanel.DashboardSnapshotMinutes = 30
DomaniStaffPanel.DashboardPeakHours = 24
DomaniStaffPanel.DashboardOrgRankingDays = 7

