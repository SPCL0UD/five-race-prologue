-- ws_prologue/client/modules/car_robbery.lua
local CarRobbery = {}

-- Configuración
local Config = {
    Debug = true,
    
    -- Ubicaciones importantes
    RaceEndPoint = vector3(-1277.9, -3012.3, -48.5),  -- Punto final de la carrera
    GroveStreet = vector3(85.2, -1958.2, 20.8),      -- Grove Street
    SafeHouse = vector3(-211.3, -1324.9, 30.9),      -- Escondite de Lamar
    
    -- Configuración del robo
    PenthouseLocations = {
        {
            coords = vector3(-1451.2, -513.8, 56.9),  -- Penthouse del Casino
            vehicleSpawn = vector4(-1448.5, -510.2, 55.7, 35.0),
            security = {
                peds = 8,
                vehicles = 4,
                heli = true
            }
        },
        {
            coords = vector3(-781.4, 319.7, 216.9),   -- Penthouse Alta St
            vehicleSpawn = vector4(-785.2, 315.8, 216.9, 180.0),
            security = {
                peds = 6,
                vehicles = 3,
                heli = true
            }
        }
    },
    
    -- Vehículos de seguridad
    SecurityVehicles = {
        `mesa3`, `dukes2`, `jb7002`, `kuruma2`, `diablous2`,
        `patriot2`, `technical3`, `annihilator2`
    },
    
    -- Armas de los guardias
    SecurityWeapons = {
        `WEAPON_COMBATPDW`, `WEAPON_ASSAULTRIFLE`,
        `WEAPON_SPECIALCARBINE`, `WEAPON_CARBINERIFLE`
    },
    
    -- Rampas de escape
    EscapeRamps = {
        vector4(-1265.4, -3013.9, -48.5, 0.0),    -- Rampa 1
        vector4(-1096.6, -836.5, 37.7, 300.0),    -- Rampa 2
        vector4(-619.9, -920.9, 23.9, 0.0),       -- Rampa 3
        vector4(409.9, -976.3, 29.4, 0.0),        -- Rampa 4
        vector4(1151.3, -446.5, 66.0, 0.0)        -- Rampa 5
    },
    
    -- Diálogos de Lamar
    Dialogues = {
        race_end = {
            "¡Eso es lo que digo yo! ¡Nadie le gana a mi primo en una carrera!",
            "¡Ja! ¿Ves esa cara de perdedor? ¡Paga, paga, maldito tramposo!"
        },
        police_chase = {
            "¡Mierda, es la policía! ¡Pisa a fondo, primo!",
            "¡No me digas que te asustas por unos cuantos azules! ¡Acelera!"
        },
        grove_street = {
            "¡No, espera! ¡No vayamos a Grove Street! Es una trampa ahí abajo.",
            "¡Cambiemos de planes, primo! ¡Sígueme y te llevo a un lugar mejor!"
        },
        switch_seats = {
            "¡Cambiemos de asiento, yo tomo el volante!",
            "Agarra el arma del cajón, ¡y prepárate para lo que viene!"
        },
        penthouse = {
            "Mira ese Dominator GT, primo. Esa belleza es nuestra esta noche.",
            "Los guardias son profesionales, pero nosotros somos Lamar y tú, ¡los mejores!"
        },
        escape = {
            "¡Sí, eso es! ¡Pisa a fondo que nos siguen los perros!",
            "¡Toma esa rampa, primo! ¡Hagámoslo espectacular!"
        },
        helicopter = {
            "¡Mierda! ¡Helicóptero! ¡Agarra el lanzagranadas!",
            "¡Dispara, dispara! ¡No dejes que nos alcancen!"
        },
        success = {
            "¡Lo logramos, primo! ¡Nadie nos detiene!",
            "Toma el coche, es tuyo. Ya tengo uno igual en casa."
        }
    },
    
    -- Recompensas
    Rewards = {
        money = {min = 50000, max = 100000},
        reputation = 25,
        vehicle = "dominator3"  -- Dominator GT
    }
}

-- Variables locales
local isMissionActive = false
local currentPhase = 0
local targetPenthouse = nil
local stolenVehicle = nil
local securityPeds = {}
local securityVehicles = {}
local heli = nil
local blips = {}
local lamarPed = nil

-- Funciones de utilidad
local function debugPrint(...)
    if Config.Debug then
        print('[CarRobbery]', ...)
    end
