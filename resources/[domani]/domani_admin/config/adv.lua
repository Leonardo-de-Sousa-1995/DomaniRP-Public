DomaniAdvConfig = {
    menuTitle = 'ADVERTENCIA DOMANI',

    minObservationLength = 5,

    prison = {
        coords = vec3(1642.72, 2530.4, 44.56),
        heading = 140.0,
        radius = 130.0,
        release = vec4(1846.63, 2585.96, 44.67, 357.77),
    },

    types = {
        { key = 'anti_rp', label = 'Anti RP', minutes = 180 },
        { key = 'forcar_rp', label = 'Forcar RP', minutes = 120 },
        { key = 'sair_rp', label = 'Sair do RP', minutes = 60 },
        { key = 'vdm', label = 'VDM', minutes = 320 },
        { key = 'rdm', label = 'RDM', minutes = 320 },
        { key = 'powergaming', label = 'Powergaming', minutes = 180 },
        { key = 'metagaming', label = 'Metagaming', minutes = 320 },
        { key = 'falta_amor_vida', label = 'Falta de amor a vida', minutes = 180 },
        { key = 'abuso_bug', label = 'Abuso de bug', minutes = 320 },
        { key = 'conduta_toxica', label = 'Conduta toxica', minutes = 180 },
        { key = 'desrespeito_leve', label = 'Desrespeito leve', minutes = 120 },
        { key = 'outro', label = 'Outro', minutes = 700 },
    },

    outfits = {
        male = {
            mask = { item = 0, texture = 0 },
            arms = { item = 0, texture = 0 },
            pants = { item = 5, texture = 7 },
            shoes = { item = 42, texture = 2 },
            accessories = { item = 0, texture = 0 },
            shirt = { item = 15, texture = 0 },
            jacket = { item = 0, texture = 0 },
        },
        female = {
            mask = { item = 0, texture = 0 },
            arms = { item = 0, texture = 0 },
            pants = { item = 66, texture = 6 },
            shoes = { item = 42, texture = 2 },
            accessories = { item = 0, texture = 0 },
            shirt = { item = 15, texture = 0 },
            jacket = { item = 0, texture = 0 },
        },
    },
}
