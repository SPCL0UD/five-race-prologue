let currentDialogue = null;
let currentOptions = [];
let isDialogueActive = false;
let recognition = null;
let isListening = false;
let lastPlayerMessage = '';

// Configuración de personalidad de Lamar
const LAMAR_PERSONALITY = {
    name: 'Lamar Davis',
    style: 'street', // estilo callejero
    mood: 'excited', // emociones: excited, chill, angry, etc.
    relationship: 'friend', // relación con el jugador
    currentTopic: 'race' // tema actual de conversación
};

// Estados de la conversación
const CONVERSATION_STATE = {
    WAITING_FOR_INPUT: 0,
    PROCESSING_RESPONSE: 1,
    SHOWING_OPTIONS: 2
};

let currentState = CONVERSATION_STATE.WAITING_FOR_INPUT;

// Sistema de diálogo con estados
const DIALOGUE_STATES = {
    GREETING: {
        responses: [
            "¡Epa, primo! ¿Qué más? ¿Listo para poner a prueba esa máquina?",
            "Oye, no te había visto por aquí. ¿Vas a participar en la carrera o qué?",
            "Mira nada más quién llegó. ¿Listo para darle duro a la pista, o qué?"
        ],
        nextState: 'RACE_DETAILS'
    },
    RACE_DETAILS: {
        responses: [
            "Mira, es simple: carrera de punto A a punto B, sin reglas. El primero que llegue se lleva el botín.",
            "¿La carrera? Clásico, primo. Desde el centro hasta la playa. El que llegue primero gana el premio gordo.",
            "Es una carrera de verdad, nada de esas tonterías con reglas. Tú corre, gana, y nos repartimos las ganancias."
        ],
        nextState: 'CONFIRMATION'
    },
    CONFIRMATION: {
        responses: [
            "¿Entonces qué dices, primo? ¿Le entras o qué?",
            "No me digas que te da miedo, hermano. ¿Vas a correr o no?",
            "Bueno, ¿qué esperas? ¿Sí o sí?"
        ],
        nextState: 'RACE_START'
    }
};

let currentDialogueState = 'GREETING';

// Inicializar el reconocimiento de voz
function initSpeechRecognition() {
    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    
    if (!SpeechRecognition) {
        console.error('El reconocimiento de voz no es compatible con este navegador');
        return null;
    }
    
    recognition = new SpeechRecognition();
    recognition.continuous = false;
    recognition.interimResults = false;
    recognition.lang = 'es-ES';
    
    recognition.onresult = (event) => {
        const transcript = event.results[0][0].transcript.toLowerCase();
        lastPlayerMessage = transcript;
        processPlayerSpeech(transcript);
    };
    
    recognition.onerror = (event) => {
        console.error('Error en el reconocimiento de voz:', event.error);
        isListening = false;
        updateUI();
    };
    
    recognition.onend = () => {
        isListening = false;
        updateUI();
    };
    
    return recognition;
}

// Procesar el habla del jugador y generar respuesta
function processPlayerSpeech(transcript) {
    // Mostrar lo que dijo el jugador
    const playerMessage = document.createElement('div');
    playerMessage.className = 'player-message';
    playerMessage.textContent = `Tú: ${transcript}`;
    document.getElementById('chat-container').appendChild(playerMessage);
    
    // Encontrar la mejor respuesta
    const response = findBestResponse(transcript);
    
    // Mostrar la respuesta de Lamar
    setTimeout(() => {
        const lamarMessage = document.createElement('div');
        lamarMessage.className = 'lamar-message';
        lamarMessage.textContent = `Lamar: ${response}`;
        document.getElementById('chat-container').appendChild(lamarMessage);
        
        // Hacer scroll al final del chat
        const chatContainer = document.getElementById('chat-container');
        chatContainer.scrollTop = chatContainer.scrollHeight;
        
        // Enviar la respuesta al juego para que Lamar hable
        fetch(`https://${GetParentResourceName()}/lamarSpeak`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ text: response })
        });
    }, 1000);
}

// Encontrar la mejor respuesta basada en las palabras clave
function findBestResponse(transcript) {
    const words = transcript.toLowerCase().split(/\s+/);
    
    // Buscar la respuesta con más coincidencias de palabras clave
    let bestMatch = lamarResponses[lamarResponses.length - 1]; // Respuesta por defecto
    let maxMatches = 0;
    
    lamarResponses.forEach(item => {
        const matches = item.keywords.filter(keyword => 
            words.some(word => word.includes(keyword))
        ).length;
        
        if (matches > maxMatches) {
            maxMatches = matches;
            bestMatch = item;
        }
    });
    
    return bestMatch.response;
}

