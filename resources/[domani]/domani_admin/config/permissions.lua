--[[
    Matriz unica de permissoes dos comandos staff.
    Fonte: domani_admin/server/commands.lua
    Hierarquia: CEO > COO > MASTER > SENIOR > PLENO > JUNIOR
]]
return {
    --- Cargo minimo por comando (heranca: cargo superior passa)
    commands = {
        id = 'junior',
        modostaff = 'junior',

        tpto = 'pleno',
        tptome = 'senior',
        tpway = 'pleno',
        tp = 'pleno',
        noclip = 'pleno',
        nc = 'pleno',
        wall = 'pleno',
        names = 'pleno',
        blips = 'senior',

        revive = 'senior',
        god = 'senior',
        freeze = 'senior',
        uncuff = 'pleno',
        kill = 'master',
        spec = 'senior',

        dv = 'pleno',
        dvarea = 'senior',
        fix = 'pleno',
        car = 'senior',
        tuning = 'senior',

        kick = 'senior',
        adv = 'pleno',
        warn = 'pleno',
        unadv = 'senior',
        ban = 'pleno',
        unban = 'senior',

        giveitem = 'coo',
        clearinv = 'coo',
        viewinv = 'master',

        givemoney = 'coo',
        setmoney = 'ceo',

        setjob = 'master',
        setgang = 'master',
        addjob = 'senior',
        setstaff = 'senior',
        remstaff = 'senior',
        setstreamer = 'senior',
        remstreamer = 'senior',

        addcar = 'coo',
        remcar = 'coo',
        admincar = 'coo',

        rename = 'master',
        aspetto = 'master',
        setsexo = 'master',
        setfeminino = 'master',
        setmasculino = 'master',
        resetchar = 'master',
        resetaparencia = 'master',
        liberarcreator = 'master',
        restartserver = 'coo',

        ugroups = 'junior',
        listalogin = 'junior',
        trocarid = 'coo',

        wl = 'pleno',
        unwl = 'pleno',
        wllista = 'junior',

        vec2 = 'pleno',
        vec3 = 'pleno',
        vec4 = 'pleno',
        heading = 'pleno',
    },
}
