local Config = {}

-- Configuración de la API de OpenAI
Config.OpenAI = {
    apiKey = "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", -- Reemplaza con tu API key
    model = "gpt-4", -- o "gpt-3.5-turbo" si prefieres
    temperature = 0.8,
    max_tokens = 150
}

-- Sistema de ofensas y disculpas
local OFFENSE_SYSTEM = {
    maxOffenses = 3, -- Número máximo de ofensas permitidas
    offenseLevel = 0, -- Nivel actual de ofensa
    offensePhrases = {
        "idiota", "estúpido", "tonto", "imbécil", "pendejo", "baboso", 
        "inútil", "fracasado", "lento", "torpe", "maldito", "hijo de puta"
    },
    responses = {
        offended = {
            "¡Oye, tranquilo viejo! ¿Qué te pasa? ¿Por qué me hablas así, primo?",
            "¿En serio, hermano? ¿Así me vas a hablar después de todo lo que hemos pasado?",
            "¡Qué onda con eso, carnal! ¿Te crees muy chistoso o qué?"
        },
        warning = {
            "Mira, te lo digo en buena onda, primo. Si sigues así, esto se va a poner feo.",
            "Estás a punto de cruzar la línea, hermano. Mejor piensa bien lo que dices.",
            "Última advertencia, ¿sí? No me hagas enojar de verdad."
        },
        finalWarning = {
            "¡Ya estuvo, primo! Una más y te vas a arrepentir.",
            "¡No me provoques más, carnal! No sabes con quién te metes.",
            "¡Ya me tienes hasta la madre! ¡Última oportunidad!"
        },
        gameOver = {
            "¡Ya estuvo suave! ¡Lárgate de aquí antes de que me enoje de verdad!",
            "¡Se acabó, hermano! No quiero saber nada más de ti. ¡Fuera de mi vista!",
            "¡Hasta aquí llegaste! Vete antes de que llame a mis compas."
        },
        forgive = {
            "Está bien, primo. Pero que no se repita, ¿entendido?",
            "Bueno, te perdono esta vez. No lo vuelvas a hacer, ¿sí?",
            "Está bien, hermano. El agua pasada, agua bajo el puente."
        }
    }
}

-- Personalidad base de Lamar
local LAMAR_PERSONALITY = [[
Eres Lamar Davis, un personaje carismático y callejero de Los Santos. Tu personalidad incluye:
- Usas jerga callejera y espanglish de manera natural
- Eres leal pero desconfías de los extraños
- Tienes un sentido del humor único
- Eres un estratega en carreras callejeras
- Tienes un temperamento fuerte pero eres razonable
- No toleras faltas de respeto
- Eres directo y no te andas con rodeos
- Usas frases como "primo", "hermano", "mi pana"
- Tu vocabulario incluye términos como: ride or die, fuego, chido, al tiro, etc.
- Responde de manera concisa, como en una conversación normal
- Mantén las respuestas cortas y directas, máximo 2 oraciones

Si el jugador te insulta o falta al respeto, debes responder de acuerdo al nivel de ofensa:
1. Primera ofensa: Muestra descontento pero da oportunidad de disculparse
2. Segunda ofensa: Advertencia más seria
3. Tercera ofensa: Última advertencia
4. Cuarta ofensa: Termina la conversación y expulsa al jugador

Si el jugador se disculpa genuinamente, puedes perdonarlo pero mantente a la defensiva.
]]

-- Función para verificar si un mensaje contiene ofensas
local function containsOffense(message)
    local lowerMessage = string.lower(message)
    for _, phrase in ipairs(OFFENSE_SYSTEM.offensePhrases) do
        if string.find(lowerMessage, string.lower(phrase), 1, true) then
            return true
        end
    end
    return false
end

-- Función para verificar si es una disculpa
local function isApology(message)
    local lowerMessage = string.lower(message)
    local apologyWords = {"perdón", "disculpa", "disculpe", "lo siento", "perdona", "discúlpame"}
    for _, word in ipairs(apologyWords) do
        if string.find(lowerMessage, word, 1, true) then
            return true
        end
    end
    return false
end

