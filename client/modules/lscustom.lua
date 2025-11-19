-- ws_prologue/client/modules/lscustom.lua
local LSCustom = {}

-- Configuración
local Config = {
    Debug = false,
    PriceMultiplier = 1.0, -- Multiplicador de precios
    DefaultColors = {
        primary = {r = 255, g = 0, b = 0},     -- Rojo
        secondary = {r = 0, g = 0, b = 255},   -- Azul
        pearl = {r = 255, g = 255, b = 255}    -- Blanco perla
    }
}

-- Variables locales
local isMenuOpen = false
local currentVehicle = nil
local originalMods = {}
local currentMods = {}
local currentCategory = 'main'
local categories = {
    {name = 'main', label = 'Menú Principal', icon = 'home'},
    {name = 'performance', label = 'Rendimiento', icon = 'tachometer-alt'},
    {name = 'cosmetic', label = 'Apariencia', icon = 'spray-can'},
    {name = 'wheels', label = 'Neumáticos', icon = 'tire'},
    {name = 'lights', label = 'Luces', icon = 'lightbulb'},
    {name = 'paint', label = 'Pintura', icon = 'fill-drip'}
}

-- Función para depuración
local function debugPrint(...)
    if Config.Debug then
        print('[LSCustom]', ...)
    end
end

-- Verificar si el jugador está en un vehículo
local function IsPlayerInVehicle()
    local playerPed = PlayerPedId()
    return IsPedInAnyVehicle(playerPed, false)
end

-- Obtener modificaciones actuales del vehículo
local function GetCurrentVehicleMods(vehicle)
    local mods = {
        colors = {},
        mods = {},
        extras = {},
        wheels = {},
        windows = {},
        tyres = {}
    }
    
    -- Colores
    local colorPrimary, colorSecondary = GetVehicleColours(vehicle)
    local pearlColor, wheelColor = GetVehicleExtraColours(vehicle)
    
    mods.colors = {
        primary = colorPrimary,
        secondary = colorSecondary,
        pearl = pearlColor,
        wheel = wheelColor
    }
    
    -- Modificaciones
    for i = 0, 49 do
        if DoesExtraExist(vehicle, i) then
            mods.extras[i] = IsVehicleExtraTurnedOn(vehicle, i) == 1
        end
    end
    
    -- Neumáticos
    mods.wheels = {
        type = GetVehicleWheelType(vehicle),
        variation = GetVehicleModVariation(vehicle, 23)
    }
    
    -- Ventanas
    for i = 0, 7 do
        mods.windows[i] = IsVehicleWindowIntact(vehicle, i)
    end
    
    -- Neumáticos reventados
    for i = 0, 5 do
        mods.tyres[i] = IsVehicleTyreBurst(vehicle, i, false)
    end
    
    return mods
end

-- Aplicar modificaciones al vehículo
local function ApplyVehicleMods(vehicle, mods)
    if not DoesEntityExist(vehicle) then return end
    
    -- Aplicar colores
    if mods.colors then
        SetVehicleColours(vehicle, mods.colors.primary, mods.colors.secondary)
        SetVehicleExtraColours(vehicle, mods.colors.pearl, mods.colors.wheel)
    end
    
    -- Aplicar modificaciones
    if mods.mods then
        for modType, modIndex in pairs(mods.mods) do
            SetVehicleMod(vehicle, modType, modIndex, false)
        end
    end
    
    -- Aplicar extras
    if mods.extras then
        for extraId, enabled in pairs(mods.extras) do
            SetVehicleExtra(vehicle, extraId, enabled and 0 or 1)
        end
    end
    
    -- Aplicar neumáticos
    if mods.wheels then
        SetVehicleWheelType(vehicle, mods.wheels.type)
        SetVehicleMod(vehicle, 23, mods.wheels.variation, false)
    end
    
    -- Aplicar ventanas
    if mods.windows then
        for windowId, intact in pairs(mods.windows) do
            if not intact then
                SmashVehicleWindow(vehicle, windowId)
            end
        end
    end
    
    -- Aplicar neumáticos reventados
    if mods.tyres then
        for tyreId, burst in pairs(mods.tyres) do
            if burst then
                SetVehicleTyreBurst(vehicle, tyreId, false, 1000.0)
            end
        end
    end
end

-- Menú principal de LSCustom
local function OpenLSCustomMenu()
    if isMenuOpen then return end
    
    local playerPed = PlayerPedId()
    if not IsPlayerInVehicle() then
        ShowNotification('Debes estar en un vehículo para usar LSCustom')
        return
    end
    
    currentVehicle = GetVehiclePedIsIn(playerPed, false)
    if GetPedInVehicleSeat(currentVehicle, -1) ~= playerPed then
        ShowNotification('Debes ser el conductor para personalizar el vehículo')
        return
    end
    
    -- Guardar modificaciones originales
    originalMods = GetCurrentVehicleMods(currentVehicle)
    currentMods = deepcopy(originalMods)
    
    -- Abrir menú
    isMenuOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        type = 'openMenu',
        categories = categories
    })
    
    -- Bloquear controles
    CreateThread(function()
        while isMenuOpen do
            DisableControlAction(0, 75, true)  -- Salir del vehículo
            DisableControlAction(0, 71, true)  -- W
            DisableControlAction(0, 72, true)  -- S
            DisableControlAction(0, 63, true)  -- A
            DisableControlAction(0, 64, true)  -- D
            Wait(0)
        end
    end)
end

-- Cerrar menú
local function CloseLSCustomMenu(cancel)
    if not isMenuOpen then return end
    
    -- Restaurar modificaciones si se cancela
    if cancel and DoesEntityExist(currentVehicle) then
        ApplyVehicleMods(currentVehicle, originalMods)
    end
    
    -- Cerrar menú
    isMenuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({
        type = 'closeMenu'
    })
    
    -- Limpiar variables
    currentVehicle = nil
    originalMods = {}
    currentMods = {}
end

-- Comprar mejoras
local function PurchaseUpgrade(upgrade, price)
    -- Verificar si el jugador tiene suficiente dinero
    ESX.TriggerServerCallback('ws_prologue:canAfford', function(canAfford)
        if canAfford then
            -- Aplicar mejora
            if upgrade.type == 'mod' then
                SetVehicleMod(currentVehicle, upgrade.modType, upgrade.modIndex, false)
                currentMods.mods[upgrade.modType] = upgrade.modIndex
            elseif upgrade.type == 'color' then
                -- Aplicar color
            end
            
            -- Notificar al jugador
            ShowNotification('¡Mejora aplicada!')
        else
            ShowNotification('No tienes suficiente dinero')
        end
    end, price)
end

-- Comandos y eventos
RegisterCommand('lscustom', function()
    OpenLSCustomMenu()
end, false)

-- Evento NUI
RegisterNUICallback('closeMenu', function(data, cb)
    CloseLSCustomMenu(data.cancel)
    cb('ok')
end)

RegisterNUICallback('selectCategory', function(data, cb)
    currentCategory = data.category
    -- Cargar opciones de la categoría seleccionada
    cb('ok')
end)

RegisterNUICallback('purchaseUpgrade', function(data, cb)
    PurchaseUpgrade(data.upgrade, data.price)
    cb('ok')
end)

-- Exportar funciones
LSCustom.OpenMenu = OpenLSCustomMenu
LSCustom.CloseMenu = CloseLSCustomMenu

return LSCustom