// Actualizar la interfaz de usuario
function updateUI() {
    const micButton = document.getElementById('mic-button');
    if (micButton) {
        micButton.className = isListening ? 'mic-button active' : 'mic-button';
        micButton.innerHTML = isListening ? '🎤 Escuchando...' : '🎤 Hablar';
    }
}

// Iniciar/Detener el reconocimiento de voz
function toggleSpeechRecognition() {
    if (!recognition) {
        recognition = initSpeechRecognition();
        if (!recognition) return;
    }
    
    if (isListening) {
        recognition.stop();
    } else {
        try {
            recognition.start();
            isListening = true;
            updateUI();
        } catch (e) {
            console.error('Error al iniciar el reconocimiento de voz:', e);
        }
    }
}

// Escuchar mensajes desde el juego
window.addEventListener('message', (event) => {
    const data = event.data;
    
    if (data.type === 'showDialogue') {
        showDialogue(data.dialogue);
    } else if (data.type === 'hideDialogue') {
        hideDialogue();
    } else if (data.type === 'startVoiceChat') {
        initSpeechRecognition();
    }
});

// Función para mostrar un mensaje en el chat
function showDialogue(dialogue) {
    const chatContainer = document.getElementById('chat-container');
    const messageElement = document.createElement('div');
    
    // Configurar el elemento del mensaje
    messageElement.className = `message ${dialogue.isPlayer ? 'player-message' : 'lamar-message'}`;
    
    // Agregar el contenido del mensaje
    messageElement.innerHTML = `
        <div class="message-content">
            <div class="message-sender">${dialogue.speaker}</div>
            <div class="message-text">${dialogue.message}</div>
        </div>
    `;
    
    // Agregar el mensaje al chat
    chatContainer.appendChild(messageElement);
    
    // Hacer scroll al final del chat
    chatContainer.scrollTop = chatContainer.scrollHeight;
    
    // Mostrar el contenedor del chat si está oculto
    const container = document.getElementById('dialogue-container');
    container.classList.add('visible');
    isDialogueActive = true;
}

// Función para mostrar el indicador de que Lamar está escribiendo
function showTypingIndicator(show) {
    const chatContainer = document.getElementById('chat-container');
    let typingIndicator = document.getElementById('typing-indicator');
    
    if (show) {
        if (!typingIndicator) {
            typingIndicator = document.createElement('div');
            typingIndicator.id = 'typing-indicator';
            typingIndicator.className = 'typing-indicator';
            typingIndicator.innerHTML = `
                <div class="typing-dot"></div>
                <div class="typing-dot"></div>
                <div class="typing-dot"></div>
                <span>Lamar está escribiendo...</span>
            `;
            chatContainer.appendChild(typingIndicator);
        }
        chatContainer.scrollTop = chatContainer.scrollHeight;
    } else if (typingIndicator) {
        typingIndicator.remove();
    }
}

// Escuchar mensajes desde el juego
window.addEventListener('message', (event) => {
    const data = event.data;
    
    if (data.type === 'showDialogue') {
        showDialogue(data.dialogue);
    } else if (data.type === 'hideDialogue') {
        hideDialogue();
    } else if (data.type === 'startVoiceChat') {
        initSpeechRecognition();
    } else if (data.type === 'showTypingIndicator') {
        showTypingIndicator(data.isTyping);
    }
});

// Función para ocultar el diálogo
function hideDialogue() {
    const container = document.getElementById('dialogue-container');
    container.classList.add('hidden');
    isDialogueActive = false;
    
    // Enviar mensaje al juego indicando que el diálogo ha terminado
    fetch(`https://${GetParentResourceName()}/dialogueEnded`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({})
    });
}

// Función para seleccionar una opción
function selectOption(optionIndex) {
    if (currentOptions[optionIndex]) {
        const option = currentOptions[optionIndex];
        
        // Enviar la opción seleccionada al juego
        fetch(`https://${GetParentResourceName()}/selectOption`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json; charset=UTF-8',
            },
            body: JSON.stringify({
                option: optionIndex,
                value: option.value
            })
        });
        
        // Si hay un diálogo siguiente, mostrarlo
        if (option.nextDialogue) {
            showDialogue(option.nextDialogue);
        } else {
            hideDialogue();
        }
    }
}

// Función para cerrar el diálogo con la tecla ESC
document.addEventListener('keyup', (event) => {
    if (event.key === 'Escape' && isDialogueActive) {
        hideDialogue();
    }
});
