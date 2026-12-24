import Foundation

/// Idiomas de la interfaz, la voz y las respuestas de TerpPilot. Inglés sigue soportado de forma bilingüe.
public enum TerpLanguage: String, CaseIterable, Codable, Sendable {
    case spanish = "es", english = "en"

    public static func of(_ locale: String) -> TerpLanguage {
        let code = Locale(identifier: locale).language.languageCode?.identifier.lowercased() ?? locale.prefix(2).lowercased()
        return code == "en" ? .english : code == "es" ? .spanish : locale.lowercased().hasPrefix("en") ? .english : .spanish
    }
}

/// Catálogo simple de textos y registro del idioma activo.
/// Por defecto `en-US` para quien usa TerpCore directamente (y sus pruebas en inglés);
/// la app fija `localeIdentifier` desde `Preferences.locale` (por defecto `es-CL`).
public struct Strings: Sendable {
    public let localeIdentifier: String
    public var language: TerpLanguage { TerpLanguage.of(localeIdentifier) }
    public var isSpanish: Bool { language == .spanish }

    /// Idiomas que el usuario puede elegir en Settings.
    public static let supportedLocales = ["es-CL", "es-ES", "en-US"]
    public static let defaultLocale = "es-CL"

    public static func normalizeLocale(_ id: String?) -> String {
        guard let id, !id.isEmpty else { return defaultLocale }
        let l = id.lowercased().replacingOccurrences(of: "_", with: "-")
        if supportedLocales.map({ $0.lowercased() }).contains(l) { return supportedLocales.first { $0.lowercased() == l }! }
        if l.hasPrefix("es") { return l == "es-es" || l.hasSuffix("-es") ? "es-ES" : "es-CL" }
        if l.hasPrefix("en") { return "en-US" }
        return defaultLocale
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var storedLocale = "en-US"
    @TaskLocal public static var taskLocale: String?

    public static var localeIdentifier: String {
        get { lock.withLock { storedLocale } }
        set { lock.withLock { storedLocale = normalizeLocale(newValue) } }
    }
    /// Idioma efectivo: el del contexto de tarea si se indicó, o el global.
    public static var activeLocale: String { taskLocale ?? localeIdentifier }
    public static var isSpanish: Bool { TerpLanguage.of(activeLocale) == .spanish }
    public static var current: Strings { Strings(locale: activeLocale) }
    public init(locale: String) { self.localeIdentifier = Self.normalizeLocale(locale) }

    public static func withLocale<T>(_ id: String, _ body: () throws -> T) rethrows -> T {
        try $taskLocale.withValue(normalizeLocale(id)) { try body() }
    }
    public static func withLocale<T>(_ id: String, _ body: () async throws -> T) async rethrows -> T {
        try await $taskLocale.withValue(normalizeLocale(id)) { try await body() }
    }

    // MARK: estados y burbuja

    public var listening: String { s("Listening", "Escuchando") }
    public var muted: String { s("Muted", "Silenciado") }
    public var whatShouldIDo: String { s("What should I do?", "¿Qué hago?") }
    public var working: String { s("Working", "Trabajando…") }
    public var thinking: String { s("Thinking", "Pensando") }
    public var stopping: String { s("Stopping", "Deteniendo") }
    public var stopped: String { s("Stopped", "Detenido") }
    public var done: String { s("Done", "Hecho") }
    public var stop: String { s("Stop", "Detener") }
    public var talk: String { s("Talk", "Hablar") }
    public var send: String { s("Send", "Enviar") }
    public var end: String { s("End", "Terminar") }
    public var undo: String { s("Undo", "Deshacer") }
    public var oneMoment: String { s("One moment", "Un momento") }
    public var onIt: String { s("On it", "Vamos") }
    public var leavingIt: String { s("Leaving it", "Lo dejo") }
    public var shouldIDoThis: String { s("Should I do this?", "¿Confirmar antes de continuar?") }
    public var confirmBefore: String { s("Confirm before…", "Confirmar antes de…") }
    public var sayYesOrNo: String { s("Say yes or no", "Di sí o no") }
    public var pleaseSayYesOrNo: String { s("Please say yes or no", "Di sí o no, por favor") }
    public var nothingUntilAnswer: String { s("Nothing happens until you answer", "No pasa nada hasta que respondas") }
    public var goOnOrPause: String { s("Go on, or pause and I start", "Sigue, o haz una pausa y empiezo") }
    public var sayInYourWords: String { s("Say it in your own words", "Dilo con tus palabras") }
    public func pressShortcutHint(_ shortcut: String) -> String { s("Press \(shortcut) in any app and talk, or type it here", "Pulsa \(shortcut) en cualquier app y habla, o escríbelo aquí") }
    public var tapToTalkHint: String { s("Tap to talk, or hold it while you speak.", "Pulsa para hablar, o mantenlo pulsado mientras hablas.") }
    public var terpHearsNothing: String { s("Terp hears nothing until you unmute it", "Terp no oye nada hasta que actives el micrófono") }
    public var tellTerpPlaceholder: String { s("Tell Terp what to do", "Dile a Terp qué hacer") }
    public var scrollToReadAll: String { s("Scroll to read all of it", "Desplázate para leerlo todo") }
    public var typeInstead: String { s("Type instead", "Escribir en su lugar") }
    public var openTerpPilot: String { s("Open TerpPilot", "Abrir TerpPilot") }
    public var stopAnsweringOutLoud: String { s("Stop answering out loud", "Dejar de responder en voz alta") }
    public var answerOutLoud: String { s("Answer out loud", "Responder en voz alta") }
    public var muteMicrophone: String { s("Mute the microphone", "Silenciar el micrófono") }
    public var unmuteMicrophone: String { s("Unmute the microphone", "Activar el micrófono") }
    public var unmute: String { s("Unmute", "Activar") }
    public var muteMic: String { s("Mute", "Silenciar") }
    public var stopListening: String { s("Stop listening", "Dejar de escuchar") }
    public var noLeaveIt: String { s("No, leave it", "No, déjalo") }
    public var yesDoIt: String { s("Yes, do it", "Sí, hazlo") }
    public var moreOnScreen: String { s("There is more on the screen.", "Hay más en la pantalla.") }
    public var askAnnouncementPrefix: String { s("TerpPilot asks:", "TerpPilot pregunta:") }
    public func nextPrefix(_ t: String) -> String { s("Next: \(t)", "Siguiente: \(t)") }

    // MARK: navegación y páginas

    public var home: String { s("Home", "Inicio") }
    public var history: String { s("History", "Historial") }
    public var routines: String { s("Routines", "Rutinas") }
    public var memory: String { s("Memory", "Memoria") }
    public var settings: String { s("Settings", "Ajustes") }
    public var brainHeading: String { s("Brain", "Cerebro") }
    public var talkingHeading: String { s("Talking", "Conversación") }
    public var onScreenHeading: String { s("On screen", "En pantalla") }
    public var whatTerpMayDo: String { s("What Terp may do", "Qué puede hacer Terp") }
    public var neverLook: String { s("Never look at", "Nunca mirar") }
    public var shortcutTitle: String { s("Shortcut", "Atajo") }
    public var shortcutTakenAbout: String { s("Another app uses this one. Choose a different one.", "Otra app usa este atajo. Elige otro.") }
    public var shortcutAbout: String { s("Works in every app. Tap to talk, or hold it while you speak.", "Funciona en cualquier app. Pulsa para hablar, o mantenlo pulsado mientras hablas.") }
    public var voiceTitle: String { s("Voice", "Voz") }
    public var voiceAbout: String { s("Better ones are free in System Settings, Accessibility, Spoken Content.", "Hay voces mejores gratis en Ajustes del Sistema, Accesibilidad, Contenido hablado.") }
    public var speakerButtonAbout: String { s("The speaker button on the bar does the same.", "El botón del altavoz en la barra hace lo mismo.") }
    public var languageTitle: String { s("Language", "Idioma") }
    public var languageAbout: String { s("Used for speech recognition, voice and replies. Commands and buttons in English or Spanish both work.", "Se usa para reconocer tu voz, hablar y responder. Los comandos y botones en español o inglés funcionan igual.") }
    public var showPressesTitle: String { s("Show what Terp presses", "Mostrar lo que Terp pulsa") }
    public var showPressesAbout: String { s("A pointer of its own glides to each control. Your mouse stays where it is.", "Un puntero propio se desliza hasta cada control. Tu ratón no se mueve.") }
    public var keepBarTitle: String { s("Keep the bar on screen", "Mantener la barra en pantalla") }
    public var keepBarAbout: String { s("Otherwise it shows up when you talk.", "Si no, aparece cuando hablas.") }
    public var placeOfBarTitle: String { s("Place of the bar", "Posición de la barra") }
    public var placeOfBarAbout: String { s("Drag the bar anywhere on the screen. It stays there.", "Arrastra la barra a cualquier parte de la pantalla. Se queda ahí.") }
    public var putItBack: String { s("Put it back", "Ponerla de vuelta") }
    public var whereDragged: String { s("Where you dragged it.", "Donde la dejaste.") }
    public var showInRecordings: String { s("Show in recordings", "Mostrar en grabaciones") }
    public var showInRecordingsAbout: String { s("Off asks macOS to leave the bar and the pointer out of screen shares and recordings. Newer versions of macOS may show them all the same, so try it before you rely on it.", "Desactivado pide a macOS ocultar la barra y el puntero en compartir pantalla y grabaciones. Algunas versiones nuevas de macOS igual los muestran; pruébalo antes de confiar en ello.") }
    public var openAtLogin: String { s("Open at login", "Abrir al iniciar sesión") }
    public var allowAgain: String { s("Allow again", "Permitir de nuevo") }
    public var theApp: String { s("The app", "La app") }
    public var andItsSite: String { s(" and its site", " y su sitio") }
    public var thisSite: String { s("This site", "Este sitio") }
    public var everyWindowNamed: String { s("Every window and page with this in its name", "Cada ventana y página con esto en su nombre") }
    public var allow: String { s("Allow", "Permitir") }
    public var allowed: String { s("Allowed", "Permitido") }
    public var accessibilityTitle: String { s("Accessibility", "Accesibilidad") }
    public var accessibilityAbout: String { s("To read the buttons and text of the window in front, and press them.", "Para leer y pulsar los botones y el texto de la ventana al frente.") }
    public var microphoneTitle: String { s("Microphone", "Micrófono") }
    public var microphoneAbout: String { s("Open only while you talk to Terp. Speech becomes text on this Mac.", "Abierto solo mientras hablas con Terp. La voz se convierte en texto en este Mac.") }
    public var picturesTitle: String { s("Pictures of windows", "Imágenes de ventanas") }
    public var picturesAboutApple: String { s("For games, drawings and apps without readable buttons. The brain on this Mac gets only the words in them.", "Para juegos, dibujos y apps sin botones legibles. El modelo de este Mac solo recibe las palabras.") }
    public var picturesAboutOther: String { s("For games, drawings and apps without readable buttons. The picture goes to the brain you chose.", "Para juegos, dibujos y apps sin botones legibles. La imagen va al cerebro que elegiste.") }
    public var privateBadge: String { s("Private", "Privado") }
    public var securityNote: String { s("Terp asks before it sends, posts, deletes, buys or allows something, and before it types into a terminal. That is decided by its code, not by a model, and it can't be turned off.", "Terp pide permiso antes de enviar, publicar, borrar, comprar o autorizar algo, y antes de escribir en un terminal. Lo decide su código, no un modelo, y no se puede desactivar.") }

    // MARK: respuestas y errores de TerpCore

    public var okayLeftItShort: String { s("Okay, I left it.", "De acuerdo, lo dejé.") }
    public func okayLeftIt(_ what: String) -> String { s("Okay, I left it: \(what).", "De acuerdo, lo dejé: \(what).") }
    public func okayLeftItBy(_ what: String) -> String { s("Okay, I left it. Nothing was sent or changed by “\(what)”.", "De acuerdo, lo dejé. No se envió ni cambió nada de «\(what)».") }
    public var notOnPrivateList: String { s("That is not on the list of what is private.", "Eso no está en la lista de lo privado.") }
    public var okayStillPrivate: String { s("Okay, I still don't look there.", "De acuerdo, sigo sin mirar ahí.") }
    public var laterMeansNotNow: String { s("I can tell you when something has happened, but I can't go on by myself then. Ask me only to tell you, and give me the rest afterwards.", "Puedo avisarte cuando algo haya pasado, pero no puedo seguir solo en ese momento. Pídeme solo que te avise, y dame el resto después.") }
    public var brainStopped: String { s("My brain stopped working on that. Ask me once more.", "Mi cerebro se detuvo con eso. Vuelve a pedírmelo.") }
    public var pleaseCheckWindow: String { s("Please check it.", "Revísalo, por favor.") }
    public var couldNotConfirm: String { s("I could not confirm that it worked. Please check the window.", "No pude confirmar que funcionara. Revisa la ventana.") }
    public var doesNotSeemWorked: String { s("It does not seem to have worked.", "No parece que haya funcionado.") }
    public var unusableAnswer: String { s("I did not get a usable answer. Try saying it another way.", "No obtuve una respuesta válida. Intenta decirlo de otra forma.") }
    public var ranOutOfTurns: String { s("I ran out of turns. Please check the window.", "Se me acabaron los turnos. Revisa la ventana.") }
    public var alreadyLikeThat: String { s("It is like that already, so I did nothing.", "Ya estaba así, así que no hice nada.") }
    public var windowNoConfirm: String { s(" The window shows no confirmation, though.", " Aun así, la ventana no muestra confirmación.") }
    public var windowSaysPrefix: String { s(" The window says:", " La ventana dice:") }
    public var promise: String { s("I'll tell you. You can go on working", "Te aviso. Puedes seguir trabajando") }
    public var tooManyWatches: String { s("I am waiting for twelve things already. Say “stop waiting” first", "Ya estoy esperando doce cosas. Di «deja de esperar» primero") }
    public func afterNothingChanged(_ name: String) -> String { s("I pressed “\(name)”, and nothing in the window changed", "Pulsé «\(name)» y nada cambió en la ventana") }
    public func afterWindowSays(_ name: String, _ what: String) -> String { s("After “\(name)” the window says: “\(what)”", "Después de «\(name)» la ventana dice: «\(what)»") }
    public var sayANumber: String { s("Say a number", "Di un número") }
    public var whichOneNumber: String { s("Which one? Say its number", "¿Cuál? Di su número") }
    public var readingSelected: String { s("Reading what is selected", "Leyendo lo seleccionado") }
    public var itIsInThisText: String { s("It is in this text", "Está en este texto") }
    public func timerReminder(_ long: String, _ what: String) -> String {
        let w = what.hasPrefix("to ") ? String(what.dropFirst(3)) : what.hasPrefix("para ") ? String(what.dropFirst(5)) : what
        return s("Okay, I'll remind you in \(long)\(what.hasPrefix("to ") ? " \(what)" : w.isEmpty ? "" : " to \(w)")",
                 "De acuerdo, te recuerdo en \(long)\(w.isEmpty ? "" : " para \(w)")")
    }
    public func timerOkay(_ long: String, _ what: String) -> String {
        let w = what.hasPrefix("to ") ? String(what.dropFirst(3)) : what.hasPrefix("para ") ? String(what.dropFirst(5)) : what
        return s("Okay, \(long)" + (what.isEmpty ? "" : " for \(w)"), "De acuerdo, \(long)" + (w.isEmpty ? "" : " para \(w)"))
    }
    public func lasting(_ secs: Int) -> String {
        let h = secs / 3600, m = secs % 3600 / 60, sec = secs % 60
        var parts: [String] = []
        if h > 0 { parts.append("\(h) " + s(h == 1 ? "hour" : "hours", h == 1 ? "hora" : "horas")) }
        if m > 0 { parts.append("\(m) " + s(m == 1 ? "minute" : "minutes", m == 1 ? "minuto" : "minutos")) }
        if sec > 0 { parts.append("\(sec) " + s(sec == 1 ? "second" : "seconds", sec == 1 ? "segundo" : "segundos")) }
        return parts.joined(separator: " ")
    }

    // MARK: avisos de voz y temporizadores

    public var earsNotAvailable: String { s("This Mac cannot turn speech into text by itself. You can still type.", "Este Mac no puede convertir voz en texto por sí mismo. Aún puedes escribir.") }
    public func speechLocaleUnavailable(_ id: String) -> String { s("Speech recognition for \(id) is not available on this Mac.", "El reconocimiento de voz en \(id) no está disponible en este Mac.") }
    public var earsStoppedHearing: String { s("I stopped hearing you. Try again.", "Dejé de oírte. Inténtalo otra vez.") }
    public var micPermission: String { s("Allow the microphone in System Settings, Privacy & Security, then try again.", "Permite el micrófono en Ajustes del Sistema, Privacidad y seguridad, y vuelve a intentar.") }
    public var micGone: String { s("The microphone went away. Press the key to try again.", "El micrófono se desconectó. Pulsa la tecla para reintentar.") }
    public var noMic: String { s("No microphone found. Plug one in, then try again.", "No se encontró micrófono. Conecta uno e inténtalo de nuevo.") }
    public var micOpenFailed: String { s("The microphone could not be opened.", "No se pudo abrir el micrófono.") }
    public func speechFallbackWarning(_ wanted: String, _ using: String) -> String {
        s("On-device speech model for \(wanted) is not available; falling back to \(using).",
          "El modelo de voz local para \(wanted) no está disponible; usando \(using) como alternativa.")
    }
    public func timerDone(_ what: String) -> String {
        if what.isEmpty { return s("Your timer is done", "Tu temporizador terminó") }
        if what.hasPrefix("to ") { return s("Time \(what)", "Es hora de \(what.dropFirst(3))") }
        if what.hasPrefix("para ") { return isSpanish ? "Es hora de \(what.dropFirst(5))" : "Time for \(what.dropFirst(5))" }
        return s("Time for \(what)", "Es hora de \(what)")
    }
    public var sampleVoiceText: String { s("Hi, this is how I sound.", "Hola, así es como sueno.") }

    // MARK: pasos mostrados

    public func stepTold(_ act: String, _ raw: [String: Any], _ name: String?) -> String? {
        let n = (name ?? "").flat.cut(48)
        func str(_ k: String) -> String? { raw[k] as? String ?? (raw[k] as? NSNumber)?.stringValue }
        guard isSpanish else { return nil }
        switch act {
        case "click": return n.isEmpty ? "Pulsé un control" : "Pulsé \(n)"
        case "set": return "Escribí «\((str("value") ?? "").flat.cut(40))»" + (n.isEmpty ? "" : " en \(n)")
        case "type": return "Escribí «\((str("text") ?? "").flat.cut(40))»"
        case "replace": return "Cambié el texto seleccionado"
        case "watch": return "Vigilando"
        case "key": return "Pulsé \(str("keys") ?? "una tecla")"
        case "menu": return "Elegí \((raw["path"] as? [Any])?.compactMap { $0 as? String }.joined(separator: " › ") ?? str("path") ?? "")"
        case "point":
            let how = ["double": "Doble clic en", "right": "Clic derecho en", "hover": "Apunté a", "press": "Mantuve el ratón en"][str("how") ?? ""] ?? "Clic en"
            return how + " " + (str("on").map { $0.flat.cut(48) } ?? "un lugar")
        case "drag": return "Arrastré" + (str("on").map { " " + $0.flat.cut(48) } ?? "")
        case "hold": return "Mantuve \(str("keys") ?? "una tecla")"
        case "turn": return "Giré"
        case "wheel": return "Giré la rueda"
        case "wait": return "Esperé"
        case "run": return "Ejecuté «\((str("command") ?? "").flat.cut(48))»"
        case "scroll": return "Desplacé hacia " + (str("way") == "up" ? "arriba" : str("way") == "top" ? "el inicio" : str("way") == "bottom" ? "el final" : "abajo")
        case "open": return "Abrí \(str("app") ?? n)"
        case "go": return "Fui a \(URL(string: str("url") ?? "")?.host ?? "una página")"
        case "window": return n.isEmpty ? "Cambié de ventana" : "Cambié a \(n)"
        case "mark": return n.isEmpty ? "Lo marqué" : "Marqué \(n)"
        case "timer": return str("cancel") != nil ? "Cancelé el temporizador" : "Puse un temporizador"
        case "remember": return "Lo recordé"
        case "forget": return "Lo olvidé"
        case "private":
            let b = { (k: String) in (raw[k] as? NSNumber)?.boolValue ?? false }
            return b("list") ? "Revisé qué es privado" : b("off") ? "Vuelvo a mirar ahí" : "Me mantengo al margen de ahí"
        case "routine": return "Guardé la rutina \(str("name") ?? "")"
        case "find": return "Busqué archivos"
        case "undo": return "Lo deshice"
        case "pc":
            let a = (str("act") ?? "").lowercased()
            if a == "volume" { return "Volumen \(raw["to"].flatMap { ($0 as? NSNumber)?.intValue } ?? Int(str("to") ?? "") ?? 0)" }
            return pcNamesEs[a] ?? a.capital
        default: return nil
        }
    }
    private var pcNamesEs: [String: String] {
        ["back": "Atrás", "forward": "Adelante", "reload": "Recargar", "mute": "Silenciar", "unmute": "Quitar silencio", "louder": "Subir volumen", "quieter": "Bajar volumen",
         "play": "Reproducir", "pause": "Pausa", "next": "Siguiente", "previous": "Anterior", "minimize": "Minimizar", "maximize": "Maximizar", "full screen": "Pantalla completa",
         "leave full screen": "Salir de pantalla completa", "close": "Cerrar ventana", "close tab": "Cerrar pestaña", "new tab": "Nueva pestaña", "next tab": "Pestaña siguiente",
         "previous tab": "Pestaña anterior", "dark mode": "Modo oscuro", "light mode": "Modo claro", "screenshot": "Captura de pantalla", "lock": "Bloquear pantalla"]
    }

    private func s(_ en: String, _ es: String) -> String { isSpanish ? es : en }
}


/// Heurística ligera para que una frase en español reciba respuesta en español aunque el idioma general esté en inglés.
public enum LooksSpanish {
    private static let verbs: Set<String> = [
        "abre", "abrir", "cierra", "cerrar", "busca", "buscar", "escribe", "escribir", "muestra", "mostrar", "pulsa", "presiona", "detente", "deshaz", "deshacer",
        "recuerdame", "recuerda", "avisame", "mandar", "manda", "enviar", "envia", "comprar", "pagar", "borra", "borrar", "elimina", "eliminar", "desplaza", "desplazate",
        "reinicia", "apaga", "silencio", "silenciar", "deshazlo", "dejalo", "ponme", "enseñame", "ensename", "quisiera", "necesito", "quiero", "haz", "pon", "clic"
    ]
    public static func goal(_ text: String) -> Bool {
        if text.contains("¿") || text.contains("¡") { return true }
        let lower = text.lowercased()
        if lower.contains("por favor") || lower.contains("no lo envíes") || lower.contains("no publiques") { return true }
        return !Words.clean(text).filter { verbs.contains($0) }.isEmpty
    }
}
