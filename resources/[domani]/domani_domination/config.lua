Config = {}

--- Framework: 'auto' | 'qbox' | 'qbcore' | 'vrp'
Config.Framework = 'auto'

--- Intervalo (ms) entre verificações server-side de presença e maioria.
Config.TickInterval = 2000

--- Item usado como dinheiro sujo (ox_inventory / Qbox).
Config.DirtyMoneyItem = 'black_money'

Config.Debug = false

--- Permissão ACE para comandos admin (ace allow command.domstatus etc.).
Config.AdminAce = 'command.domadmin'

--- Comportamento global do timer quando a situação muda.
Config.Global = {
    --- Reseta o progresso quando outra gangue assume maioria (padrão: true).
    resetProgressOnGangChange = true,
    --- Pausa o timer em empate entre gangues.
    pauseWhenContested = true,
    --- Pausa quando ninguém atinge o mínimo de membros.
    pauseWhenBelowMinMembers = true,
    --- Reseta (em vez de pausar) quando cai abaixo do mínimo.
    resetWhenBelowMinMembers = false,
}

--- Zonas de dominação configuráveis.
--- id: identificador único (usado em /domreset)
--- dominationTime: segundos de controle contínuo para vencer (600 = 10 min)
--- cooldown: segundos até a zona poder ser disputada novamente após vitória
--- farmBonusDuration: segundos que o bônus de farm permanece ativo para a facção
Config.Zones = {
    {
        id = 'porto',
        name = 'Porto',
        coords = vector3(978.4221, -3168.198, 5.8945),
        radius = 150.0,
        dominationTime = 600,
        cooldown = 3600,
        rewardDirtyMoney = 20000,
        farmBonusPercent = 30,
        farmBonusDuration = 7200,
        minMembersToStart = 2,
        blip = {
            enabled = true,
            sprite = 437,
            color = 1,
            scale = 0.85,
            label = 'Dominação — Porto',
        },
        marker = {
            enabled = true,
            drawDistance = 200.0,
            type = 1,
            color = { r = 160, g = 32, b = 240, a = 90 },
            scale = vector3(300.0, 300.0, 8.0),
        },
    },
    -- Exemplo adicional (descomente e ajuste coords):
    -- {
    --     id = 'porto_sul',
    --     name = 'Porto Sul',
    --     coords = vector3(923.11, -3086.44, 5.9),
    --     radius = 80.0,
    --     dominationTime = 600,
    --     cooldown = 3600,
    --     rewardDirtyMoney = 15000,
    --     farmBonusPercent = 20,
    --     farmBonusDuration = 5400,
    --     minMembersToStart = 2,
    --     blip = { enabled = true, sprite = 437, color = 5, scale = 0.8, label = 'Dominação — Porto Sul' },
    --     marker = { enabled = true, drawDistance = 120.0 },
    -- },
}
