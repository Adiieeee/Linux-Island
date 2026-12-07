pragma Singleton

import QtQuick

// ajustes de la isla en un solo lugar
// los singletons no ven Plasmoid.configuration, main.qml copia los valores acá
QtObject {
    id: cfg

    // ── idioma ──
    // "auto" sigue el sistema, "es"/"en" lo fuerzan
    property string lang: "auto"

    readonly property string localeName: {
        if (cfg.lang === "es")
            return "es_ES";
        if (cfg.lang === "en")
            return "en_US";
        return Qt.locale().name;
    }

    readonly property var locale: Qt.locale(cfg.localeName)

    // sistema en idioma sin traducción cae en inglés
    readonly property bool esp: cfg.lang === "es" || (cfg.lang === "auto" && Qt.locale().name.startsWith("es"))

    // ── hora ──
    property bool clock24: true

    readonly property string fmtHora: cfg.clock24 ? "HH:mm" : "h:mm AP"
    readonly property string fmtHoraCorta: cfg.clock24 ? "HH:mm" : "h:mm"

    // ── medidores ──
    // off: RAM as a percentage only. on: also the used GiB ("7.8") next to it
    property bool ramUsage: true

    // ── qué se ve en la píldora chica ──
    // showWorkspaces and showClock are unused: the island always shows the
    // desktop dots and the clock (outside its notch). showWeather and
    // showBattery are unused too, kept for a later plan
    property bool showWorkspaces: true
    property bool showWeather: true
    property bool showClock: true
    property bool showBattery: true
    property bool showMini: true
    // synced lyrics in the small island (Lyrics.qml); off = nothing is sent
    // to lrclib.net
    property bool showLyrics: true
    // the panel island in the album art's colours, like the media card; off
    // = black, like the control center
    property bool tintIsland: false
    // the notch floats above a fullscreen window on the island's screen, so
    // the lyrics stay in view while gaming (main.qml's overlay window)
    property bool notchOverGames: false
    // alerts in the notch in place of KDE's pop-ups (Alerts.qml), one
    // switch per kind
    property bool alertVolume: true
    property bool alertMic: true
    property bool alertOutput: true
    property bool alertBrightness: true
    property bool alertClipboard: true
    property bool alertBluetooth: true
    property bool alertCharger: true
    property bool alertBattery: true
    property bool alertRecord: true

    // the weather's city; empty = the Weather Report widget's place, else
    // wttr.in finds it from the IP
    property string weatherCity: ""

    // recordings folder picked in the recording view; empty = Recorder.defaultFolder
    property string recFolder: ""
    // recording mode: "s" whole screen, "w" one window
    property string recMode: "s"

    // ── aspecto ──
    // los valores de acá son solo el arranque, main.qml los pisa con lo guardado
    property color colorFondo: "#000000"
    property color colorTarjeta: "#0B0B0B"
    property color colorInvertida: "#FFFFFF"
    property color colorAlerta: "#D71921"
    property color colorTexto: "#FFFFFF"

    // empty = system font (numbers: the interface font)
    property string fuenteUi: ""
    property string fuenteNumeros: ""

    // ── textos ──
    // diccionario chico en vez del sistema de traducción de kde, cambia sin reiniciar
    readonly property var textos: ({
            "RED": ["RED", "NETWORK"],
            "DISPOSITIVOS": ["DISPOSITIVOS", "DEVICES"],
            "CONECTADO": ["CONECTADO", "CONNECTED"],
            "CONECTADOS": ["CONECTADOS", "CONNECTED"],
            "REDES GUARDADAS": ["REDES GUARDADAS", "SAVED NETWORKS"],
            "DISPOSITIVOS CONOCIDOS": ["DISPOSITIVOS CONOCIDOS", "KNOWN DEVICES"],
            "REDES CERCANAS": ["REDES CERCANAS", "NEARBY NETWORKS"],
            "DISPOSITIVOS CERCANOS": ["DISPOSITIVOS CERCANOS", "NEARBY DEVICES"],
            "MOSTRAR TODOS": ["MOSTRAR TODOS", "SHOW ALL DEVICES"],
            "OCULTAR SIN NOMBRE": ["OCULTAR LOS SIN NOMBRE", "HIDE UNNAMED DEVICES"],
            "Conectado": ["Conectado", "Connected"],
            "Guardado": ["Guardado", "Saved"],
            "Disponible": ["Disponible", "Available"],
            "Conectando…": ["Conectando…", "Connecting…"],
            "Emparejando…": ["Emparejando…", "Pairing…"],
            "No se pudo conectar": ["No se pudo conectar", "Couldn't connect"],
            "Escribí la contraseña": ["Escribí la contraseña", "Enter the password"],
            "Contraseña": ["Contraseña", "Password"],
            "Buscando…": ["Buscando…", "Searching…"],
            "Desconocido": ["Desconocido", "Unknown"],
            "Imagen copiada": ["Imagen copiada", "Image copied"],
            "Enchufado": ["Enchufado", "Plugged in"],
            "Con batería": ["Con batería", "On battery"],
            "Batería baja": ["Batería baja", "Battery low"],
            "Grabación guardada": ["Grabación guardada", "Recording saved"],
            "Wi-Fi apagado": ["Wi-Fi apagado", "Wi-Fi off"],
            "Bluetooth apagado": ["Bluetooth apagado", "Bluetooth off"],
            "CALENDARIO": ["CALENDARIO", "CALENDAR"],
            "EN LA BANDEJA": ["EN LA BANDEJA", "IN THE TRAY"],
            "OTRA": ["Otra", "Other"],
            "notificaciones": ["notificaciones", "notifications"],
            "HOY": ["HOY", "TODAY"],
            "Semana": ["Semana", "Week"],
            "GRABACIÓN": ["GRABACIÓN", "RECORDING"],
            "Nada reproduciéndose": ["Nada reproduciéndose", "Nothing playing"],
            "Reproductor de audio de Drive": ["Reproductor de audio de Drive", "Drive Audio Player"],

            // detalle de red/dispositivo
            "Señal": ["Señal", "Signal"],
            "Protegida": ["Protegida", "Secured"],
            "Abierta": ["Abierta", "Open"],
            "CONECTAR": ["CONECTAR", "CONNECT"],
            "DESCONECTAR": ["DESCONECTAR", "DISCONNECT"],
            "OLVIDAR": ["OLVIDAR", "FORGET"],

            // tarjetas de la isla
            "Sin red": ["Sin red", "No network"],
            "SIN RED": ["SIN RED", "NO NETWORK"],
            "APAGADO": ["APAGADO", "OFF"],
            "ENCENDIDO": ["ENCENDIDO", "ON"],
            "SONIDO": ["SONIDO", "SOUND"],
            "MODO CAFÉ": ["MODO CAFÉ", "COFFEE MODE"],

            // sonido
            "SALIDA": ["SALIDA", "OUTPUT"],
            "ENTRADA": ["ENTRADA", "INPUT"],
            "Sin salidas": ["Sin salidas", "No outputs"],

            // brightness
            "BRILLO": ["BRILLO", "BRIGHTNESS"],
            "PORTÁTIL": ["PORTÁTIL", "LAPTOP"],
            "Sin entradas": ["Sin entradas", "No inputs"],

            // notificaciones
            "NOTIFICACIONES": ["NOTIFICACIONES", "NOTIFICATIONS"],
            "SILENCIAR": ["SILENCIAR", "MUTE"],
            "SILENCIADAS": ["SILENCIADAS", "MUTED"],
            "VACIAR": ["VACIAR", "CLEAR"],
            "SIN NOTIFICACIONES": ["SIN NOTIFICACIONES", "NO NOTIFICATIONS"],

            // apagado
            "APAGADO_PANEL": ["APAGADO", "POWER"],
            "CERRAR SESIÓN": ["Cerrar sesión", "Log out"],
            "SUSPENDER": ["Suspender", "Sleep"],
            "HIBERNAR": ["Hibernar", "Hibernate"],
            "REINICIAR": ["Reiniciar", "Restart"],
            "APAGAR": ["Apagar", "Shut down"],

            // grabación
            "GRABACIÓN DE PANTALLA": ["GRABACIÓN DE PANTALLA", "SCREEN RECORDING"],
            "Grabando": ["Grabando", "Recording"],
            "Listo para grabar": ["Listo para grabar", "Ready to record"],
            "CARPETA": ["CARPETA", "FOLDER"],
            "Audio del sistema": ["Audio del sistema", "System audio"],
            "Micrófono": ["Micrófono", "Microphone"],
            "Detener grabación": ["Detener grabación", "Stop recording"],
            "Empezar a grabar": ["Empezar a grabar", "Start recording"],
            "Abrir carpeta de grabaciones": ["Abrir carpeta de grabaciones", "Open recordings folder"],
            "Se guarda en": ["Se guarda en", "Saved to"],
            "Cambiar": ["Cambiar", "Change"],
            "Predeterminada": ["Predeterminada", "Default"],
            "Carpeta de grabaciones": ["Carpeta de grabaciones", "Recordings folder"],
            "MODO": ["MODO", "MODE"],
            "Pantalla completa": ["Pantalla completa", "Full screen"],
            "Ventana": ["Ventana", "Window"],
            "Al empezar, hacé clic en la ventana": ["Al empezar, hacé clic en la ventana", "After starting, click the window"],
            // the timer (TimerPanel)
            "TEMPORIZADOR": ["TEMPORIZADOR", "TIMER"],
            "Temporizador terminado": ["Temporizador terminado", "Timer done"],
            "Iniciar": ["Iniciar", "Start"],
            "Pausar": ["Pausar", "Pause"],
            "Reanudar": ["Reanudar", "Resume"],
            "Cancelar": ["Cancelar", "Cancel"],
            "min": ["min", "min"],
            "1 min": ["1 min", "1 min"],
            "Minutos o m:ss · Enter para iniciar": ["Minutos o m:ss · Enter para iniciar", "Minutes or m:ss · Enter to start"]
        })

    function t(clave) {
        const par = cfg.textos[clave];
        if (!par)
            return clave;
        return cfg.esp ? par[0] : par[1];
    }
}
