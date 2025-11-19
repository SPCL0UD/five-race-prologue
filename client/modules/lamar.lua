-- ws_prologue/client/modules/lamar.lua
local lamarPed = nil
local isTalking = false
local missionVehicle = nil
local isInCutscene = true

-- Función para iniciar la secuencia de diálogo con Lamar
function StartLamarDialogue()
    if isTalking then return end
    isTalking = true
    
    -- Configurar el jugador para la cinemática
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, true)
    SetEntityInvincible(playerPed, true)
    
    -- Crear a Lamar y el vehículo
    CreateLamarAndVehicle()
    
    -- Iniciar secuencia de diálogo
    Citizen.CreateThread(function()
        -- Diálogo 1: Presentación
        ShowDialogue({
            {label = "¡Ey, hermano! ¿Listo para la acción?", value = 'start'}
        }, 5, function()
            -- Forzar al jugador a entrar al vehículo
            EnterVehicleSequence()
        end)
    end)
end

-- Función para crear a Lamar y el vehículo
function CreateLamarAndVehicle()
    -- Modelos
    local pedModel = GetHashKey('a_m_y_soucent_03')
    local vehicleModel = GetHashKey('sultanrs')
    
    -- Cargar modelos
    RequestModel(pedModel)
    RequestModel(vehicleModel)
    while not HasModelLoaded(pedModel) or not HasModelLoaded(vehicleModel) do
        Wait(0)
    end
    
    -- Posición de inicio (ajusta según sea necesario)
    local startCoords = vector4(-1035.0, -2735.0, 13.8, 330.0)
    
    -- Crear el vehículo
    missionVehicle = CreateVehicle(vehicleModel, startCoords.x, startCoords.y, startCoords.z, startCoords.w, true, false)
    SetVehicleOnGroundProperly(missionVehicle)
    SetVehicleEngineOn(missionVehicle, true, true, false)
    SetVehicleDoorsLocked(missionVehicle, 1) -- Desbloquear puertas
    
    -- Crear a Lamar como conductor
    lamarPed = CreatePedInsideVehicle(missionVehicle, 4, pedModel, -1, true, false)
    
    -- Configurar a Lamar
    SetEntityAsMissionEntity(lamarPed, true, true)
    SetBlockingOfNonTemporaryEvents(lamarPed, true)
    SetEntityInvincible(lamarPed, true)
    
    -- Configurar el vehículo
    SetVehicleHasBeenOwnedByPlayer(missionVehicle, true)
    SetEntityAsMissionEntity(missionVehicle, true, true)
    
    -- Posicionar al jugador cerca del vehículo
    local playerPed = PlayerPedId()
    local playerCoords = GetOffsetFromEntityInWorldCoords(missionVehicle, -2.0, 0.0, 0.0)
    SetEntityCoords(playerPed, playerCoords.x, playerCoords.y, playerCoords.z)
    
    -- Hacer que el jugador mire a Lamar
    TaskTurnPedToFaceEntity(playerPed, lamarPed, 1000)
    TaskTurnPedToFaceEntity(lamarPed, playerPed, 1000)
    
    -- Reproducir animación de saludo
    RequestAnimDict('gestures@m@standing@casual')
    while not HasAnimDictLoaded('gestures@m@standing@casual') do
        Wait(0)
    end
    TaskPlayAnim(lamarPed, 'gestures@m@standing@casual', 'gesture_hello', 8.0, -8, -1, 49, 0, false, false, false)
end

-- Función para la secuencia de entrada al vehículo
function EnterVehicleSequence()
    local playerPed = PlayerPedId()
    
    -- Forzar al jugador a entrar al vehículo
    TaskEnterVehicle(playerPed, missionVehicle, 0, -1, 1.0, 1, 0)
    
    -- Esperar a que el jugador entre al vehículo
    while not IsPedInVehicle(playerPed, missionVehicle, false) do
        Wait(0)
    end
    
    -- Iniciar el recorrido
    StartDrivingToDestination()
end

-- Función para manejar el recorrido
function StartDrivingToDestination()
    local destination = vector3(-55.0, -1759.0, 29.0) -- Ajusta estas coordenadas según necesites
    
    -- Configurar el blip en el mapa
    local blip = AddBlipForCoord(destination.x, destination.y, destination.z)
    SetBlipRoute(blip, true)
    
    -- Hacer que Lamar conduzca al destino
    TaskVehicleDriveToCoord(
        lamarPed, 
        missionVehicle, 
        destination.x, 
        destination.y, 
        destination.z, 
        20.0, -- Velocidad
        1,    -- Modo de conducción (1 = normal)
        GetEntityModel(missionVehicle),
        786603, -- Modo de conducción (evitar tráfico)
        5.0,    -- Distancia de parada
        1.0     -- Estilo de frenado (1.0 = normal)
    )
    
    -- Monitorear el progreso
    Citizen.CreateThread(function()
        local hasArrived = false
        
        while not hasArrived do
            local vehicleCoords = GetEntityCoords(missionVehicle)
            local distance = #(vehicleCoords - destination)
            
            if distance < 20.0 and not hasArrived then
                hasArrived = true
                
                -- Llegaron al destino
                SetBlipRoute(blip, false)
                RemoveBlip(blip)
                
                -- Iniciar la secuencia de llegada
                ArrivedAtDestination()
            end
            
            Wait(1000)
        end
    end)
end

-- Función cuando llegan al destino
function ArrivedAtDestination()
    local playerPed = PlayerPedId()
    
    -- Hacer que Lamar salga del vehículo
    TaskLeaveVehicle(lamarPed, missionVehicle, 0)
    
    -- Esperar a que salga del vehículo
    while IsPedInAnyVehicle(lamarPed, false) do
        Wait(100)
    end
    
    -- Hacer que el jugador salga del vehículo
    TaskLeaveVehicle(playerPed, missionVehicle, 0)
    
    -- Esperar a que el jugador salga del vehículo
    while IsPedInAnyVehicle(playerPed, false) do
        Wait(100)
    end
    
    -- Restaurar controles del jugador
    FreezeEntityPosition(playerPed, false)
    SetEntityInvincible(playerPed, false)
    
    -- Posicionar al jugador cerca de Lamar
    local lamarCoords = GetEntityCoords(lamarPed)
    local offset = GetOffsetFromEntityInWorldCoords(lamarPed, 1.5, 0.0, 0.0)
    SetEntityCoords(playerPed, offset.x, offset.y, offset.z)
    TaskTurnPedToFaceEntity(playerPed, lamarPed, 1000)
    TaskTurnPedToFaceEntity(lamarPed, playerPed, 1000)
    
    -- Diálogo de llegada
    ShowDialogue({
        {label = "¡Hemos llegado! ¿Y ahora qué?", value = 'arrived'}
    }, 5, function()
        -- Iniciar la primera misión
        TriggerEvent('ws_prologue:client:startFirstMission')
    end)
end

-- Función para limpiar
function CleanupLamar()
    if DoesEntityExist(lamarPed) then
        DeleteEntity(lamarPed)
        lamarPed = nil
    end
    
    if DoesEntityExist(missionVehicle) then
        DeleteEntity(missionVehicle)
        missionVehicle = nil
    end
    
    isTalking = false
    isInCutscene = false
    
    -- Restaurar controles del jugador
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, false)
    SetEntityInvincible(playerPed, false)
end

-- Eventos
RegisterNetEvent('ws_prologue:client:startLamarDialogue', StartLamarDialogue)

-- Limpieza al detener el recurso
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    CleanupLamar()
end)