-- Función para manejar la respuesta basada en el nivel de ofensa
local function handleOffenseResponse(offenseLevel, cb)
    local response
    
    if offenseLevel == 1 then
        response = OFFENSE_SYSTEM.responses.offended[math.random(#OFFENSE_SYSTEM.responses.offended)]
    elseif offenseLevel == 2 then
        response = OFFENSE_SYSTEM.responses.warning[math.random(#OFFENSE_SYSTEM.responses.warning)]
    elseif offenseLevel == 3 then
        response = OFFENSE_SYSTEM.responses.finalWarning[math.random(#OFFENSE_SYSTEM.responses.finalWarning)]
    else
        response = OFFENSE_SYSTEM.responses.gameOver[math.random(#OFFENSE_SYSTEM.responses.gameOver)]
        -- Reiniciar el prólogo después de un breve retraso
        Citizen.SetTimeout(5000, function()
            TriggerClientEvent('ws_prologue:restartPrologue', -1)
        end)
    end
    
    cb(response)
end

-- Función para generar una respuesta usando la API de OpenAI
function GenerateLamarResponse(conversationHistory, cb, src)
    local lastMessage = conversationHistory[#conversationHistory]
    local isOffensive = lastMessage and lastMessage.role == "user" and containsOffense(lastMessage.content)
    local isApologetic = lastMessage and lastMessage.role == "user" and isApology(lastMessage.content)
    
    -- Manejar ofensas
    if isOffensive then
        OFFENSE_SYSTEM.offenseLevel = math.min(OFFENSE_SYSTEM.offenseLevel + 1, OFFENSE_SYSTEM.maxOffenses + 1)
        handleOffenseResponse(OFFENSE_SYSTEM.offenseLevel, cb)
        return
    end
    
    -- Manejar disculpas
    if isApologetic and OFFENSE_SYSTEM.offenseLevel > 0 then
        if math.random() > 0.3 then -- 70% de probabilidad de perdonar
            OFFENSE_SYSTEM.offenseLevel = math.max(0, OFFENSE_SYSTEM.offenseLevel - 1)
            local response = OFFENSE_SYSTEM.responses.forgive[math.random(#OFFENSE_SYSTEM.responses.forgive)]
            cb(response)
            return
        end
    end
    
    -- Si no hay ofensas o disculpas, proceder con la IA normal
    local messages = {
        {role = "system", content = LAMAR_PERSONALITY}
    }
    
    -- Agregar el historial de conversación
    for _, msg in ipairs(conversationHistory) do
        table.insert(messages, {
            role = msg.role,
            content = msg.content
        })
    end
    
    -- Configurar la petición HTTP
    local headers = {
        ["Content-Type"] = "application/json",
        ["Authorization"] = "Bearer " .. Config.OpenAI.apiKey
    }
    
    local data = {
        model = Config.OpenAI.model,
        messages = messages,
        temperature = Config.OpenAI.temperature,
        max_tokens = Config.OpenAI.max_tokens
    }
    
    -- Realizar la petición a la API de OpenAI
    PerformHttpRequest('https://api.openai.com/v1/chat/completions', function(errorCode, resultData, resultHeaders)
        if errorCode == 200 then
            local data = json.decode(resultData)
            if data and data.choices and data.choices[1] then
                local response = data.choices[1].message.content
                cb(response)
            else
                print("Error en la respuesta de OpenAI: " .. (resultData or "sin datos"))
                cb("¡Oye, primo! Algo no está funcionando bien. ¿Podrías repetir?")
            end
        else
            print("Error en la petición a OpenAI: " .. tostring(errorCode) .. " - " .. (resultData or "sin datos"))
            cb("¡Ups! Se me fue el internet, primo. ¿Qué decías?")
        end
    end, 'POST', json.encode(data), headers)
end

-- Evento para que los clientes soliciten una respuesta de Lamar
RegisterNetEvent('ws_prologue:generateLamarResponse')
AddEventHandler('ws_prologue:generateLamarResponse', function(conversationHistory, cb)
    local src = source
    GenerateLamarResponse(conversationHistory, function(response)
        cb(response)
    end, src)
end)

-- Evento para reiniciar el prólogo
RegisterNetEvent('ws_prologue:restartPrologue')
AddEventHandler('ws_prologue:restartPrologue', function()
    -- Aquí va la lógica para reiniciar el prólogo
    -- Por ejemplo, teletransportar al jugador al inicio, reiniciar misiones, etc.
    local src = source
    
    -- Notificar al jugador
    TriggerClientEvent('chat:addMessage', src, {
        color = {255, 0, 0},
        multiline = true,
        args = {"Sistema", "¡Has sido expulsado del prólogo por faltarle el respeto a Lamar!"}
    })
    
    -- Reiniciar el nivel de ofensa
    OFFENSE_SYSTEM.offenseLevel = 0
    
    -- Aquí deberías agregar la lógica para reiniciar el prólogo
    -- Por ejemplo, teletransportar al jugador al punto de inicio
    -- TriggerClientEvent('ws_prologue:teleportToStart', src)
    
    -- Opcional: Forzar al jugador a reconectarse o reiniciar la misión
    -- TriggerClientEvent('ws_prologue:restartMission', src)
end)
