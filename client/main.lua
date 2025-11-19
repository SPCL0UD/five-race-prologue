-- Variables locales
local isInPrologue = false
local currentMission = 0
local playerData = {}
local spawnedPeds = {}
local spawnedVehicles = {}
local blips = {}
local isTransitioning = false

-- Inicialización
CreateThread(function()
    -- Esperar a que el jugador esté listo
    while not NetworkIsPlayerActive(PlayerId()) do
        Wait(500)
    end

    -- Esperar a que el framework esté listo
    while not exports['ws-framework'] do
        Wait(1000)
    end

    -- Esperar a que el jugador esté completamente cargado
    while not IsPlayerSwitchInProgress() and GetIsLoadingScreenActive() do
        Wait(100)
    end

    -- Verificar si el jugador debe iniciar el prólogo
    TriggerServerEvent('ws_prologue:server:checkPrologueStatus')
end)

-- Evento para iniciar el prólogo
RegisterNetEvent('ws_prologue:client:startPrologue')
AddEventHandler('ws_prologue:client:startPrologue', function()
    if isInPrologue then return end
    
    isInPrologue = true
    currentMission = 1
    
    -- Configurar el jugador para el prólogo
    SetupPlayerForPrologue()
    
    -- Iniciar la secuencia del aeropuerto
    TriggerEvent('ws_prologue:client:startAirportSequence')
    
    -- Mostrar notificación de bienvenida
    exports['ws-framework']:Notify('Bienvenido a Los Santos', 'Sigue las instrucciones en pantalla para completar el prólogo.', 'info')
    
    -- Crear blips en el mapa
    CreateMissionBlips()
end)

-- Función para configurar al jugador para el prólogo
function SetupPlayerForPrologue()
    local playerPed = PlayerPedId()
    
    -- Congelar al jugador temporalmente
    FreezeEntityPosition(playerPed, true)
    SetEntityInvincible(playerPed, true)
    
    -- Desactivar HUD temporalmente
    if exports['ws-framework'] then
        exports['ws-framework']:SetHudVisible(false)
    end
    
    -- Configurar el clima y la hora
    NetworkOverrideClockTime(12, 0, 0)
    ClearOverrideWeather()
    SetWeatherTypePersist('CLEAR')
    SetWeatherTypeNow('CLEAR')
    SetWeatherTypeNowPersist('CLEAR')
    
    -- Esperar un momento antes de continuar
    Citizen.Wait(2000)
end

-- Función para crear blips de misión
function CreateMissionBlips()
    -- Eliminar blips existentes
    RemoveMissionBlips()
    
    -- Crear blips según la misión actual
    local location = Config.Locations[GetCurrentMissionLocation()]
    if location and location.blip then
        local blip = AddBlipForCoord(location.coords.x, location.coords.y, location.coords.z)
        SetBlipSprite(blip, location.blip.sprite or 1)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, location.blip.scale or 0.8)
        SetBlipColour(blip, location.blip.color or 3)
        SetBlipAsShortRange(blip, false)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString(location.blip.label or "Objetivo")
        EndTextCommandSetBlipName(blip)
        table.insert(blips, blip)
    end
end

-- Función para obtener la ubicación de la misión actual
function GetCurrentMissionLocation()
    local locations = {
        [1] = "airport",
        [2] = "carTheft",
        [3] = "dropOff",
        [4] = "lscustom",
        [5] = "race",
        [6] = "groveStreet"
    }
    return locations[currentMission]
end