end

local function ShowNotification(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

local function ShowHelpNotification(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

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
    table.insert(blips, blip)
    return blip
end

local function ClearBlips()
    for _, blip in ipairs(blips) do
        RemoveBlip(blip)
    end
    blips = {}
end

local function CreateLamar()
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    
    -- Cargar modelo de Lamar
    local model = GetHashKey('a_m_y_mexthug_01')
    RequestModel(model)
    while not HasModelLoaded(model) do
        Citizen.Wait(0)
    end
    
    -- Crear el ped de Lamar
    lamarPed = CreatePed(4, model, playerCoords.x, playerCoords.y, playerCoords.z - 1.0, 0.0, true, true)
    SetEntityAsMissionEntity(lamarPed, true, true)
    SetBlockingOfNonTemporaryEvents(lamarPed, true)
    SetPedFleeAttributes(lamarPed, 0, 0)
    
    return lamarPed
end

local function StartPoliceChase()
    -- Activar la persecución policial
    SetPlayerWantedLevel(PlayerId(), 3, false)
    SetPlayerWantedLevelNow(PlayerId(), false)
    
    -- Añadir vehículos de policía
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    
    for i = 1, 4 do
        local offset = GetOffsetFromEntityInWorldCoords(playerPed, math.random(-20, 20), math.random(50, 100), 0.0)
        local vehicle = CreateVehicle(GetHashKey('police'), offset.x, offset.y, offset.z, 0.0, true, true)
        SetVehicleSiren(vehicle, true)
        SetVehicleEngineOn(vehicle, true, true, false)
        
        local driver = CreatePedInsideVehicle(vehicle, 6, GetHashKey('s_m_y_cop_01'), -1, true, false)
        TaskVehicleChase(driver, vehicle, PlayerPedId())
    end
end

local function StartPenthouseRobbery()
    -- Seleccionar penthouse aleatorio
    targetPenthouse = Config.PenthouseLocations[math.random(#Config.PenthouseLocations)]
    
    -- Crear blip en el penthouse
    CreateBlip(targetPenthouse.coords, 40, 1, "Objetivo: Penthouse", 1.0)
    
    -- Mostrar diálogo de Lamar
    TriggerEvent('ws_prologue:showDialogue', {
        text = Config.Dialogues.penthouse[1],
        speaker = "Lamar"
    })
    
    -- Crear guardias
    for i = 1, targetPenthouse.security.peds do
        local offset = GetOffsetFromEntityInWorldCoords(PlayerPedId(), math.random(-10, 10), math.random(10, 20), 0.0)
        local ped = CreatePed(4, GetHashKey('s_m_m_chemsec_01'), offset.x, offset.y, offset.z, 0.0, true, true)
        
        GiveWeaponToPed(ped, Config.SecurityWeapons[math.random(#Config.SecurityWeapons)], 500, false, true)
        SetPedCombatAttributes(ped, 46, true)
        SetPedCombatAbility(ped, 2)
        SetPedCombatRange(ped, 2)
        SetPedCombatMovement(ped, 3)
        TaskCombatPed(ped, PlayerPedId(), 0, 16)
        
        table.insert(securityPeds, ped)
    end
    
    -- Crear vehículos de seguridad
    for i = 1, targetPenthouse.security.vehicles do
        local offset = GetOffsetFromEntityInWorldCoords(PlayerPedId(), math.random(-20, 20), math.random(50, 100), 0.0)
        local vehicle = CreateVehicle(
            Config.SecurityVehicles[math.random(#Config.SecurityVehicles)],
            offset.x, offset.y, offset.z, 0.0, true, true
        )
        
        -- Personalizar vehículo
        SetVehicleModKit(vehicle, 0)
        ToggleVehicleMod(vehicle, 18, true)  -- Turbo
        SetVehicleMod(vehicle, 11, 3, false) -- Motor nivel 3
        SetVehicleMod(vehicle, 12, 2, false) -- Frenos nivel 2
        SetVehicleMod(vehicle, 13, 2, false) -- Transmisión nivel 2
        SetVehicleMod(vehicle, 15, 3, false) -- Suspensión nivel 3
        SetVehicleColours(vehicle, 0, 0)     -- Color negro
        
        -- Crear conductor
        local driver = CreatePedInsideVehicle(vehicle, 6, GetHashKey('s_m_m_chemsec_01'), -1, true, false)
        TaskVehicleChase(driver, vehicle, PlayerPedId())
        
        table.insert(securityVehicles, {vehicle = vehicle, driver = driver})
    end
    
    -- Crear helicóptero si está habilitado
    if targetPenthouse.security.heli then
        local heliCoords = GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, 0.0, 100.0)
        heli = CreateVehicle(GetHashKey('annihilator2'), heliCoords.x, heliCoords.y, heliCoords.z, 0.0, true, true)
        
        -- Personalizar helicóptero
        SetVehicleModKit(heli, 0)
        SetVehicleEngineOn(heli, true, true, false)
        
        -- Crear piloto y artillero
        local pilot = CreatePedInsideVehicle(heli, 6, GetHashKey('s_m_y_swat_01'), -1, true, false)
        local copilot = CreatePedInsideVehicle(heli, 6, GetHashKey('s_m_y_swat_01'), 0, true, false)
        
        -- Configurar tareas
        TaskHeliMission(
            pilot, heli, 0, 0, 0.0, 4, 10.0, 0, 
            GetEntityCoords(PlayerPedId()).x, 
            GetEntityCoords(PlayerPedId()).y, 
            GetEntityCoords(PlayerPedId()).z + 10.0, 
            4, 50.0, 10.0, -1.0, 0, 15.0, 0, 0
        )
    end
end

local function StartEscapeSequence()
    -- Crear ruta de escape con rampas
    for i, ramp in ipairs(Config.EscapeRamps) do
        CreateBlip(ramp, 1, 5, "Rampa de escape " .. i, 0.8)
    end
    
    -- Crear blip del escondite
    CreateBlip(Config.SafeHouse, 500, 1, "Escondite de Lamar", 1.0)
    
    -- Mostrar diálogo de Lamar
    TriggerEvent('ws_prologue:showDialogue', {
        text = Config.Dialogues.escape[1],
        speaker = "Lamar"
    })
end

local function StartHelicopterSequence()
    -- Crear secuencia del helicóptero
    local playerPed = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(playerPed, false)
    
    -- Forzar secuencia de corte
    DoScreenFadeOut(1000)
    Citizen.Wait(1000)
    
    -- Teletransportar a posición de la secuencia
    local seqPos = vector3(1000.0, -3000.0, 100.0)
    SetEntityCoords(vehicle, seqPos.x, seqPos.y, seqPos.z)
    SetEntityHeading(vehicle, 0.0)
    
    -- Crear helicóptero enemigo
    local heliPos = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, 50.0, 10.0)
    local enemyHeli = CreateVehicle(GetHashKey('annihilator2'), heliPos.x, heliPos.y, heliPos.z, 0.0, true, true)
    SetVehicleEngineOn(enemyHeli, true, true, false)
    
    -- Crear piloto y artillero
    local pilot = CreatePedInsideVehicle(enemyHeli, 6, GetHashKey('s_m_y_swat_01'), -1, true, false)
    local copilot = CreatePedInsideVehicle(enemyHeli, 6, GetHashKey('s_m_y_swat_01'), 0, true, false)
    
    -- Configurar tareas
    TaskHeliMission(
        pilot, enemyHeli, 0, 0, 0.0, 4, 10.0, 0, 
        seqPos.x, seqPos.y, seqPos.z + 10.0, 
        4, 50.0, 10.0, -1.0, 0, 15.0, 0, 0
    )
    
    -- Dar arma al jugador
    GiveWeaponToPed(playerPed, GetHashKey('WEAPON_GRENADELAUNCHER'), 10, false, true)
    
    -- Mostrar instrucciones
    ShowHelpNotification("¡Usa el lanzagranadas para derribar el helicóptero!")
    
    -- Esperar a que el jugador derribe el helicóptero
    while DoesEntityExist(enemyHeli) do
        Citizen.Wait(0)
    end
    
    -- Continuar con la misión
    DoScreenFadeIn(1000)
end

local function CompleteMission()
    -- Recompensar al jugador
    local reward = math.random(Config.Rewards.money.min, Config.Rewards.money.max)
    TriggerServerEvent('ws_prologue:completeMission', 'car_robbery', reward, Config.Rewards.reputation)
    
    -- Mostrar diálogo final de Lamar
    TriggerEvent('ws_prologue:showDialogue', {
        text = Config.Dialogues.success[1],
        speaker = "Lamar"
    })
    
    -- Limpiar todo
    if stolenVehicle and DoesEntityExist(stolenVehicle) then
        SetEntityAsNoLongerNeeded(stolenVehicle)
    end
    
    for _, ped in ipairs(securityPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    
    for _, vehData in ipairs(securityVehicles) do
        if DoesEntityExist(vehData.vehicle) then
            DeleteEntity(vehData.vehicle)
        end
        if DoesEntityExist(vehData.driver) then
            DeleteEntity(vehData.driver)
        end
    end
    
    if DoesEntityExist(heli) then
        DeleteEntity(heli)
    end
    
    ClearBlips()
    isMissionActive = false
    currentPhase = 0
end

-- Función principal para iniciar la misión
function StartCarRobbery()
    if isMissionActive then return end
    
    isMissionActive = true
    currentPhase = 1
    
    -- Crear a Lamar
    local lamar = CreateLamar()
    
    -- Iniciar secuencia de la carrera
    Citizen.CreateThread(function()
        while isMissionActive do
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed)
            
            if currentPhase == 1 then -- Carrera terminada, policía aparece
                -- Mostrar diálogo de Lamar
                TriggerEvent('ws_prologue:showDialogue', {
                    text = Config.Dialogues.race_end[1],
                    speaker = "Lamar"
                })
                
                -- Iniciar persecución policial
                StartPoliceChase()
                currentPhase = 2
                
            elseif currentPhase == 2 then -- Huida inicial
                -- Verificar si el jugador está cerca de Grove Street
                if #(playerCoords - Config.GroveStreet) < 100.0 then
                    -- Mostrar diálogo de Lamar sobre Grove Street
                    TriggerEvent('ws_prologue:showDialogue', {
                        text = Config.Dialogues.grove_street[1],
                        speaker = "Lamar"
                    })
                    
                    -- Cambio de asientos
                    local vehicle = GetVehiclePedIsIn(playerPed, false)
                    if vehicle ~= 0 then
                        TaskLeaveVehicle(playerPed, vehicle, 0)
                        TaskEnterVehicle(lamar, vehicle, -1, -1, 2.0, 1, 0)
                        TaskEnterVehicle(playerPed, vehicle, -1, 0, 2.0, 1, 0)
                        
                        -- Dar arma al jugador
                        GiveWeaponToPed(playerPed, GetHashKey('WEAPON_PISTOL_MK2'), 100, false, true)
                        
                        currentPhase = 3
                    end
                end
                
            elseif currentPhase == 3 then -- Robo del penthouse
                StartPenthouseRobbery()
                currentPhase = 4
                
            elseif currentPhase == 4 then -- Secuencia de escape
                StartEscapeSequence()
                currentPhase = 5
                
            elseif currentPhase == 5 then -- Secuencia del helicóptero
                StartHelicopterSequence()
                currentPhase = 6
                
            elseif currentPhase == 6 then -- Llegada al escondite
                if #(playerCoords - Config.SafeHouse) < 20.0 then
                    CompleteMission()
                end
            end
            
            Citizen.Wait(1000)
        end
    end)
end

-- Evento para iniciar la misión desde otro script
RegisterNetEvent('ws_prologue:startCarRobbery')
AddEventHandler('ws_prologue:startCarRobbery', function()
    StartCarRobbery()
end)

-- Comando para iniciar la misión (solo para pruebas)
RegisterCommand('startrobbery', function()
    StartCarRobbery()
end, false)

-- Exportar funciones
CarRobbery.StartMission = StartCarRobbery
CarRobbery.Cleanup = function()
    isMissionActive = false
    currentPhase = 0
    ClearBlips()
    
    -- Limpiar entidades
    if stolenVehicle and DoesEntityExist(stolenVehicle) then
        DeleteEntity(stolenVehicle)
    end
    
    for _, ped in ipairs(securityPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    
    for _, vehData in ipairs(securityVehicles) do
        if DoesEntityExist(vehData.vehicle) then
            DeleteEntity(vehData.vehicle)
        end
        if DoesEntityExist(vehData.driver) then
            DeleteEntity(vehData.driver)
        end
    end
    
    if DoesEntityExist(heli) then
        DeleteEntity(heli)
    end
    
    if DoesEntityExist(lamarPed) then
        DeleteEntity(lamarPed)
    end
    
    securityPeds = {}
    securityVehicles = {}
end

return CarRobbery