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
            "RED": ["Red", "Network"],
            "DISPOSITIVOS": ["Dispositivos", "Devices"],
            "CONECTADO": ["Conectado", "Connected"],
            "CONECTADOS": ["Conectados", "Connected"],
            "REDES GUARDADAS": ["Redes guardadas", "Saved networks"],
            "DISPOSITIVOS CONOCIDOS": ["Dispositivos conocidos", "Known devices"],
            "RED ACTUAL": ["Red actual", "Current network"],
            "DISPONIBLES": ["Disponibles", "Available"],
            "DISPOSITIVOS CERCANOS": ["Dispositivos cercanos", "Nearby devices"],
            "MOSTRAR TODOS": ["Mostrar todos", "Show all devices"],
            "OCULTAR SIN NOMBRE": ["Ocultar los sin nombre", "Hide unnamed devices"],
            "Conectado": ["Conectado", "Connected"],
            "Conectado sin internet": ["Conectado sin internet", "Connected without internet"],
            "Guardado": ["Guardado", "Saved"],
            "Disponible": ["Disponible", "Available"],
            "Conectando…": ["Conectando…", "Connecting…"],
            "Emparejando…": ["Emparejando…", "Pairing…"],
            "No se pudo conectar": ["No se pudo conectar", "Couldn't connect"],
            "Buscando…": ["Buscando…", "Searching…"],
            "No se encontraron redes": ["No se encontraron redes", "No networks found"],
            "Desconocido": ["Desconocido", "Unknown"],
            "Imagen copiada": ["Imagen copiada", "Image copied"],
            "Enchufado": ["Enchufado", "Plugged in"],
            "Con batería": ["Con batería", "On battery"],
            "Batería baja": ["Batería baja", "Battery low"],
            "Grabación guardada": ["Grabación guardada", "Recording saved"],
            "Wi-Fi apagado": ["Wi-Fi apagado", "Wi-Fi off"],
            "Bluetooth apagado": ["Bluetooth apagado", "Bluetooth off"],
            "CALENDARIO": ["Calendario", "Calendar"],
            "EN LA BANDEJA": ["En la bandeja", "In the tray"],
            "OTRA": ["Otra", "Other"],
            "notificaciones": ["notificaciones", "notifications"],
            "HOY": ["Hoy", "Today"],
            "Semana": ["Semana", "Week"],
            "GRABACIÓN": ["Grabación", "Recording"],
            "Nada reproduciéndose": ["Nada reproduciéndose", "Nothing playing"],
            "Reproductor de audio de Drive": ["Reproductor de audio de Drive", "Drive Audio Player"],
            "Nota de voz de WhatsApp": ["Nota de voz de WhatsApp", "WhatsApp voice note"],

            // detalle de red/dispositivo
            "Señal": ["Señal", "Signal"],
            "Protegida": ["Protegida", "Secured"],
            "Abierta": ["Abierta", "Open"],
            "CONECTAR": ["Conectar", "Connect"],
            "DESCONECTAR": ["Desconectar", "Disconnect"],
            "OLVIDAR": ["Olvidar", "Forget"],

            // tarjetas de la isla
            "NO CONECTADO": ["No conectado", "Not connected"],
            "APAGADO": ["Apagado", "Off"],
            "ENCENDIDO": ["Encendido", "On"],
            "SONIDO": ["Sonido", "Sound"],
            "MODO CAFÉ": ["Modo Café", "Coffee Mode"],

            // sonido
            "SALIDA": ["Salida", "Output"],
            "ENTRADA": ["Entrada", "Input"],
            "Sin salidas": ["Sin salidas", "No outputs"],

            // brightness
            "BRILLO": ["Brillo", "Brightness"],
            "PORTÁTIL": ["Portátil", "Laptop"],
            "Sin entradas": ["Sin entradas", "No inputs"],

            // notificaciones
            "NOTIFICACIONES": ["Notificaciones", "Notifications"],
            "SILENCIAR": ["Silenciar", "Mute"],
            "SILENCIADAS": ["Silenciadas", "Muted"],
            "VACIAR": ["Vaciar", "Clear"],
            "SIN NOTIFICACIONES": ["Sin notificaciones", "No notifications"],

            // apagado
            "APAGADO_PANEL": ["Apagado", "Power"],
            "CERRAR SESIÓN": ["Cerrar sesión", "Log out"],
            "SUSPENDER": ["Suspender", "Sleep"],
            "HIBERNAR": ["Hibernar", "Hibernate"],
            "REINICIAR": ["Reiniciar", "Restart"],
            "APAGAR": ["Apagar", "Shut down"],

            // grabación
            "GRABACIÓN DE PANTALLA": ["Grabación de pantalla", "Screen recording"],
            "Grabando": ["Grabando", "Recording"],
            "Listo para grabar": ["Listo para grabar", "Ready to record"],
            "CARPETA": ["Carpeta", "Folder"],
            "Audio del sistema": ["Audio del sistema", "System audio"],
            "Micrófono": ["Micrófono", "Microphone"],
            "Detener grabación": ["Detener grabación", "Stop recording"],
            "Empezar a grabar": ["Empezar a grabar", "Start recording"],
            "Abrir carpeta de grabaciones": ["Abrir carpeta de grabaciones", "Open recordings folder"],
            "Se guarda en": ["Se guarda en", "Saved to"],
            "Cambiar": ["Cambiar", "Change"],
            "Predeterminada": ["Predeterminada", "Default"],
            "Carpeta de grabaciones": ["Carpeta de grabaciones", "Recordings folder"],
            "MODO": ["Modo", "Mode"],
            "Pantalla completa": ["Pantalla completa", "Full screen"],
            "Ventana": ["Ventana", "Window"],
            "Al empezar, hacé clic en la ventana": ["Al empezar, hacé clic en la ventana", "After starting, click the window"],
            // the timer (TimerPanel)
            "TEMPORIZADOR": ["Temporizador", "Timer"],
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

    // the control center writes in sentence case: a capital first letter,
    // the rest as given. for text from outside (Spanish day and month names
    // come lowercase from the locale)
    function capFirst(s: string): string {
        return s.charAt(0).toUpperCase() + s.slice(1);
    }
}
