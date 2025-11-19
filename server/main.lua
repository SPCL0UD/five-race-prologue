-- Tabla para rastrear el estado del prólogo de los jugadores
local playersCompletedPrologue = {}

-- Evento cuando un jugador se conecta
AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
    local src = source
    local playerId = GetPlayerIdentifier(src, 0)  -- O tu método de identificación
    
    -- Verificar si el jugador ya completó el prólogo
    if not playersCompletedPrologue[playerId] then
        -- Esperar a que el jugador cargue
        Citizen.CreateThread(function()
            while not GetPlayerName(src) do
                Citizen.Wait(1000)
            end
            
            -- Iniciar el prólogo automáticamente
            TriggerClientEvent('ws_prologue:client:startPrologue', src)
        end)
    end
end)

-- Evento para marcar el prólogo como completado
RegisterNetEvent('ws_prologue:server:completePrologue')
AddEventHandler('ws_prologue:server:completePrologue', function()
    local src = source
    local playerId = GetPlayerIdentifier(src, 0)
    
    -- Marcar como completado
    playersCompletedPrologue[playerId] = true
    
    -- Otorgar recompensas (ajusta según tu framework)
    if exports['ws-framework'] then
        exports['ws-framework']:AddMoney(src, Config.Rewards.money, 'bank')
        exports['ws-framework']:AddItem(src, Config.Rewards.car, 1)
    end
    
    -- Guardar el progreso (implementa según tu sistema)
    SavePlayerData(src)
end)

-- Función para guardar el progreso (personaliza según tu sistema)
function SavePlayerData(source)
    local playerId = GetPlayerIdentifier(source, 0)
    -- Implementa la lógica de guardado aquí
end

-- Función para verificar si un jugador completó el prólogo
function HasCompletedPrologue(source)
    local playerId = GetPlayerIdentifier(source, 0)
    return playersCompletedPrologue[playerId] or false
end

-- Exportar función para otros recursos
exports('HasCompletedPrologue', HasCompletedPrologue)

-- Cargar datos guardados al iniciar el recurso
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    print('^2[PROLOGO] ^7Sistema de prólogo cargado correctamente^7')
end)