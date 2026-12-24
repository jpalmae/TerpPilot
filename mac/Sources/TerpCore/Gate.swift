import Foundation

/// What needs a yes first. Decided by the words on the control, in code, never by a model.
public enum Gate {
    // Whatever is typed into a terminal can run as a command, so each piece of typing there needs a yes, not only Return.
    private static let shellApp = Rule(#"^(?:com\.apple\.Terminal|com\.googlecode\.iterm2|dev\.warp\..*|com\.mitchellh\.ghostty|net\.kovidgoyal\.kitty|org\.alacritty|io\.alacritty|com\.github\.wez\.wezterm|co\.zeit\.hyper|org\.tabby|com\.apple\.ScriptEditor2|com\.apple\.Automator)$"#, .caseInsensitive)
    // These have a terminal inside. Without knowing where the cursor is, it may be there.
    private static let editor = Rule(#"^(?:com\.microsoft\.VSCode.*|com\.todesktop\..*|com\.exafunction\.windsurf|dev\.zed\..*|com\.jetbrains\..*|com\.vscodium|com\.apple\.dt\.Xcode|com\.panic\.Nova)$"#, .caseInsensitive)
    private static let shellBox = Rule(#"\bterminal\b|\bzsh\b|\bbash\b|\bshell\b|command prompt|\bconsole\b"#, .caseInsensitive)

    // On a button these count wherever they stand, and those in `first` only as its first word: "Post" sends something, "Like Priya's post" does not.
    private static let strong = Rule(#"\b(delete|remove|erase|discard|clear all|uninstall|send|publish|pay|buy|purchase|checkout|check out|place order|withdraw|sell|sign out|log out|shut ?down|overwrite|replace all|authorize|approve|deactivate|unsubscribe|unfriend|wipe|factory reset|go live|place (?:the |your |my )?order|order now|cancel (?:my |your |the )?(?:subscription|membership|plan|order|account|booking)|close (?:my |your |the )?account|don['’]t save|revert|to (?:the )?(?:trash|bin))\b"#, .caseInsensitive)
    private static let first = Rule(#"^\W*(?:(?:yes|ok|okay|confirm|and|permanently|now)\W+)*(empty|reset|submit|post|repost|share|reply|transfer|trade|restart|install|allow|always allow|grant|merge|push|deploy|run|trash|bin|replace|confirm|accept|agree|tweet|swap|bid|donate|subscribe|move to trash|force quit|quit|call|dial|book|block(?! ?quote)|leave|forget|invite|disconnect|sign(?! ?(?:in|up)\b)|order(?! by| history| status| details))\b"#, .caseInsensitive)
    // What costs money, lets somebody in, shows something to everybody, or cannot be brought back, in the longer words that buttons use for it.
    private static let grown = Rule(#"\b(?:"# + [
        // money
        #"(?:start|begin|try|claim|get) (?:my |your |the |a )?(?:[\w-]+ ){0,2}trial|(?:renew|upgrade) (?:now|today|plan|(?:my |your )?(?:plan|subscription|membership|account)|to\b)|top ?up(?: now)?|add (?:funds|money|credits?)|(?:pre-?|re)order now|pre-?order|book now|(?:complete|make|submit|authori[sz]e) (?:my |your |the |a )?(?:payment|purchase|order|booking|reservation|transfer)|place (?:my |your |the |a |an )?(?:order|bid|bet|trade)|use this (?:card|address)"#,
        // who gets in, and what protects
        #"revoke|unblock|trust this|(?:turn (?:on|off)|enable|disable|change|create|generate|regenerate|reset|set up|new) (?:[\w-]+ ){0,4}?(?:password|passcode|passkeys?|2fa|two[- ](?:factor|step)|verification|firewall|protection|filevault|gatekeeper|access tokens?|tokens?|(?:api|access|secret|ssh) keys?|remote (?:login|management|access|desktop)|screen sharing|developer mode)|(?:continue|sign ?(?:in|up)|log ?in|register) with (?:google|apple|facebook|microsoft|github|x|twitter|discord|amazon|linkedin|slack|sso|(?:a )?passkey)|end (?:all |other )+(?:other )?sessions"#,
        // everybody sees it, or gets it once more
        #"(?:make|set|switch) (?:it |this |[\w-]+ )?(?:to )?public|(?:create|open) (?:a )?(?:draft )?pull request|(?:start|begin) (?:the |my |your )?(?:live ?)?(?:stream(?:ing)?|broadcast(?:ing)?)|anyone with (?:the|this) link|resend"#,
        // lost, or put in place of something else
        #"purge|unpublish|without saving|restore (?:the )?(?:defaults?|default settings|from backup|backup)|reset (?:all|to defaults?|everything)|roll ?back|update (?:now|all)|(?:install|update) and (?:restart|relaunch)|add to (?:chrome|firefox|edge|brave|safari)|add (?:the |this )?extension"#
    ].joined(separator: "|") + #")\b"#, .caseInsensitive)
    // These say it only when nothing else stands on the button: "Get" in a store, not "Get help".
    private static let alone = Rule(#"\W*(?:get(?: app)?|order|redeem|deposit|renew|upgrade|trust|stake|mint|autofill|keep anyway|forward now|call now)\W*"#, .caseInsensitive)
    // The same on a Mac that speaks another language. Compared without accents, and as they are; the last ones have no spaces between words.
    private static let abroad = Rule(#"\b(nicht speichern|kundigen|abbestellen|(?:jetzt |zahlungspflichtig )bestellen|bestellen|uberweisen|uberschreiben|ersetzen|abmelden|installieren|ne pas enregistrer|(?:se |me )?desabonner|resilier|passer (?:la )?commande|(?:se )?deconnecter|remplacer|desinstaller|no guardar|darse de baja|cerrar sesion|reemplazar|instalar|desinstalar|non salvare|disdici|disconnetti|sostituisci|ordina(?! per\b)|nao salvar|terminar sessao|substituir|niet opslaan|opzeggen|uitloggen|installeren|vervangen|nie zapisuj|zainstaluj|wyloguj|kaydetme|yukle|satın al|spara inte|installera|logga ut|senden|absenden|loschen|entfernen|verwerfen|kaufen|bezahlen|veroffentlichen|erlauben|envoyer|supprimer|effacer|acheter|payer|publier|autoriser|enviar|eliminar|borrar|comprar|pagar|publicar|permitir|invia|elimina|cancella|acquista|paga|pubblica|consenti|apagar|excluir|remover|verzenden|verstuur|verwijder(?:en)?|kopen|betalen|plaatsen|skicka|radera|kop|betala|wyslij|usun|kup|zaplac|gonder|sil|satin al)\b|送信|注文|保存しない|インストール|ログアウト|上書き|不保存|安装|安裝|退出登录|登出|替换|取代|주문|저장 안|설치|로그아웃|덮어쓰기|заказать|установить|заменить|не сохранять|вы[йи]ти|отписаться|削除|購入|支払|許可|投稿|发送|發送|傳送|删除|刪除|购买|購買|支付|付款|发布|發佈|允许|允許|보내기|삭제|구매|결제|게시|허용|отправить|удалить|купить|оплатить|опубликовать|разрешить|שלח|מחק|קנה|שלם|פרסם|אפשר|إرسال|حذف|شراء|دفع|نشر|سماح"#, .caseInsensitive)
    // MARK: guardrails en español (se evalúan también sobre `plain`, sin tildes)

    // Enviar / publicar y destructivo: cuentan donde estén en el botón, igual que `strong` en inglés.
    private static let strongEs = Rule(#"\b(?:enviar|envia|envias|envian|envie|envies|envien|enviamos|envialo|enviala|mandar|manda|mandan|mandes|mande|mandalo|publicar|publica|publicas|publican|publique|publiques|postear|postea|posteas|posteen|eliminar|elimina|eliminas|eliminan|elimine|elimines|borrar|borra|borras|borran|borre|borres|quitar|quita|quitas|quitan|quite|quites|vaciar papelera|vaciar la papelera|descartar|descarta|descartes|cancelar suscripcion|cancelar la suscripcion|cerrar cuenta|cerrar la cuenta|formatear|formatea|formatees|desinstalar|desinstala|desinstales)\b"#, .caseInsensitive)
    // Al principio del botón: comprar, pagar, suscribir, compartir, confirmar, sistema, etc. (como `first` en inglés).
    private static let firstEs = Rule(#"^\W*(?:(?:por favor|si|y|ahora|ya)\W+)*(compartir|comparte|compartes|compartan|responder(?: a (?:todos|todas))?|comprar|compra|compras|compre|compres|compralo|pagar|paga|pagas|paguen|pague|pagues|paga ahora|finalizar(?: la)? compra|confirmar(?: (?:el )?(?:pedido|compra|orden|pago|transferencia))?|suscribirse|suscribir|suscribete|suscriban|transferir|transfiere|transfieran|donar|dona|dones|renovar|renueva|renueven|contratar|ordena(?:r)? ahora|pedir(?: ahora)?|confirmar|reiniciar|reinicia|apagar|apaga(?:r)?|cerrar sesion|cerrar la sesion|otorgar acceso|conceder acceso|permitir acceso|permitir|autorizar|autoriza)\b"#, .caseInsensitive)
    private static let grownEs = Rule(#"\b(?:hacer (?:lo |esto )?publico|hacerlo publico|poner (?:lo |esto )?publico|ponlo publico|ponerlo publico|volver publico|finalizar (?:la )?compra|comprar ahora|pagar ahora|pedir ahora|ordenar ahora|confirmar (?:el )?(?:pedido|compra|pago|transferencia)|realizar (?:el )?(?:pedido|pago|transferencia)|suscribirse (?:ahora|a)|cancelar (?:mi |la |tu )?suscripcion|renovar (?:ahora|plan|suscripcion)|vaciar (?:la )?papelera|borrar (?:todo|datos|historial)|eliminar (?:la )?cuenta|borrar (?:la )?cuenta|cerrar (?:mi |tu |la )?cuenta|cambiar (?:la )?contrasena|cambiar contrasena|reiniciar (?:el |este )?(?:mac|equipo|computador|sistema)|apagar (?:el |este )?(?:mac|equipo|computador|sistema)|apagar ahora|reiniciar ahora|otorgar acceso|dar acceso|conceder acceso|permitir acceso|autorizar acceso|cerrar (?:la )?sesion|iniciar sesion con (?:google|apple|facebook|microsoft|github|x|twitter))\b"#, .caseInsensitive)
    private static let aloneEs = Rule(#"\W*(?:comprar ahora|pagar ahora|pedir ahora|ordenar ahora|donar ahora|suscribir ahora|renovar ahora|confirmar pedido|finalizar compra|hacer publico)\W*"#, .caseInsensitive)
    private static func spanishLabel(_ name: String) -> Bool {
        let p = plain(name)
        return strongEs.has(p) || firstEs.has(p) || grownEs.has(p) || aloneEs.full(p) != nil
    }
    private static let guardsEs = Rule(#"\b(?:contrasena|contrasenas|otorgar acceso|acceso completo|acceso total)\b|^\W*(?:(?:hacer|poner|pon) )?publico(?:\W|$)|^\W*(?:todos|todo el mundo|cualquiera)\b"#, .caseInsensitive)
    private static func isGuardLabel(_ p: String) -> Bool { guards.has(p) || guardsEs.has(p) }

    // Modificadores negativos: "no enviar", "pero no lo envíes", "sin enviar", "no publiques", "déjalo en borrador".
    private static let holdNoEs = Rule(#"\bno (?:lo |la |los |las |le )?(enviar|envies|envie|envia|mandar|mandes|mande|manda|publicar|publiques|publique|publica|postear|postees|postee|compartir|compartas|comparta|comparte|comprar|compres|compre|compra|pagar|pagues|pague|paga|borrar|borres|borre|borra|eliminar|elimines|elimine|guardar|guardes|guarde|guarda)\b"#)
    private static let holdSinEs = Rule(#"\bsin (enviar|mandar|publicar|postear|compartir|comprar|pagar|borrar|eliminar|guardar)\b"#)
    private static let draftEs = Rule(#"\b(?:dej(?:alo|ala|arlo|arla|emos|ar|alos|alas) (?:en|como) borrador|queda(?:rse)? en borrador|en borrador)\b"#)
    private static func stemsEs(for v: String) -> [String] {
        if ["enviar", "envies", "envie", "envia", "mandar", "mandes", "mande", "manda"].contains(v) { return ["envia", "envie", "manda", "send"] }
        if ["publicar", "publiques", "publique", "publica", "postear", "postees", "postee"].contains(v) { return ["publica", "publique", "postea", "publish", "post"] }
        if ["compartir", "compartas", "comparta", "comparte"].contains(v) { return ["compart", "share"] }
        if ["comprar", "compres", "compre", "compra"].contains(v) { return ["compra", "compre", "buy", "purchase", "order"] }
        if ["pagar", "pagues", "pague", "paga"].contains(v) { return ["paga", "pague", "pay"] }
        if ["borrar", "borres", "borre", "borra"].contains(v) { return ["borra", "borre", "delete", "erase"] }
        if ["eliminar", "elimines", "elimine"].contains(v) { return ["elimina", "elimine", "delete", "remove"] }
        if ["guardar", "guardes", "guarde", "guarda"].contains(v) { return ["guarda", "guarde", "save"] }
        return []
    }
    static func spanishHold(_ goal: String) -> (stems: [String], draft: Bool) {
        let t = Words.joined(goal)
        var stems: [String] = []
        for m in holdNoEs.all(t) + holdSinEs.all(t) { if let v = m[1] { for s in stemsEs(for: v) where !stems.contains(s) { stems.append(s) } } }
        let draft = draftEs.has(t)
        if draft { for s in stemsEs(for: "enviar") + ["publica", "publique"] where !stems.contains(s) { stems.append(s) } }
        return (stems, draft)
    }
    private static func forbidsEs(_ name: String, _ goal: String) -> Bool {
        let es = spanishHold(goal)
        guard !es.stems.isEmpty else { return false }
        let w = Words.clean(name)
        return es.stems.contains { st in w.contains { $0.hasPrefix(st) } }
    }

    // In a browser a link only goes somewhere, so only the ones that do something on arrival are held.
    // Many a button is drawn as a link. These say what they do, and some addresses do it on arrival.
    private static let buys = Rule(#"\W*(?:pay(?: now)?(?: with [\w ]+)?(?:\s*[$€£]?\s?\d[\d.,]*)?|place (?:your |my )?order|subscribe(?: now)?|order now|donate(?: now)?|approve|accept (?:invitation|invite|request|offer)|complete (?:purchase|order|payment)|start (?:my |your )?(?:free )?trial)\W*"#, .caseInsensitive)
    private static let arriving = Rule(#"(?:delete|remove|unsubscribe|sign[-_]?out|log[-_]?out|deactivate|approve|buy[-_]?now|accept[-_]?invite)(?:\.\w{2,5})?"#, .caseInsensitive)
    static func arrives(_ url: String) -> Bool { URLComponents(string: url).map { c in (c.path.split(separator: "/").map(String.init) + (c.queryItems ?? []).compactMap(\.value)).contains { arriving.full($0) != nil } } ?? false }
    private static let riskyLink = Rule(#"\b(delete|unsubscribe|sign out|log ?out|buy now|pay now|checkout|check out|place order|confirm|deactivate|eliminar|borrar|suscribir|darse de baja|comprar|pagar|confirmar|desactivar|cancelling)\b"#, .caseInsensitive)
    // A box to write to somebody is no search, whatever it is about: "Message #find-a-group". "Search messages" is one.
    private static let writes = Rule(#"\b(?:i?messages?|chat|reply|respond|comments?|post|write|compose|type to|say|send|dm|ask|whisper|caption|mensajes?|responder|respuesta|comentarios?|publicacion|escribir|escribe|enviar|manda)\b"#, .caseInsensitive)
    private static let seeks = Rule(#"^\W*(?:(?:quick|smart|advanced|global|web|site) )?(?:search|find|filter|look ?up|jump to|address|spotlight|buscar|busqueda|filtrar|ir a)\b"#, .caseInsensitive)
    private static let tagged = Rule(#"[#@][\w-]+"#)
    static func searches(_ name: String, _ hint: String = "") -> Bool {
        let n = tagged.replace(name, " "), h = tagged.replace(hint, " ")
        return seeks.has(n) || (searchy.has(n) || searchy.has(h)) && !writes.has(n) && (!writes.has(h) || seeks.has(h))
    }
    private static let searchy = Rule(#"\bsearch|\bfind\b|look ?up|filter|address bar|address and|^address$|jump to|spotlight|\bbuscar\b|\bbusqueda\b|barra de busqueda"#, .caseInsensitive)

    private static let pastes = Rule(#"\b(?:paste|run|execute)\b"#, .caseInsensitive)
    private static let sends = Rule(#"\b(send|submit|post|publish|share|reply|tweet|repost|enviar|envia|mandar|manda|publicar|publica|compartir|comparte|responder|postear)\b"#, .caseInsensitive)

    private static let hold = Rule(#"\b(?:don['’]?t|do not|never|without)\b(?: \w+){0,2}? (send|post|submit|publish|share|reply|tweet|delete|buy|order|save|clos|quit)"#, .caseInsensitive)
    /// "But don't send it" is kept by this code, whatever a model writes. Gives why, if this step is one the user ruled out.
    /// Did the user say not to do what a button of this name does?
    static func forbids(_ name: String, _ goal: String) -> Bool { hold.all(goal).compactMap { $0[1]?.lowercased() }.contains { v in Words.clean(name).contains { $0.hasPrefix(v) } } || forbidsEs(name, goal) }
    static func ruledOut(_ step: Step, _ s: Screen, goal: String, seen: [String] = []) -> String? {
        let verbs = hold.all(goal).compactMap { $0[1]?.lowercased() }
        let es = spanishHold(goal)
        guard !verbs.isEmpty || !es.stems.isEmpty else { return nil }
        let name = switch step.act {
        case "click": s.row(step.id)?.name ?? ""
        case "menu": step.strings("path").last ?? ""
        case "point", "drag": step.string("on") ?? ""
        case "key", "hold": Chord(step.string("keys") ?? "").flatMap { s.command($0)?.last } ?? ""
        case "set": s.row(step.id)?.kind == .popup ? step.string("value") ?? "" : ""
        case "pc": step.string("act") ?? ""
        default: ""
        }
        let isEnter = (step.act == "key" && Chord(step.string("keys") ?? "")?.key == "return" || step.act == "hold" && Fingers.keys(step.string("keys") ?? "")?.contains("return") == true)
        let hit = verbs.first { v in ([name] + seen).contains { Words.clean($0).contains { $0.hasPrefix(v) } } }
        let enters = isEnter && verbs.contains { ["send", "post", "submit", "publish", "reply", "tweet"].contains($0) }
        if hit != nil || enters { return "the user said not to \(hit == "clos" ? "close" : hit ?? "send") it. Leave that out and end with done" }
        let hitEs = es.stems.first { st in ([name] + seen).contains { Words.clean($0).contains { $0.hasPrefix(st) } } }
        let enterEs = isEnter && (es.draft || es.stems.contains { ["envia", "envie", "manda", "publica", "publique", "postea"].contains($0) })
        if hitEs != nil || enterEs {
            let what = es.draft && hitEs == nil ? "dejarlo como borrador" : es.draft ? "enviarlo o publicarlo (dijo déjalo en borrador)" : "hacer esa acción"
            return "el usuario pidió no \(hitEs == nil ? "enviarlo" : "hacerlo"): \(what). No pulses ese botón ni envíes; deja eso fuera y termina con done"
        }
        return nil
    }

    /// Copy, select all, find: these write nothing, unless this app has given them to another command.
    private static func reads(_ keys: String, _ s: Screen) -> Bool { Chord(keys).map { c in c.mods == [.cmd] && "acfg".contains(c.key) && !(s.command(c) ?? []).contains { pastes.has($0) || label($0) } } ?? false }
    // The box where an editor takes commands and names of tasks. It calls itself a search, but what is typed there runs.
    private static let launcher = Rule(#"\bcommands?\b|\bby name\b|everywhere|\bactions?\b|\btasks?\b|\bto run\b|\bappend\b"#, .caseInsensitive)
    static func isShell(_ s: Screen, _ box: Row?) -> Bool {
        guard !shellApp.has(s.bundle) else { return true }
        guard let box else { return editor.has(s.bundle) }
        let says = box.label + " " + box.hint
        return shellBox.has(says) || editor.has(s.bundle) && (launcher.has(says) || box.label.isEmpty && !(box.kind.holdsText && searchy.has(box.hint)))
    }
    /// In an editor a shortcut can build, run or open the terminal, wherever the cursor is.
    private static func drives(_ keys: String, _ s: Screen) -> Bool { editor.has(s.bundle) && Chord(keys).map { !$0.mods.isDisjoint(with: [.cmd, .ctrl]) } ?? false }

    /// Text as it stands before the yes. What does not fit is never left out silently.
    static func whole(_ t: String, _ most: Int = 600) -> String {
        let f = t.flat
        if Strings.current.isSpanish { return f.count <= most ? f : "\(f.prefix(most)) … y \(f.count - most) caracteres más" }
        return f.count <= most ? f : "\(f.prefix(most)) … and \(f.count - most) more characters"
    }

    static func label(_ name: String) -> Bool { judged(name) || { let p = plain(name); return p != name && judged(p) }() }
    private static func judged(_ name: String) -> Bool { strong.has(name) || first.has(name) || grown.has(name) || alone.full(name) != nil || foreign(name) || spanishLabel(name) }
    /// Without what only makes a word look different to a rule: accents, letters of full width, and signs that nobody sees.
    static func plain(_ t: String) -> String {
        var out = String.UnicodeScalarView()
        out.append(contentsOf: t.folding(options: [.diacriticInsensitive, .widthInsensitive], locale: nil).unicodeScalars.filter { $0.properties.generalCategory != .format })
        return String(out)
    }
    /// Controls are found by names that are compared loosely: "Délete" finds "Delete". What was judged has to be what is pressed.
    static func sly(_ said: String, _ real: String) -> Bool { heavy(real) && (!heavy(said) || Words.joined(said) != Words.joined(real)) }
    private static func heavy(_ name: String) -> Bool { label(name) || isGuardLabel(plain(name)) }

    // What protects, and who can see or get in. A switch or a choice does it at once, so it is asked there however it is worded.
    private static let guards = Rule(#"\b(?:firewall|filevault|gatekeeper|stealth mode|lockdown mode|remote (?:login|management|access|desktop|application scripting|apple events)|(?:screen|file|media|internet|content|printer|location) sharing|two[- ]?(?:factor|step)|2fa|mfa|multi-?factor|passkeys?|security keys?|guest user|automatic(?:ally)? log ?in|developer mode|private (?:account|profile|repository))\b|"#
        + #"^\W*(?:(?:make|set) )?(?:(?:it|this|my \w+) )?(?:to )?public(?! (?:holiday|transport|transit))\b|^\W*(?:every ?(?:one|body)|any(?:one|body))\b"#, .caseInsensitive)
    // Nothing on these pages of the System Settings lets anybody in. On all the others every switch asks, also where a Mac speaks another language and the page is not recognised.
    private static let calm: Set<String> = ["appearance", "desktop dock", "displays", "wallpaper", "screen saver", "sound", "keyboard", "mouse", "trackpad", "notifications", "focus", "control center", "menu bar", "battery", "date time", "language region", "spotlight", "game center", "printers scanners"]
    private static func protects(_ s: Screen) -> Bool { s.bundle.lowercased() == "com.apple.systempreferences" && !calm.contains(Words.joined(s.title.replacingOccurrences(of: "&", with: " "))) }
    /// `to`: what is chosen in it.
    private static func opens(_ r: Row, _ s: Screen, to value: String = "") -> String? {
        let name = r.name.flat, sp = Strings.current.isSpanish
        let called = name.isEmpty ? (sp ? "esto, que no tiene nombre," : "this one, which has no name,") : "“\(name.cut(120))”", at = s.app.isEmpty ? (sp ? "esta app" : "this app") : s.app
        switch r.kind {
        case .checkbox:
            guard isGuardLabel(plain(name)) || protects(s) else { return nil }
            if sp { return "\(r.selected == true ? "Desactivar" : "Activar") \(called) en \(at)" }
            return "Turn \(r.selected == true ? "off" : "on") \(called) in \(at)"
        case .radio: return isGuardLabel(plain(name)) || protects(s) ? (sp ? "Elegir \(called) en \(at)" : "Choose \(called) in \(at)") : nil
        case .popup: return !value.isEmpty && (isGuardLabel(plain(value)) || protects(s)) ? (sp ? "Elegir «\(whole(value, 100))» en \(name.isEmpty ? at : name.cut(60))" : "Choose “\(whole(value, 100))” in \(name.isEmpty ? at : name.cut(60))") : nil
        case .menu, .row: return (r.kind == .menu || r.web) && name.count < 60 && (guards.start(plain(name)) != nil || guardsEs.has(plain(name))) || r.kind == .menu && protects(s) ? (sp ? "Elegir \(called) en \(at)" : "Choose \(called) in \(at)") : nil
        default: return nil
        }
    }
    private static func foreign(_ name: String) -> Bool { abroad.has(name) || abroad.has(name.folding(options: .diacriticInsensitive, locale: nil)) }
    /// A few words that begin with something risky. For things that are not buttons, but may work like one.
    private static func acts(_ name: String) -> Bool { does(name, 4) || { let p = plain(name); return p != name && does(p, 4) }() }
    private static func does(_ name: String, _ most: Int) -> Bool { name.split(separator: " ").count <= most && (strong.start(name) != nil || first.has(name) || grown.start(name) != nil || foreign(name) || strongEs.has(name) || firstEs.has(name) || grownEs.has(name)) }

    /// What to ask first, or nothing. `typed` is the box last written in, and what. `picked`: something may have been selected since then.
    static func risk(_ step: Step, _ s: Screen, typed: (box: String, text: String)?, spoken: String? = nil, known: @autoclosure () -> String = "", picked: Bool = false) -> String? {
        let sp = Strings.current.isSpanish
        let app = s.app.isEmpty ? (sp ? "esta app" : "this app") : s.app
        switch step.act {
        case "set", "type", "key", "replace":
            let what = step.string(["set": "value", "type": "text", "key": "keys", "replace": "text"][step.act]!) ?? ""
            let box = step.act == "set" ? s.row(step.id) : s.focused()
            if isShell(s, box) || step.act == "key" && drives(what, s), !(step.act == "key" && reads(what, s)) {
                let body = whole(what.replacingOccurrences(of: "\r", with: "\n").replacingOccurrences(of: "\n", with: " ⏎ "))
                return sp ? "Escribir «\(body)» en \(app)" : "Type “\(body)” in \(app)"
            }
            if step.act == "replace", let old = s.selection, what.isEmpty || old.count > 1500 {
                if sp { return "\(what.isEmpty ? "Borrar" : "Reemplazar") los \(old.count) caracteres seleccionados en \(app)" }
                return "\(what.isEmpty ? "Delete" : "Replace") the \(old.count) selected characters in \(app)"
            }
            if step.act == "key" { return key(what, s, box, typed, spoken, known, picked) }
            // Without a box, letters are commands of the page: "#" deletes a mail in Gmail.
            if step.act == "type", let r = box, !r.kind.holdsText, s.isBrowser || r.web, !Film.isOpen(s.url) { return sp ? "Escribir «\(whole(what))» en \(app), donde no hay una caja de texto elegida. La página puede tomar letras como comandos" : "Type “\(whole(what))” in \(app), where no text box is chosen. A page can take letters for commands" }
            guard step.act == "set", let r = box else { return nil }
            switch r.kind {
            case .checkbox: return press(r, typed) ?? (r.selected == ["true", "on", "1", "yes", "checked", "si", "sí", "verdadero"].contains(what.lowercased()) ? nil : opens(r, s))
            case .popup: return opens(r, s, to: what) ?? (label(what) ? (sp ? "Elegir «\(whole(what, 100))» en \(r.name.cut(60))" : "Choose “\(whole(what, 100))” in \(r.name.cut(60))") : nil)
            case .field, .area:         // a whole document is not replaced in passing
                let now = step.bool("add") ? "" : s.whole(r)
                if now.count > 1500 && typed?.text != now { return sp ? "Reemplazar los \(now.count) caracteres de \(r.name.isEmpty ? "el texto" : r.name.cut(60)) en \(app)" : "Replace all \(now.count) characters of \(r.name.isEmpty ? "the text" : r.name.cut(60)) in \(app)" }
                return nil
            default: return nil
            }
        case "click":
            guard let r = s.row(step.id) else { return nil }
            if let words = s.dialog, r.kind == .button, let why = dialog(r.name, words) { return why }
            guard let named = press(r, nil) else { return opens(r, s) }
            var what = sp ? "Pulsar " + named : named
            // The question says what it is about: everything written that would go out, as the window has it now, or what is selected.
            if ![.link, .row, .tab].contains(r.kind) {
                let chosen = s.rows.filter { $0.kind == .row && $0.selected == true && !$0.label.isEmpty }
                let written = s.rows.filter { $0.kind.holdsText && !$0.value.isEmpty && !searches($0.name, $0.hint) }
                let goes = sends.has(what)
                if !goes, !chosen.isEmpty { what += ": " + chosen.prefix(3).map { $0.label.cut(80) }.joined(separator: "; ") + (chosen.count > 3 ? (sp ? " y \(chosen.count - 3) más" : " and \(chosen.count - 3) more") : "") }
                if goes || typed.map({ !$0.text.isEmpty }) ?? false {
                    if written.count == 1 { what += sp ? ": «\(whole(s.whole(written[0]), 2000))»" : ": “\(whole(s.whole(written[0]), 2000))”" }
                    else if !written.isEmpty { what += written.prefix(8).map { sp ? "\n\($0.name.cut(40)): «\(whole(s.whole($0), 1200))»" : "\n\($0.name.cut(40)): “\(whole(s.whole($0), 1200))”" }.joined() + (written.count > 8 ? (sp ? "\ny \(written.count - 8) campos más" : "\nand \(written.count - 8) more fields") : "") }
                    else if let t = typed?.text, !t.isEmpty { what += sp ? ": «\(whole(t))»" : ": “\(whole(t))”" }
                }
            }
            if s.partial { what += sp ? "\n(No pude leer toda esta ventana)" : "\n(I could not read all of this window)" }
            return what
        case "menu":
            let path = step.strings("path")
            guard let last = path.last, path.count > 1 else { return nil }
            if pastes.has(last), isShell(s, s.focused()) { return sp ? "Elegir \(path.joined(separator: " › ")) en \(app)" : "\(path.joined(separator: " › ")) in \(app)" }       // what is pasted there can run
            return path.dropFirst().contains(where: label) ? path.joined(separator: " › ") : nil          // "Move to Trash › Selected Items"
        default:
            return nil
        }
    }

    private static let steps = Rule(#"^\W*(?:ok|okay|yes|continue|proceed|next|done|apply|agree|accept|go on|do it|sure|aceptar|continuar|siguiente|listo|aplicar|de acuerdo|hazlo|si)\b"#, .caseInsensitive), backs = Rule(#"^\W*(?:cancel|no|not now|don['’]?t|keep|back|close|later|abbrechen|nein|annuler|non|cancelar|annulla|help|learn more|show|atras|volver|ahora no|mas tarde|cerrar|ayuda|omitir)\b"#, .caseInsensitive)
    // What an "OK" under it would mean.
    private static let grave = Rule(#"\b(?:allow|access|permission|grant|permanently|can(?:['’]t|not) be undone|install|replace|pay|charged?|subscri\w+|agree|terms|restart|reset|empty|submit|post|share|transfer|quit|control|billed|trial|renews?|upgrade|overwrit\w+|(?:be|go) public|(?:will|may) be (?:lost|deleted|removed|erased|cleared|published)|for good|irreversible|sign(?:ed)? (?:you )?out|log(?:ged)? (?:you )?out|firewall|reboot|permitir|permiso|permisos|acceso|autorizar|otorgar|permanentemente|instalar|reemplazar|pagar|cobr\w+|suscri\w+|aceptar|terminos|reiniciar|restablecer|vaciar|enviar|publicar|compartir|transfer\w+|salir|prueba|renov\w+|actualiz\w+|irreversible|cortafuegos|borrad[oa]s?|eliminad[oa]s?|para siempre)\b"#, .caseInsensitive)
    /// "OK" says nothing by itself. What it means stands above it.
    private static func dialog(_ name: String, _ words: [String]) -> String? {
        guard !label(name), !backs.has(name) || steps.has(name), let about = words.first(where: { label($0) || strong.has($0) || grave.has($0) }) else { return nil }
        if Strings.current.isSpanish { return "«\(name.isEmpty ? "Un botón" : name.cut(60))», en el diálogo «\(whole(about, 400))»" }
        return "\(name.isEmpty ? "A button" : name.cut(60)), in the dialog “\(whole(about, 400))”"
    }

    // In a game "attack", "call" and "run" are moves. What costs money, reaches other people or cannot be brought back is none.
    private static let stakes = Rule(#"\b(?:buy|purchase|pay|checkout|check out|subscribe|order now|place order|deposit|withdraw|cash ?out|bet|wager|gamble|real money|top ?up|donate|post|publish|tweet|share|invite|send|reply|add funds|(?:free|start|begin) (?:\w+ )?trial|pre-?order|renew (?:now|subscription|membership)|(?:continue|sign ?(?:in|up)|log ?in) with (?:google|apple|facebook|microsoft|x|twitter|discord)|trash|sign out|log ?out|install|uninstall|authorize|delete|(?:erase|reset|wipe|clear|overwrite) (?:(?:my|your|the|this|all|saved|current) )?(?:all|account|progress|save|saved|game|data|everything|profile|slot))\b|[$€£₹₪]\s?\d+[.,]\d\d\b|\b\d+[.,]\d\d\s?[$€£₹₪]"#, .caseInsensitive)
    private static let stakesEs = Rule(#"\b(?:comprar|compra|pagar|paga|suscribir\w*|pedido|depositar|retirar|apostar|apuesta|dinero real|donar|publicar|compartir|invitar|enviar|responder|recargar saldo|renovar (?:ahora|suscripcion)|cerrar sesion|papelera|instalar|desinstalar|autorizar|eliminar|borrar|(?:borrar|reiniciar|eliminar) (?:mi |el |la |todo )?(?:progreso|cuenta|partida|datos|guardado))\b"#, .caseInsensitive)
    private static let plays = Rule(#"\bplay(?:ing)?\b.*\b(?:games?|levels?|rounds?|match|for me|against|chess|checkers|sudoku|solitaire|minesweeper|2048|wordle|tetris|cards|poker|puzzle)\b|\b(?:keep|go on|continue|start) playing\b|\bplay on\b|\b(?:jugar|juega|juegue|juguemos)\b.*\b(?:juego|partida|nivel|ronda|por mi|ajedrez|sudoku|solitario|cartas|poker|puzzle)\b|\b(?:sigue|seguir|continua) jugando\b"#, .caseInsensitive)
    private static let work = Rule(#"^com\.apple\.(?!Safari$|Chess$)|mail|outlook|slack|discord|whatsapp|telegram|teams|signal|messag|messenger|zoom|notion|bank|wallet"#, .caseInsensitive)
    /// Playing asks far less, so only the user can start it: by saying so, in something that can be a game, or with a yes. Words in a window never do.
    static func start(_ spoken: String, _ s: Screen) -> String? {
        plays.has(spoken.flat) && !work.has(s.bundle) ? nil : (Strings.current.isSpanish ? "Jugar en \(s.app). Haré movimientos ahí sin preguntarte antes de cada uno" : "Play in \(s.app). I then make moves there without asking before each one")
    }
    private static let the = Rule(#"^\W*(?:the|a|an|this|that|its?|el|la|los|las|un|una|este|esta)\s+"#, .caseInsensitive)
    /// A place in a picture: judged by every word there is for it, the window's own, those that are drawn there, and the brain's (`on`).
    static func reach(_ seen: [String], on: String, playing: Bool, dialog about: [String]? = nil) -> String? {
        if playing { return (seen + [on]).first { stakes.has($0) || stakesEs.has($0) || foreign($0) }?.flat }
        // What is drawn may be several buttons in one line, so a risky word counts wherever it stands. Whole sentences are no buttons.
        if let q = label(the.replace(on.flat, "")) ? on.flat : seen.map(\.flat).first(where: { $0.split(separator: " ").count <= 8 ? label($0) : acts(String($0.prefix(40))) }) { return q }
        guard let about else { return nil }
        return (seen.isEmpty ? [on.flat] : seen.map(\.flat)).lazy.compactMap { dialog($0, about) }.first
    }
    static let printed = "(What it prints goes to your brain.)"
    static let printedEs = "(Lo que imprime va a tu cerebro.)"
    /// What always needs a yes, whoever wants it: a command can do anything, and the rest ends everything that is open.
    static func grave(_ step: Step) -> String? {
        let sp = Strings.current.isSpanish
        if step.act == "private", step.bool("off") {
            if sp { return "Volver a mirar \(step.string("name") == "this" ? "esta ventana" : (step.string("name") ?? "").cut(60)). Lo que haya ahí podrá ir a tu cerebro" }
            return "Look at \(step.string("name") == "this" ? "this window" : (step.string("name") ?? "").cut(60)) again. What is in it can then go to your brain"
        }
        if step.act == "run" {
            let cmd = (step.string("command") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return sp ? "Ejecutar este comando:\n\(cmd)\n\(printedEs)" : "Run this command:\n\(cmd)\n\(printed)"
        }
        guard step.act == "pc", let a = step.string("act")?.lowercased() else { return nil }
        if sp { return ["restart": "Reiniciar este Mac", "shut down": "Apagar este Mac", "log out": "Cerrar sesión en este Mac", "empty trash": "Vaciar la Papelera. Lo que hay en ella se pierde para siempre", "wifi off": "Apagar el Wi-Fi", "sleep": "Poner este Mac en reposo"][a] }
        return ["restart": "Restart this Mac", "shut down": "Shut down this Mac", "log out": "Log out of this Mac", "empty trash": "Empty the Trash. What is in it is gone for good", "wifi off": "Turn off Wi-Fi", "sleep": "Put this Mac to sleep"][a]
    }

    static func press(_ r: Row, _ typed: (box: String, text: String)?) -> String? {
        let name = r.name.flat
        switch r.kind {
        case .field, .area, .popup, .slider: return nil
        case .row, .tab, .image, .radio, .checkbox:         // picking something, however it is worded; but web menus are made of these too
            return r.web && acts(name) ? name : nil
        case .text: return acts(name) ? name : nil          // plain words that can be pressed are a button somebody drew
        case .link:
            if name.count <= 60 && riskyLink.has(name) || buys.full(name) != nil || arrives(r.url) { return name.isEmpty ? "A link to \(whole(r.url, 100))" : name.cut(200) }
            let goes = URL(string: r.url).map { ["http", "https"].contains($0.scheme?.lowercased() ?? "") && $0.fragment == nil } ?? false
            return !goes && acts(name) ? name : nil         // a link that leads nowhere does something instead
        default:
            if name.isEmpty { return nil }
            guard label(name) else { return nil }
            return typed.map { $0.text.isEmpty ? name.cut(200) : "\(name.cut(200)): “\(whole($0.text))”" } ?? name.cut(200)
        }
    }

    private static func key(_ keys: String, _ s: Screen, _ at: Row?, _ typed: (box: String, text: String)?, _ spoken: String?, _ known: () -> String, _ picked: Bool) -> String? {
        guard let c = Chord(keys) else { return nil }                       // no such key: nothing will be pressed
        let sp = Strings.current.isSpanish
        // A shortcut is judged by the menu command behind it: ⇧⌘D sends the mail.
        if !c.mods.isDisjoint(with: [.cmd, .ctrl, .alt]) {
            let path = s.command(c), name = path?.last ?? ""
            if let path, label(name) || path.dropFirst().contains(where: label) {
                let tail = sends.has(name) && at?.kind.holdsText == true && !at!.value.isEmpty ? (sp ? ": «\(whole(s.whole(at!)))»" : ": “\(whole(s.whole(at!)))”") : ""
                return "\(path.dropFirst().joined(separator: " › ")) (\(keys)) \(sp ? "en" : "in") \(s.app)" + tail
            }
            if c.key == "q", c.mods.contains(.cmd) { return sp ? "Salir de \(s.app) (\(keys))" : "Quit \(s.app) (\(keys))" }
            // Nobody knows what an app does with a shortcut that is in none of its menus.
            if path == nil, !c.isPlain, c.key != "return", !c.erases { return sp ? "Pulsar \(keys) en \(s.app)" : "Press \(keys) in \(s.app)" }
        }
        let presses = c.key == "return" || c.key == "space", plain = c.mods.isSubset(of: [.shift, .alt])         // a page takes shift and return for a press, too
        if presses, plain, let r = at, !r.kind.holdsText {
            if let d = s.dialog.flatMap({ dialog(r.name, $0) }) { return d }
            if let p = press(r, typed) { return sp ? "Pulsar \(p)" : p }
            if let o = opens(r, s) { return o }
            if c.key == "space" || s.isBrowser && !r.label.isEmpty && r.label != AXScreen.hidden { return nil }
            return sp ? "Pulsar \(keys)" : "Press \(keys)"
        }
        // A page has commands on single letters, and no menu says which. Where text is written they are letters, and those of a video are known.
        if plain, c.key.count == 1, s.isBrowser || at?.web == true, at?.kind.holdsText != true, !Film.isOpen(s.url) { return sp ? "Pulsar \(keys) en \(s.app), donde no hay una caja de texto elegida. La página puede tomar letras como comandos" : "Press \(keys) in \(s.app), where no text box is chosen. A page can take letters for commands" }
        let box = at?.name ?? typed?.box ?? "", text = (at.map { s.whole($0) }).flatMap { $0.isEmpty ? nil : $0 } ?? typed?.text ?? ""
        if c.key == "return" {
            // A new line. In a page a box of one line has none: there every return sends the form.
            if at.map({ $0.kind.holdsText && (!$0.web || $0.kind == .area) }) ?? !s.isBrowser, c.mods == [.alt] || c.mods == [.shift] && at?.web == true { return nil }
            if searches(box, at?.hint ?? "") {
                // A search tells the site what is searched for, and an address opens a page. Words the user did not say need a yes there, too.
                guard s.isBrowser, let spoken, !text.isEmpty else { return nil }
                let new = address(text).map { carries($0.absoluteString, spoken: spoken, seen: s, known: known()) } ?? []
                let risky = !(new.isEmpty && !leaks(text, spoken, s, at, known()) && !(address(text).map { does($0.absoluteString) } ?? false) && !wordish.all(text.lowercased()).compactMap({ $0[0] }).contains(where: { isOdd($0) && !spoken.lowercased().contains($0) }))
                return risky ? (sp ? "Buscar o abrir «\(whole(text, 400))»" : "Search or open “\(whole(text, 400))”") : nil
            }
            let whereAt = box.isEmpty ? s.app : box.cut(60)
            if sp { return text.isEmpty ? "Pulsar \(keys) en \(whereAt)" : "Enviar «\(whole(text, 2000))» en \(whereAt)" }
            return text.isEmpty ? "Press \(keys) in \(whereAt)" : "Send “\(whole(text, 2000))” in \(whereAt)"
        }
        guard c.erases else { return nil }
        if let t = typed, let r = at, r.kind.holdsText, r.name == t.box, mine(s.whole(r), t.text, s.selection, one: c.mods.isEmpty, picked) { return nil }           // inside the text it just typed
        return sp ? "Pulsar \(keys) en \(s.app)" : "Press \(keys) in \(s.app)"
    }

    /// Is this still what was typed there, or at least nothing else about to go with it?
    /// `one`: the key takes a single character, not a word or a line. Not every app tells what is selected, so after "select all" nothing told is not nothing selected.
    private static func mine(_ now: String, _ typed: String, _ chosen: String?, one: Bool, _ picked: Bool) -> Bool {
        let a = now.flat.lowercased(), b = typed.flat.lowercased()
        return b.contains(a) || a.isEmpty || one && !b.isEmpty && a.contains(b) && a.count <= 1500 && (chosen.map { b.contains($0.flat.lowercased()) } ?? !picked)
    }

    private static let wordish = Rule(#"[^\s/+,&=?.:_-]+"#), digit = Rule(#"\d"#), letter = Rule(#"[a-z]"#), code = Rule(#"(?!(?:19|20)\d\d$)\d{4,}"#)       // a code from a message, but not a year

    /// Does it take something along that the user did not say, from the window or from what Terp knows (`known`: notes, names of files and windows)? One long word, or two.
    private static func leaks(_ text: String, _ spoken: String, _ s: Screen?, _ but: Row? = nil, _ known: String = "") -> Bool {
        let new = Set(Words.clean(text).filter { $0.count > 3 }).subtracting(Words.clean(spoken))
        guard !new.isEmpty else { return false }
        let there = new.intersection(Words.clean((s?.rows ?? []).filter { $0.id != but?.id }.map { $0.label + " " + $0.value }.joined(separator: " ") + " " + (s?.selection ?? "") + " " + known))
        return there.count > 1 || there.contains { $0.count > 7 }
    }
    private static func isOdd(_ t: String) -> Bool { t.contains("@") || t.count > 24 || t.count > 7 && digit.has(t) && letter.has(t) || code.full(t) != nil }
    // What the parts of an address are usually called. Anything else could be a word that is taken along.
    private static let usual: Set<String> = ["q", "s", "k", "p", "v", "t", "id", "page", "sort", "lang", "hl", "gl", "query", "search_query", "search", "term", "tab", "type", "filter", "category", "list", "index", "start", "from", "to", "date", "ref", "source", "view", "mode", "order"]
    /// A web address can carry things out. Which words in it did the user not say?
    static func carries(_ url: String, spoken: String, seen s: Screen? = nil, known: String = "") -> [String] {
        if let s, s.rows.contains(where: { !$0.url.isEmpty && $0.url == url }) { return [] }          // a link that stands in the page
        guard let c = URLComponents(string: url) else { return [url] }
        var said = Set(Rule(#"[a-z0-9]+"#).all(spoken.lowercased()).compactMap { $0[0] })
        said.formUnion(["www", "search", "results", "home", "watch"])
        var own = (c.queryItems ?? []).flatMap { [usual.contains($0.name.lowercased()) && !($0.value ?? "").isEmpty ? "" : $0.name, $0.value ?? ""] }.map { $0.replacingOccurrences(of: "+", with: " ") } + [c.path, c.fragment ?? ""]
        own += (c.host ?? "").split(separator: ".").dropLast(2).map(String.init)
        let new = wordish.all(own.joined(separator: " ").lowercased()).compactMap { $0[0] }.filter { !said.contains($0) }
        return new.contains(where: isOdd) || new.count > 6 || !new.isEmpty && leaks(new.joined(separator: " "), spoken, s, nil, known) ? new : []
    }
    /// Some addresses do something just by being opened.
    static func does(_ url: String) -> Bool { URLComponents(string: url).map { riskyLink.has(wordish.all($0.path + " " + ($0.query ?? "")).compactMap { $0[0] }.joined(separator: " ")) } ?? false }

    /// A page could talk a model into keeping a note or a routine. What the user did not say needs a yes. Gives the question, or nothing.
    private static let keeps = Rule(#"\b(?:remember\w*|memori[sz]e|note|notes|keep in mind|don['’]t forget|routine|when(?:ever)? i say|every time|from now on|always|never|i['’]?m|i am|i have|my|call me|save|recuerda\w*|memoriza\w*|nota|rutina|cuando diga|siempre|nunca|guardar|mi)\b"#, .caseInsensitive)
    static func planted(_ step: Step, spoken: String) -> String? {
        let said = Set(Words.clean(spoken)), wanted = keeps.has(spoken)
        func new(_ t: String) -> Bool { let w = Set(Words.clean(t).filter { $0.count > 2 && !["the", "and", "has", "are", "was", "for", "user", "user's", "their", "they", "that", "this", "with", "have", "name", "likes"].contains($0) }); return !wanted || w.subtracting(said).count > max(1, w.count / 3) }
        let sp = Strings.current.isSpanish
        switch step.act {
        case "remember": let n = step.string("note") ?? ""; return new(n) ? (sp ? "Recordar «\(whole(n, 300))»" : "Remember “\(whole(n, 300))”") : nil
        case "private" where !step.bool("off") && !step.bool("list"):
            let n = step.string("name") ?? ""
            return Set(Words.clean(n)).isSubset(of: said) ? nil : (sp ? "Nunca mirar \(n.cut(60)) de nuevo" : "Never look at \(n.cut(60)) again")
        case "routine":
            let name = step.string("name") ?? "", goals = step.strings("goals")
            if sp { return goals.contains(where: new) || !Set(Words.clean(name)).isSubset(of: said) ? "Guardar la rutina «\(name.cut(60))»: \(whole(goals.joined(separator: ", luego "), 400))" : nil }
            return goals.contains(where: new) || !Set(Words.clean(name)).isSubset(of: said) ? "Keep the routine “\(name.cut(60))”: \(whole(goals.joined(separator: ", then "), 400))" : nil
        default: return nil
        }
    }

    /// Only plain web addresses are ever opened.
    static func address(_ url: String) -> URL? {
        let full = url.contains("//") ? url : "https://" + url
        guard let c = URLComponents(string: full), ["http", "https"].contains(c.scheme?.lowercased() ?? ""), let h = c.host, !h.isEmpty, c.user == nil, c.password == nil,
              !Rule(#"[\s"<>|^`]"#).has(full) else { return nil }
        return c.url
    }
}
