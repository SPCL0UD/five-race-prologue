-- Módulo de secuencia de introducción del prólogo
local isIntroActive = false
local camera = nil
local playerPed = PlayerPedId()

-- Función para iniciar la secuencia de introducción
function StartIntroSequence()
    if isIntroActive then return end
    isIntroActive = true
    
    -- Obtener el jugador
    playerPed = PlayerPedId()
    
    -- Congelar al jugador
    FreezeEntityPosition(playerPed, true)
    SetEntityInvincible(playerPed, true)
    
    -- Configurar el clima y la hora
    NetworkOverrideClockTime(9, 0, 0)
    SetWeatherTypePersist('EXTRASUNNY')
    SetWeatherTypeNow('EXTRASUNNY')
    SetWeatherTypeNowPersist('EXTRASUNNY')
    
    -- Coordenadas del aeropuerto
    local airportCoords = vector3(-1044.0, -2745.0, 21.0)
    
    -- Configurar la posición del jugador
    RequestCollisionAtCoord(airportCoords.x, airportCoords.y, airportCoords.z)
    SetEntityCoords(playerPed, airportCoords.x, airportCoords.y, airportCoords.z - 1.0)
    
    -- Esperar a que cargue el área
    while not HasCollisionLoadedAroundEntity(playerPed) do
        Wait(0)
    end
    
    -- Crear cámara cinemática
    CreateIntroCamera()
    
    -- Mostrar subtítulo de introducción
    TriggerEvent('ws_framework:showSubtitle', 'Has llegado a Los Santos...', 10000)
    
    -- Iniciar la secuencia
    Citizen.CreateThread(function()
        -- Esperar un momento
        Citizen.Wait(5000)
        
        -- Mostrar mensaje de bienvenida
        TriggerEvent('ws_framework:notify', 'Bienvenido a Los Santos', 'info')
        
        -- Mover la cámara para mostrar el aeropuerto
        local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, -5.0, 5.0, 2.0)
        SetCamCoord(camera, camCoords.x, camCoords.y, camCoords.z)
        PointCamAtEntity(camera, playerPed, 0.0, 0.0, 0.0, true)
        
        -- Esperar un momento más
        Citizen.Wait(5000)
        
        -- Transición a la secuencia de Lamar
        EndIntroSequence()
    end)
end

-- Función para crear la cámara de introducción
function CreateIntroCamera()
    if DoesCamExist(camera) then
        DestroyCam(camera, false)
    end
    
    local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 3.0, 1.5)
    camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(camera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtEntity(camera, playerPed, 0.0, 0.0, 0.0, true)
    SetCamActive(camera, true)
    RenderScriptCams(true, true, 1000, true, false)
end

-- Función para terminar la secuencia de introducción
function EndIntroSequence()
    -- Limpiar la cámara
    RenderScriptCams(false, true, 1000, true, false)
    DestroyCam(camera, false)
    camera = nil
    
    -- Restaurar controles del jugador
    FreezeEntityPosition(playerPed, false)
    SetEntityInvincible(playerPed, false)
    
    -- Iniciar la secuencia de diálogo con Lamar
    TriggerEvent('ws_prologue:client:startLamarSequence')
    
    isIntroActive = false
end

-- Eventos
export('StartIntroSequence', StartIntroSequence)
RegisterNetEvent('ws_prologue:client:startAirportSequence', StartIntroSequence)

-- Limpieza al cerrar el recurso
AddEventHandler('onResourceStop', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then
        return
    end
    
    if DoesCamExist(camera) then
        DestroyCam(camera, false)
        RenderScriptCams(false, true, 1000, true, false)
    end
    
    -- Restaurar controles del jugador
    FreezeEntityPosition(playerPed, false)
    SetEntityInvincible(playerPed, false)
end)
