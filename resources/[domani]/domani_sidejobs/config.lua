DomaniSideJobs = {}

--- Bicos disponíveis. Cada NPC fica no depósito / ponto do respectivo resource.
DomaniSideJobs.Jobs = {
    taxi = {
        label = 'Taxista',
        description = 'Pegue um táxi e faça corridas extras.',
        coords = vec4(909.5, -177.35, 74.22, 238.5),
        model = 's_m_m_gentransport',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        blip = { sprite = 198, color = 5, scale = 0.72, label = 'Bico: Taxista' },
    },
    trucker = {
        label = 'Caminhoneiro',
        description = 'Retire um Pounder no estacionamento de caminhões (GPS após iniciar). Não use a garagem pública.',
        coords = vec4(153.0, -3211.68, 5.91, 274.5),
        vehicleCoords = vec3(160.5955, -3211.7908, 5.9847),
        model = 's_m_m_trucker_01',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        blip = { sprite = 477, color = 5, scale = 0.72, label = 'Bico: Caminhoneiro' },
    },
    tow = {
        label = 'Guincho',
        description = 'Reboque veículos e receba por entrega.',
        coords = vec4(471.39, -1311.03, 29.21, 114.5),
        model = 's_m_y_xmech_01',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        blip = { sprite = 68, color = 5, scale = 0.72, label = 'Bico: Guincho' },
    },
    garbage = {
        label = 'Lixeiro',
        description = 'Colete lixo pela cidade com o caminhão.',
        coords = vec4(-313.84, -1522.82, 27.56, 90.0),
        model = 's_m_y_garbage',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        blip = { sprite = 318, color = 2, scale = 0.72, label = 'Bico: Lixeiro' },
    },
    bus = {
        label = 'Motorista de Ônibus',
        description = 'Transporte passageiros nas paradas da rota.',
        coords = vec4(462.22, -641.15, 28.45, 175.0),
        model = 's_m_m_gentransport',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        blip = { sprite = 513, color = 5, scale = 0.72, label = 'Bico: Ônibus' },
    },
}

--- Distância máxima para iniciar/encerrar bico no NPC
DomaniSideJobs.InteractDistance = 2.5
