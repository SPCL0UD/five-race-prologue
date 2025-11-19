-- ws_prologue/client/modules/race.lua
local Race = {}

-- Configuración
local Config = {
    Debug = true,
    
    -- Ubicaciones importantes
    RaceStart = vector4(-1277.9, -3012.3, -48.5, 268.8),  -- Ubicación de inicio de la carrera
    LamarPed = 'a_m_y_mexthug_01',
    
    -- Configuración de la carrera
    RaceCheckpoints = {
        vector3(-1277.9, -3012.3, -48.5),  -- Punto de inicio
        vector3(-1041.6, -2738.5, -7.4),   -- Checkpoint 1
        vector3(-809.3, -2340.8, 14.2),    -- Checkpoint 2
        vector3(-1069.4, -2002.9, 12.2),   -- Checkpoint 3
        vector3(-1432.1, -2112.3, 44.6),   -- Checkpoint 4
        vector3(-1492.6, -2617.8, 14.2),   -- Checkpoint 5
        vector3(-1277.9, -3012.3, -48.5)   -- Meta
    },
    
    -- Oponentes de la carrera
    OpponentCars = {
        'elegy', 'sultan', 'sentinel', 'futo', 'blista', 'penumbra'
    },
    
    -- Diálogos de Lamar durante la carrera
    LamarDialogues = {
        start = {
            "¡Vamos, primo! He apostado un pastizal por ti, ¡no me falles!",
            "Recuerda, sé limpio si puedes, pero si hay que jugar sucio, ¡hazlo!"
        },
        crash = {
            "¡Cuidado con el coche, primo! ¡Eso sale de tu bolsillo!",
            "¡¿En qué estabas pensando?! ¡Ese poste no se movió de ahí!",
            "¡Maneja mejor o te bajo de un puente!"
        },
        slow = {
            "¡Pisa ese acelerador, primo! ¡No es un paseo por el parque!",
            "¡Vamos, más rápido! ¡Hasta mi abuela corre más rápido que eso!",
            "¡Si sigues así, nos van a adelantar hasta los peatones!"
        },
        good = {
            "¡Así se hace, primo! ¡Ese es mi chico!",
            "¡Sigue así y te invito a unas chelas después!",
            "¡Eso es manejar con estilo, carnal!"
        },
        lastLap = "¡Última vuelta, primo! ¡Dale con todo!"
    },
    
    -- Recompensas
    RewardMoney = {min = 15000, max = 25000},  -- Recompensa en efectivo
    ReputationGain = 10  -- Aumento de reputación
}

-- Variables locales
local isRaceActive = false
local currentCheckpoint = 1
local totalCheckpoints = 0
local raceStartTime = 0
local opponents = {}
local lamarPed = nil
local playerVehicle = nil
local blips = {}
local lapsCompleted = 0
local totalLaps = 3
local lastCrashTime = 0
local lastSpeedCommentTime = 0
local lastPosition = 1
local totalRacers = 6  -- Jugador + 5 oponentes

-- Función para depuración
local function debugPrint(...)
    if Config.Debug then
        print('[Race]', ...)
    end
end

-- Función para mostrar notificaciones
local function ShowNotification(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

-- Función para crear un blip
local function CreateBlip(coords, sprite, color, text, scale)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, scale or 0.8)
    SetBlipColour(blip, color)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(text)
    EndTextCommandSetBlipName(blip)
    return blip
end

-- Función para limpiar blips
local function ClearBlips()
    for _, blip in ipairs(blips) do
        RemoveBlip(blip)
    end
    blips = {}
end

-- Función para crear a Lamar
local function CreateLamar()
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    
    -- Cargar modelo de Lamar
    local model = GetHashKey(Config.LamarPed)
    RequestModel(model)
    while not HasModelLoaded(model) do
        Citizen.Wait(0)
    end
    
    -- Crear el ped de Lamar
    lamarPed = CreatePed(4, model, playerCoords.x, playerCoords.y, playerCoords.z - 1.0, 0.0, true, true)
    SetEntityAsMissionEntity(lamarPed, true, true)
    SetBlockingOfNonTemporaryEvents(lamarPed, true)
    SetPedFleeAttributes(lamarPed, 0, 0)
    
    -- Configurar relaciones
    SetRelationshipBetweenGroups(1, GetHashKey("PLAYER"), GetHashKey("PLAYER"))
    SetRelationshipBetweenGroups(1, GetHashKey("PLAYER"), GetHashKey("MISSION2"))
    SetRelationshipBetweenGroups(1, GetHashKey("MISSION2"), GetHashKey("PLAYER"))
    
    return lamarPed