-- Función para eliminar blips
function RemoveMissionBlips()
    for _, blip in ipairs(blips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    blips = {}
end

-- Función para avanzar a la siguiente misión
function NextMission()
    if isTransitioning then return end
    isTransitioning = true
    
    currentMission = currentMission + 1
    
    -- Verificar si se completó el prólogo
    if currentMission > 6 then
        FinishPrologue()
        isTransitioning = false
        return
    end
    
    -- Actualizar blips
    CreateMissionBlips()
    
    -- Ejecutar lógica específica de la misión
    local missionEvents = {
        [2] = 'ws_prologue:client:startCarTheft',
        [3] = 'ws_prologue:client:startLSCustom',
        [4] = 'ws_prologue:client:startRace',
        [5] = 'ws_prologue:client:goToGroveStreet'
    }
    
    if missionEvents[currentMission] then
        TriggerEvent(missionEvents[currentMission])
    end
    
    isTransitioning = false
end

-- Función para finalizar el prólogo
function FinishPrologue()
    isInPrologue = false
    
    -- Limpiar entidades
    for _, ped in ipairs(spawnedPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    
    for _, vehicle in ipairs(spawnedVehicles) do
        if DoesEntityExist(vehicle) then
            DeleteEntity(vehicle)
        end
    end
    
    -- Limpiar blips
    RemoveMissionBlips()
    
    -- Restaurar al jugador
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, false)
    SetEntityInvincible(playerPed, false)
    
    -- Reactivar HUD
    if exports['ws-framework'] then
        exports['ws-framework']:SetHudVisible(true)
    end
    
    -- Notificar al servidor
    TriggerServerEvent('ws_prologue:server:completePrologue')
    
    -- Mostrar mensaje de finalización
    exports['ws-framework']:Notify('¡Prólogo completado!', 'Bienvenido a Los Santos. ¡Disfruta tu estancia!', 'success')
end

-- Función para mostrar diálogo
function ShowDialog(messages, cb)
    if not messages then return end
    
    -- Convertir a tabla si es un string
    if type(messages) == 'string' then
        messages = {messages}
    end
    
    -- Mostrar cada mensaje
    Citizen.CreateThread(function()
        for _, message in ipairs(messages) do
            if Config.UI.showSubtitles then
                exports['ws-framework']:ShowSubtitle(message, 5000)
            end
            Wait(5000) -- Mostrar cada mensaje por 5 segundos
        end
        
        if cb then 
            cb() 
        end
    end)
end

-- Función para crear un vehículo
function CreateMissionVehicle(model, coords, heading, cb)
    local hash = GetHashKey(model)
    RequestModel(hash)
    
    while not HasModelLoaded(hash) do
        Wait(10)
    end
    
    local vehicle = CreateVehicle(hash, coords.x, coords.y, coords.z, heading, true, false)
    local id = NetworkGetNetworkIdFromEntity(vehicle)
    
    SetNetworkIdExistsOnAllMachines(id, true)
    SetNetworkIdCanMigrate(id, true)
    SetVehicleHasBeenOwnedByPlayer(vehicle, true)
    SetVehicleNeedsToBeHotwired(vehicle, false)
    SetVehRadioStation(vehicle, 'OFF')
    
    -- Configurar como vehículo de misión
    SetEntityAsMissionEntity(vehicle, true, true)
    
    table.insert(spawnedVehicles, vehicle)
    
    if cb then 
        cb(vehicle) 
    end
    
    return vehicle
end

-- Función para crear un PNJ
function CreateMissionPed(model, coords, heading, cb)
    local hash = GetHashKey(model)
    RequestModel(hash)
    
    while not HasModelLoaded(hash) do
        Wait(10)
    end
    
    local ped = CreatePed(4, hash, coords.x, coords.y, coords.z, heading, false, true)
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedFleeAttributes(ped, 0, 0)
    SetPedCombatAttributes(ped, 46, true)
    
    table.insert(spawnedPeds, ped)
    
    if cb then 
        cb(ped) 
    end
    
    return ped
end

-- Función para teletransportar al jugador
function TeleportPlayer(coords, heading)
    local ped = PlayerPedId()
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    SetEntityHeading(ped, heading or coords.w or 0.0)
end

-- Función para limpiar el área
function ClearAreaOfPeds(x, y, z, radius)
    ClearAreaOfPeds(x, y, z, radius, 1)
    ClearAreaOfVehicles(x, y, z, radius, false, false, false, false, false)
    ClearAreaOfEverything(x, y, z, radius, false, false, false, false, false, false)
end

-- Exportar funciones
exports('IsInPrologue', function()
    return isInPrologue
end)

-- Eventos
RegisterNetEvent('ws_prologue:client:nextMission', NextMission)
RegisterNetEvent('ws_prologue:client:finishPrologue', FinishPrologue)

-- Manejar la desconexión
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    
    -- Limpiar todo al detener el recurso
    for _, ped in ipairs(spawnedPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    
    for _, vehicle in ipairs(spawnedVehicles) do
        if DoesEntityExist(vehicle) then
            DeleteEntity(vehicle)
        end
    end
    
    RemoveMissionBlips()
end)