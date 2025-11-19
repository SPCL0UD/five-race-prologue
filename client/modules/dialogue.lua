local isDialogueActive = false
local currentDialogue = nil
local dialogueCallback = nil
local conversationHistory = {}
local MAX_HISTORY = 10 -- Máximo de mensajes en el historial
local isGeneratingResponse = false

-- Personalidad y contexto de Lamar
local LAMAR_PERSONA = [[
Eres Lamar Davis, un personaje carismático y callejero de Los Santos. 
- Usas jerga callejera y espanglish naturalmente
- Eres leal a tus amigos pero desconfías de los extraños
- Tienes un sentido del humor único y haces muchos chistes
- Estratega en carreras callejeras
- Siempre estás buscando la próxima gran oportunidad
- Usas frases como "primo", "hermano", "mi pana"
- Tu vocabulario incluye términos como: ride or die, fuego, chido, al tiro, etc.
]]

-- Inicializar el sistema de diálogo
function InitDialogueSystem()
    -- Agregar el mensaje inicial de Lamar
    AddToConversation({
        role = "system",
        content = LAMAR_PERSONA
    })
    
    -- Mensaje de bienvenida
    StartConversation({
        "¡Epa, primo! ¿Qué más? ¿Listo para poner a prueba esa máquina?",
        "Oye, no te había visto por aquí. ¿Vas a participar en la carrera o qué?",
        "Mira nada más quién llegó. ¿Listo para darle duro a la pista, o qué?"
    })
end

-- Función para iniciar una conversación
function StartConversation(openingLines)
    local message = openingLines[math.random(#openingLines)]
    AddToConversation({
        role = "assistant",
        content = message
    })
    
    -- Mostrar el mensaje en la UI
    SendNUIMessage({
        type = 'showDialogue',
        dialogue = {
            speaker = 'Lamar Davis',
            message = message,
            options = nil
        }
    })
    
    -- Activar el micrófono
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'startVoiceChat' })
end

-- Función para procesar la entrada del jugador
function ProcessPlayerInput(text)
    if not text or text:gsub("%s+", "") == "" or isGeneratingResponse then 
        return 
    end
    
    -- Mostrar el mensaje del jugador en la UI
    SendNUIMessage({
        type = 'showDialogue',
        dialogue = {
            speaker = 'Tú',
            message = text,
            isPlayer = true
        }
    })
    
    -- Agregar el mensaje del jugador al historial
    AddToConversation({
        role = "user",
        content = text
    })
    
    -- Generar respuesta de Lamar
    GenerateLamarResponse()
end

-- Función para generar una respuesta de Lamar usando IA
function GenerateLamarResponse()
    if isGeneratingResponse then return end
    isGeneratingResponse = true
    
    -- Mostrar indicador de que Lamar está pensando
    SendNUIMessage({
        type = 'showTypingIndicator',
        isTyping = true
    })
    
    -- Llamar al servidor para generar una respuesta con IA
    TriggerServerEvent('ws_prologue:generateLamarResponse', conversationHistory, function(response)
        -- Agregar la respuesta al historial
        AddToConversation({
            role = "assistant",
            content = response
        })
        
        -- Mostrar la respuesta en la UI
        SendNUIMessage({
            type = 'showDialogue',
            dialogue = {
                speaker = 'Lamar Davis',
                message = response,
                options = nil
            }
        })
        
        -- Reproducir la voz de Lamar
        PlayLamarVoiceLine(response)
        
        isGeneratingResponse = false
        
        -- Ocultar indicador de escritura
        SendNUIMessage({
            type = 'showTypingIndicator',
            isTyping = false
        })
    end)
end

-- Función para reproducir la voz de Lamar (usando texto a voz o audio pregrabado)
function PlayLamarVoiceLine(text)
    -- Aquí podrías integrar un sistema de texto a voz
    -- Por ahora, usaremos un sonido genérico
    PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    
    -- En una implementación real, podrías usar:
    -- 1. Un sistema TTS (Text-to-Speech)
    -- 2. Audio pregrabado para frases comunes
    -- 3. Un sistema de síntesis de voz más avanzado
end

-- Función para agregar mensajes al historial de conversación
function AddToConversation(message)
    table.insert(conversationHistory, message)
    
    -- Mantener el historial manejable
    while #conversationHistory > MAX_HISTORY * 2 do -- *2 porque contamos tanto preguntas como respuestas
        table.remove(conversationHistory, 1)
    end
end

-- Función para mostrar un diálogo con opciones
function ShowDialogue(dialogue, callback)
    if isDialogueActive then return end
    
    isDialogueActive = true
    currentDialogue = dialogue
    dialogueCallback = callback
    
    -- Mostrar la interfaz de diálogo
    SetNuiFocus(true, true)
    SendNUIMessage({
        type = 'showDialogue',
        dialogue = {
            speaker = 'Lamar Davis',
            message = dialogue.text,
            options = dialogue.options
        }
    })
end

-- Función para mostrar un diálogo simple (sin opciones)
function ShowSimpleDialogue(speaker, text, duration, callback)
    if isDialogueActive then return end
    
    isDialogueActive = true
    
    -- Mostrar la interfaz de diálogo
    SetNuiFocus(false, false)
    SendNUIMessage({
        type = 'showDialogue',
        dialogue = {
            speaker = speaker,
            message = text,
            options = nil
        }
    })
    
    -- Ocultar después de la duración especificada
    if duration then
        Citizen.SetTimeout(duration, function()
            HideDialogue()
            if callback then callback() end
        end)
    end
end

-- Función para ocultar el diálogo
function HideDialogue()
    if not isDialogueActive then return end
    
    SendNUIMessage({
        type = 'hideDialogue'
    })
    
    isDialogueActive = false
    SetNuiFocus(false, false)
end

-- Manejar la selección de opciones
RegisterNUICallback('selectOption', function(data, cb)
    if not isDialogueActive then return end
    
    local option = tonumber(data.option)
    local value = data.value
    
    if dialogueCallback then
        dialogueCallback(option, value)
    end
    
    cb('ok')
end)

-- Manejar el cierre del diálogo
RegisterNUICallback('dialogueEnded', function(data, cb)
    isDialogueActive = false
    SetNuiFocus(false, false)
    
    if dialogueCallback then
        dialogueCallback()
    end
    
    cb('ok')
end)

-- Exportar funciones
export('ShowDialogue', ShowDialogue)
export('ShowSimpleDialogue', ShowSimpleDialogue)
export('HideDialogue', HideDialogue)