end

-- Función para que Lamar entre al vehículo
local function LamarEnterVehicle(vehicle, seat)
    if not DoesEntityExist(lamarPed) then return end
    
    local ped = lamarPed
    local maxSeats = GetVehicleMaxNumberOfPassengers(vehicle)
    
    if not seat then
        -- Encontrar asiento vacío
        for i = -1, maxSeats do
            if IsVehicleSeatFree(vehicle, i) then
                seat = i
                break
            end
        end
    end
    
    if seat then
        TaskEnterVehicle(ped, vehicle, -1, seat, 2.0, 1, 0)
        SetPedIntoVehicle(ped, vehicle, seat)
    end
end

-- Función para que Lamar hable
local function LamarSay(dialogueType, force)
    if not isRaceActive or not lamarPed or not force and math.random() > 0.3 then return end
    
    local dialogues = Config.LamarDialogues[dialogueType]
    if not dialogues then return end
    
    local text = type(dialogues) == 'table' and dialogues[math.random(#dialogues)] or dialogues
    
    -- Mostrar diálogo de Lamar
    TriggerEvent('ws_prologue:showDialogue', {
        text = text,
        speaker = "Lamar"
    })
    
    -- Hacer que Lamar gesticule
    RequestAnimDict("mp_facial")
    while not HasAnimDictLoaded("mp_facial") do
        Citizen.Wait(0)
    end
    TaskPlayAnim(lamarPed, "mp_facial", "mic_chatter", 8.0, -8, -1, 49, 0, 0, 0, 0)
    
    -- Detener la animación después de un tiempo
    Citizen.SetTimeout(3000, function()
        if DoesEntityExist(lamarPed) then
            ClearPedTasks(lamarPed)
        end
    end)
end

-- Función para crear vehículos de los oponentes
local function CreateOpponents()
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local startPositions = {
        vector4(-1280.0, -3015.0, -48.4, 270.0),
        vector4(-1275.0, -3015.0, -48.4, 270.0),
        vector4(-1270.0, -3015.0, -48.4, 270.0),
        vector4(-1280.0, -3009.0, -48.4, 270.0),
        vector4(-1275.0, -3009.0, -48.4, 270.0)
    }
    
    for i = 1, 5 do
        local model = GetHashKey(Config.OpponentCars[math.random(#Config.OpponentCars)])
        RequestModel(model)
        while not HasModelLoaded(model) do
            Citizen.Wait(0)
        end
        
        local pos = startPositions[i] or vector4(
            playerCoords.x + math.random(-10, 10),
            playerCoords.y + math.random(-10, 10),
            playerCoords.z,
            math.random(0, 359)
        )
        
        local vehicle = CreateVehicle(model, pos.x, pos.y, pos.z, pos.w, true, true)
        SetEntityAsMissionEntity(vehicle, true, true)
        SetVehicleOnGroundProperly(vehicle)
        
        -- Configurar conductor IA
        local driverPed = CreatePedInsideVehicle(vehicle, 6, model, -1, true, false)
        SetEntityAsMissionEntity(driverPed, true, true)
        SetBlockingOfNonTemporaryEvents(driverPed, true)
        SetPedFleeAttributes(driverPed, 0, 0)
        SetPedIntoVehicle(driverPed, vehicle, -1)
        
        -- Configurar IA del conductor
        TaskVehicleDriveToCoordLongrange(
            driverPed, 
            vehicle, 
            Config.RaceCheckpoints[1].x, 
            Config.RaceCheckpoints[1].y, 
            Config.RaceCheckpoints[1].z, 
            30.0, 
            1074528293,  -- Modo de conducción
            5.0
        )
        
        -- Guardar referencia
        table.insert(opponents, {
            vehicle = vehicle,
            driver = driverPed,
            currentCheckpoint = 1,
            position = i
        })
    end
end

-- Función para actualizar la posición de los corredores
local function UpdateRacePositions()
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local playerCheckpoint = currentCheckpoint
    local playerDistance = #(playerCoords - Config.RaceCheckpoints[playerCheckpoint])
    
    -- Actualizar posiciones de los oponentes
    for i, opponent in ipairs(opponents) do
        if DoesEntityExist(opponent.vehicle) then
            local vehCoords = GetEntityCoords(opponent.vehicle)
            local targetCheckpoint = opponent.currentCheckpoint
            local distance = #(vehCoords - Config.RaceCheckpoints[targetCheckpoint])
            
            -- Actualizar checkpoint si es necesario
            if distance < 15.0 then
                opponent.currentCheckpoint = (opponent.currentCheckpoint % #Config.RaceCheckpoints) + 1
                
                -- Actualizar ruta del oponente
                TaskVehicleDriveToCoordLongrange(
                    opponent.driver,
                    opponent.vehicle,
                    Config.RaceCheckpoints[opponent.currentCheckpoint].x,
                    Config.RaceCheckpoints[opponent.currentCheckpoint].y,
                    Config.RaceCheckpoints[opponent.currentCheckpoint].z,
                    30.0,
                    1074528293,
                    5.0
                )
            end
            
            -- Calcular posición relativa
            if opponent.currentCheckpoint > playerCheckpoint or 
               (opponent.currentCheckpoint == playerCheckpoint and distance < playerDistance) then
                opponent.position = i
            else
                opponent.position = i + 1
            end
        end
    end
    
    -- Ordenar por posición
    table.sort(opponents, function(a, b)
        return a.position < b.position
    end)
    
    -- Encontrar la posición del jugador
    local playerPosition = 1
    for i, opponent in ipairs(opponents) do
        if opponent.currentCheckpoint > playerCheckpoint or 
           (opponent.currentCheckpoint == playerCheckpoint and 
            #(GetEntityCoords(opponent.vehicle) - Config.RaceCheckpoints[playerCheckpoint]) < playerDistance) then
            playerPosition = playerPosition + 1
        end
    end
    
    return playerPosition, #opponents + 1
end

-- Función para limpiar la carrera
local function CleanupRace()
    -- Limpiar vehículos y peds de los oponentes
    for _, opponent in ipairs(opponents) do
        if DoesEntityExist(opponent.vehicle) then
            DeleteEntity(opponent.vehicle)
        end
        if DoesEntityExist(opponent.driver) then
            DeleteEntity(opponent.driver)
        end
    end
    opponents = {}
    
    -- Limpiar a Lamar
    if DoesEntityExist(lamarPed) then
        DeleteEntity(lamarPed)
        lamarPed = nil
    end
    
    -- Limpiar blips
    ClearBlips()
    
    -- Restablecer variables
    isRaceActive = false
    currentCheckpoint = 1
    raceStartTime = 0
    lapsCompleted = 0
    
    -- Mostrar mensaje de finalización
    ShowNotification("¡Carrera finalizada!")
end

-- Función para iniciar la carrera
function StartRace()
    if isRaceActive then return end
    
    local playerPed = PlayerPedId()
    playerVehicle = GetVehiclePedIsIn(playerPed, false)
    
    if not playerVehicle or GetPedInVehicleSeat(playerVehicle, -1) ~= playerPed then
        ShowNotification("Necesitas estar en un vehículo para comenzar la carrera")
        return
    end
    
    -- Iniciar variables de la carrera
    isRaceActive = true
    currentCheckpoint = 1
    totalCheckpoints = #Config.RaceCheckpoints
    raceStartTime = GetGameTimer()
    lapsCompleted = 0
    
    -- Crear a Lamar
    local lamar = CreateLamar()
    LamarEnterVehicle(playerVehicle, 0)  -- Asiento del copiloto
    
    -- Crear oponentes
    CreateOpponents()
    
    -- Mostrar mensaje de inicio
    LamarSay('start', true)
    
    -- Crear blips para los checkpoints
    for i, checkpoint in ipairs(Config.RaceCheckpoints) do
        local blip = CreateBlip(checkpoint, 1, 3, "Checkpoint " .. i, 0.8)
        table.insert(blips, blip)
    end
    
    -- Hilo principal de la carrera
    Citizen.CreateThread(function()
        local lastCheckpointTime = GetGameTimer()
        local lastPositionUpdate = 0
        
        while isRaceActive do
            local playerCoords = GetEntityCoords(playerPed)
            local currentTime = GetGameTimer()
            
            -- Actualizar posiciones cada segundo
            if currentTime - lastPositionUpdate > 1000 then
                lastPosition = UpdateRacePositions()
                lastPositionUpdate = currentTime
                
                -- Mostrar posición actual
                ShowNotification(string.format("Posición: %d/%d", lastPosition, #opponents + 1))
            end
            
            -- Comprobar si el jugador ha pasado por el checkpoint actual
            local currentCP = Config.RaceCheckpoints[currentCheckpoint]
            local distance = #(playerCoords - currentCP)
            
            if distance < 15.0 then
                -- Marcar checkpoint como completado
                ShowNotification(string.format("¡Checkpoint %d/%d completado!", currentCheckpoint, totalCheckpoints))
                
                -- Actualizar checkpoint
                currentCheckpoint = (currentCheckpoint % totalCheckpoints) + 1
                lastCheckpointTime = currentTime
                
                -- Comprobar si es la última vuelta
                if currentCheckpoint == 1 then
                    lapsCompleted = lapsCompleted + 1
                    if lapsCompleted >= totalLaps then
                        -- Carrera completada
                        local finishTime = (currentTime - raceStartTime) / 1000
                        local minutes = math.floor(finishTime / 60)
                        local seconds = math.floor(finishTime % 60)
                        
                        ShowNotification(string.format("¡Carrera completada en %d:%02d!", minutes, seconds))
                        ShowNotification(string.format("Posición final: %d/%d", lastPosition, #opponents + 1))
                        
                        -- Dar recompensa
                        local reward = math.random(Config.RewardMoney.min, Config.RewardMoney.max)
                        TriggerServerEvent('ws_prologue:raceCompleted', reward, lastPosition, #opponents + 1)
                        
                        -- Limpiar
                        CleanupRace()
                        return
                    else
                        LamarSay('lastLap')
                        ShowNotification(string.format("Vuelta %d/%d completada", lapsCompleted, totalLaps))
                    end
                end
            end
            
            -- Comentarios de Lamar basados en la conducción
            local vehicleSpeed = GetEntitySpeed(playerVehicle) * 3.6  -- km/h
            
            -- Comprobar colisiones
            if HasEntityCollidedWithAnything(playerVehicle) and currentTime - lastCrashTime > 5000 then
                lastCrashTime = currentTime
                LamarSay('crash')
            
            -- Comentarios sobre la velocidad
            elseif vehicleSpeed < 30.0 and currentTime - lastSpeedCommentTime > 10000 then
                lastSpeedCommentTime = currentTime
                LamarSay('slow')
            elseif vehicleSpeed > 80.0 and math.random() < 0.1 then
                LamarSay('good')
            end
            
            -- Verificar si el jugador abandonó la carrera
            if currentTime - lastCheckpointTime > 300000 then  -- 5 minutos sin pasar un checkpoint
                ShowNotification("¡Has abandonado la carrera!")
                CleanupRace()
                return
            end
            
            -- Dibujar marcador para el siguiente checkpoint
            local nextCP = Config.RaceCheckpoints[currentCheckpoint]
            DrawMarker(1, nextCP.x, nextCP.y, nextCP.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 
                      10.0, 10.0, 2.0, 0, 255, 0, 100, false, true, 2, false, nil, nil, false)
            
            Citizen.Wait(0)
        end
    end)
end

-- Evento para iniciar la carrera desde otro script
RegisterNetEvent('ws_prologue:startRace')
AddEventHandler('ws_prologue:startRace', function()
    StartRace()
end)

-- Comando para iniciar la carrera (solo para pruebas)
RegisterCommand('startrace', function()
    StartRace()
end, false)

-- Exportar funciones
Race.StartRace = StartRace
Race.CleanupRace = CleanupRace

return Race