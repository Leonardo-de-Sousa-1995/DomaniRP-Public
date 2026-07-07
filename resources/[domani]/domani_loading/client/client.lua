--- Encerra a loadscreen manualmente após a sessão iniciar (evita flash do mapa antes do spawn/multichar).

local EXTRA_DELAY_MS = 2000

CreateThread(function()
    ShutdownLoadingScreen()

    while not NetworkIsSessionStarted() do
        Wait(100)
    end

    Wait(EXTRA_DELAY_MS)
    ShutdownLoadingScreenNui()
end)
