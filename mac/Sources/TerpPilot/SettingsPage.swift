import AVFoundation
import ServiceManagement
import SwiftUI
import TerpCore

private struct Line<Right: View>: View {
    var title: String, about = ""
    @ViewBuilder var right: Right
    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15, weight: .medium))
                if !about.isEmpty { Text(about).font(.system(size: 13)).foregroundStyle(Look.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 12)
            right
        }
    }
}

struct SettingsPage: View {
    @Bindable var terp: Assistant
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var voices: [AVSpeechSynthesisVoice] = []
    private var s: Strings { Strings(locale: terp.prefs.locale) }
    var body: some View {
        Page(title: s.settings) {
            Heading(text: s.languageTitle).padding(.top, -26)
            Block {
                Line(title: s.languageTitle, about: s.languageAbout) {
                    Picker(s.languageTitle, selection: $terp.prefs.locale) {
                        Text("Español (Chile)").tag("es-CL")
                        Text("Español (España)").tag("es-ES")
                        Text("English (US)").tag("en-US")
                    }.labelsHidden().fixedSize().accessibilityLabel(s.languageTitle)
                }
                if let w = terp.speechWarning { Text(w).font(.system(size: 12.5)).foregroundStyle(Look.amber).padding(.horizontal, 2) }
            }
            Heading(text: s.brainHeading)
            BrainPicker(terp: terp)
            Heading(text: s.talkingHeading)
            Block {
                Line(title: s.shortcutTitle, about: terp.shortcutTaken ? s.shortcutTakenAbout : s.shortcutAbout) {
                    Picker(s.shortcutTitle, selection: $terp.prefs.shortcut) { ForEach(Shortcut.choices.indices, id: \.self) { Text(Shortcut.choices[$0].name).tag($0) } }.labelsHidden().fixedSize()
                }
                Line(title: s.answerOutLoud, about: s.speakerButtonAbout) { Toggle(s.answerOutLoud, isOn: $terp.prefs.speaks).labelsHidden().toggleStyle(Switch()) }
                if terp.prefs.speaks {
                    Line(title: s.voiceTitle, about: s.voiceAbout) {
                        Picker(s.voiceTitle, selection: Binding(get: { Voice.best(terp.prefs.voice, locale: terp.prefs.locale)?.identifier ?? "" }, set: { terp.prefs.voice = $0; terp.sample($0) })) {
                            ForEach(voices, id: \.identifier) { Text($0.name + " (" + $0.language + ")").tag($0.identifier) }
                        }.labelsHidden().fixedSize()
                    }
                }
            }
            Heading(text: s.onScreenHeading)
            Block {
                Line(title: s.showPressesTitle, about: s.showPressesAbout) { Toggle(s.showPressesTitle, isOn: $terp.prefs.pointer).labelsHidden().toggleStyle(Switch()) }
                Line(title: s.keepBarTitle, about: s.keepBarAbout) { Toggle(s.keepBarTitle, isOn: $terp.prefs.bar).labelsHidden().toggleStyle(Switch()) }
                Line(title: s.placeOfBarTitle, about: terp.prefs.spot == nil ? s.placeOfBarAbout : s.whereDragged) { if terp.prefs.spot != nil { Button(s.putItBack) { terp.prefs.spot = nil }.buttonStyle(Pill()) } }
                Line(title: s.showInRecordings, about: s.showInRecordingsAbout) { Toggle(s.showInRecordings, isOn: $terp.prefs.recorded).labelsHidden().toggleStyle(Switch()) }
                Line(title: s.openAtLogin) {
                    Toggle(s.openAtLogin, isOn: Binding(get: { login }, set: { on in try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister(); login = SMAppService.mainApp.status == .enabled; if on, SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() } })).labelsHidden().toggleStyle(Switch())
                }
            }
            Heading(text: s.whatTerpMayDo)
            Permissions(terp: terp, all: true)
            Heading(text: s.neverLook)
            Privates(terp: terp)
            Text(s.securityNote)
                .font(.system(size: 13)).foregroundStyle(Look.dim).lineSpacing(3).padding(.top, 14).padding(.horizontal, 2)
        }
        .onAppear { voices = Voice.all(for: terp.prefs.locale); terp.permits.look(); login = SMAppService.mainApp.status == .enabled }
        .onChange(of: terp.prefs.locale) { _, _ in
            voices = Voice.all(for: terp.prefs.locale)
            if let v = Voice.best("", locale: terp.prefs.locale) { terp.prefs.voice = v.identifier }
        }
    }
}

/// Apps and sites that Terp stays out of.
struct Privates: View {
    var terp: Assistant
    @State private var name = ""
    @State private var wrong: String?
    private var s: Strings { Strings(locale: terp.prefs.locale) }
    private func add() { guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }; wrong = terp.neverLook(at: name); if wrong == nil { name = "" } }
    var body: some View {
        Block {
            ForEach(terp.privates) { shut in
                Line(title: shut.name, about: shut.bundle != nil ? s.theApp + (shut.bundle!.hasPrefix("com.apple.") ? "" : s.andItsSite) : shut.name.contains(".") ? s.thisSite : s.everyWindowNamed) {
                    Button(s.allowAgain) { terp.look(at: shut) }.buttonStyle(Pill(tall: 30)).accessibilityLabel("\(s.allowAgain): \(shut.name)")
                }
            }
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Box(text: $name, hint: s.isSpanish ? "Una app, un sitio o un nombre" : "An app, a site or a name").accessibilityLabel(s.neverLook).onSubmit(add)
                    Button(s.isSpanish ? "Añadir" : "Add", action: add).buttonStyle(Pill()).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Text(wrong ?? (s.isSpanish ? "O di «nunca mires Chase». Terp no lee, fotografía ni pulsa nada ahí. Los gestores de contraseñas siempre quedan fuera, también sus páginas en el navegador." : "Or say “never look at Chase”. Terp then reads, pictures and presses nothing there. Password managers are always left alone, also their pages in a browser.")).font(.system(size: 13)).foregroundStyle(wrong == nil ? Look.dim : Look.red).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct Permissions: View {
    @Bindable var terp: Assistant
    var all = false
    private var s: Strings { Strings(locale: terp.prefs.locale) }
    var body: some View {
        Block {
            row(s.accessibilityTitle, s.accessibilityAbout, terp.permits.hands) { terp.permits.askHands() }
            row(s.microphoneTitle, s.microphoneAbout, terp.permits.mic) { terp.permits.askMic() }
            if all {
                Line(title: s.picturesTitle, about: terp.prefs.brain == .apple ? s.picturesAboutApple : s.picturesAboutOther) {
                    if terp.prefs.pictures && !terp.permits.picture { Button(s.allow) { terp.permits.askPicture() }.buttonStyle(Pill()) }
                    Toggle(s.picturesTitle, isOn: $terp.prefs.pictures).labelsHidden().toggleStyle(Switch())
                }
            }
        }
    }
    private func row(_ t: String, _ about: String, _ on: Bool, _ ask: @escaping () -> Void) -> some View {
        Line(title: t, about: about) {
            if on { Label(s.allowed, systemImage: "checkmark").font(.system(size: 13.5, weight: .medium)).foregroundStyle(Look.lime).frame(height: 34) } else { Button(s.allow, action: ask).buttonStyle(Pill(kind: .main)) }
        }
    }
}

struct BrainPicker: View {
    @Bindable var terp: Assistant
    private var s: Strings { Strings(locale: terp.prefs.locale) }
    var short = false
    @State private var offered: [String] = []
    @State private var key = ""
    @State private var saved = false
    @State private var testing = false
    @State private var result: (Bool, String)?
    @State private var signed: Bool?                // nothing while it is being looked up
    @State private var signing = false
    @State private var gemini: [(id: String, title: String)] = []
    private var slot: String { terp.prefs.brain == .anthropic ? "anthropic" : Keychain.server(terp.prefs.serverAddress) }
    private var kinds: [BrainKind] { short ? BrainKind.allCases.filter { $0 != .anthropic } : BrainKind.allCases }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Block { ForEach(kinds) { k in choice(k) } }
            if signed == false { signIn }
            if !short { details } else if terp.prefs.brain == .server { mine }
        }
        .onChange(of: terp.prefs.serverAddress) { offered = []; key = "" }
        .onChange(of: terp.prefs.brain) { key = ""; result = nil }
        .task(id: terp.prefs.brain) {
            let k = terp.prefs.brain; signed = nil
            guard k.missing == nil, let yes = await k.login?.signedIn(), k == terp.prefs.brain else { return }
            signed = yes
            if yes, k == .antigravity, !short, gemini.isEmpty { gemini = await AntigravityBrain.models() }
        }
        // Not at every letter, and not while the window waits for it: the Keychain can take its time.
        .task(id: slot) {
            saved = false; let s = slot
            try? await Task.sleep(for: .milliseconds(200)); if Task.isCancelled { return }
            let have = await Task.detached { !Keychain.get(s).isEmpty }.value
            if s == slot { saved = have }
        }
    }

    private func choice(_ k: BrainKind) -> some View {
        let on = terp.prefs.brain == k, no = k.missing
        return Button { terp.prefs.brain = k } label: {
            HStack(alignment: .top, spacing: 13) {
                ZStack { Circle().strokeBorder(on ? Look.lime : Look.off, lineWidth: 1.5); if on { Circle().fill(Look.lime).padding(4.5) } }.frame(width: 18, height: 18).padding(.top, 1)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) { Text(k.title).font(.system(size: 15, weight: .medium)); if k.staysHere { Label(s.privateBadge, systemImage: "lock.fill").font(.system(size: 11.5, weight: .medium)).foregroundStyle(Look.lime) } }
                    Text(no ?? k.about).font(.system(size: 13)).foregroundStyle(Look.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }.contentShape(.rect)
        }
        .buttonStyle(.plain).disabled(no != nil).opacity(no == nil ? 1 : 0.5).accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Found, but signed out. Its own page opens in the browser, and Terp waits for it.
    private var signIn: some View {
        let k = terp.prefs.brain, name = k == .claude ? "Claude Code" : "Antigravity"
        return HStack(spacing: 12) {
            Text(signing ? "Finish in your browser. I am waiting." : k == .claude ? "Claude Code is here, but signed out. The Claude app keeps its own sign-in to itself, so Terp needs one of its own, once." : "\(name) is here, but signed out.")
                .font(.system(size: 13.5)).foregroundStyle(Look.dim).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(signing ? "Waiting" : "Sign in") {
                signing = true; result = nil
                Task {
                    let yes = await k.login?.signIn() ?? false
                    signing = false
                    guard terp.prefs.brain == k else { return }
                    signed = yes; terp.renew()
                    if yes { if k == .antigravity, !short { gemini = await AntigravityBrain.models() } } else { result = (false, "\(name) is still signed out.") }
                }
            }.buttonStyle(Pill(kind: .main)).disabled(signing)
        }
    }
    /// A model from the list the plan offers, or by name while there is no list.
    @ViewBuilder private func pick(_ t: String, _ v: Binding<String>, _ hint: String) -> some View {
        if gemini.isEmpty { field(t, v, hint) } else {
            HStack {
                Text(t).font(.system(size: 13.5)).foregroundStyle(Look.dim).frame(width: 170, alignment: .leading).accessibilityHidden(true)
                Menu(gemini.first { $0.id == v.wrappedValue }?.title ?? v.wrappedValue) { ForEach(gemini, id: \.id) { m in Button(m.title) { v.wrappedValue = m.id } } }.menuStyle(.button).buttonStyle(Pill()).fixedSize().accessibilityLabel(t)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder private var details: some View {
        let k = terp.prefs.brain
        VStack(alignment: .leading, spacing: 10) {
            switch k {
            case .apple: EmptyView()
            case .chatgpt: field("Model", $terp.prefs.chatgptModel, "Best available")
            case .claude, .anthropic:
                if k == .anthropic { secret("Key") }
                field("Model for steps", $terp.prefs.claudeModel, "claude-sonnet-5-6"); field("Model for hard questions", $terp.prefs.thinkerModel, "claude-opus-5-6")
            case .antigravity: pick("Model for steps", $terp.prefs.geminiModel, "gemini-4-hydrogen-low"); pick("Model for hard questions", $terp.prefs.geminiThinker, "gemini-4-neon-medium")
            case .server:
                field("Address", $terp.prefs.serverAddress, "http://127.0.0.1:11434/v1"); HStack(spacing: 8) { field("Model", $terp.prefs.serverModel, "Name of the model"); find }; secret("Key, if it needs one")
                Toggle("It can look at pictures", isOn: $terp.prefs.serverSees).font(.system(size: 13.5))
                Toggle("Let it think before each step (slower, and better for some small models)", isOn: $terp.prefs.serverThinks).font(.system(size: 13.5))
            }
            HStack(spacing: 12) {
                Button(testing ? "Trying" : "Try this brain") { testing = true; result = nil; Task { let no = await terp.test(); result = (no == nil, no ?? "It works."); testing = false } }.buttonStyle(Pill()).disabled(testing)
                if let result { Text(result.1).font(.system(size: 13.5)).foregroundStyle(result.0 ? Look.lime : Look.red).fixedSize(horizontal: false, vertical: true) }
            }
        }.padding(.top, 2)
    }
    /// The same on the welcome screen, in one row.
    private var mine: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) { Box(text: $terp.prefs.serverAddress, hint: "http://127.0.0.1:11434/v1").frame(width: 215).accessibilityLabel("Address"); Box(text: $terp.prefs.serverModel, hint: "Name of the model").accessibilityLabel("Model"); find }
            if let result { Text(result.1).font(.system(size: 13)).foregroundStyle(result.0 ? Look.lime : Look.red).fixedSize(horizontal: false, vertical: true) }
        }
    }
    /// Asks the server what it has. One model is filled in, several can be picked from.
    @ViewBuilder private var find: some View {
        if offered.count > 1 {
            Menu("Choose") { ForEach(offered, id: \.self) { n in Button(n) { terp.prefs.serverModel = n } }; Divider(); Button("Look again") { offered = [] } }.menuStyle(.button).buttonStyle(Pill()).fixedSize()
        } else {
            Button(testing ? "Looking" : "Find models") {
                testing = true; result = nil
                let asked = terp.prefs.serverAddress
                Task {
                    defer { testing = false }
                    do {
                        let (at, names) = try await WebBrain.models(address: asked, key: Keychain.get(Keychain.server(asked)))
                        guard terp.prefs.serverAddress == asked else { return }         // another address was entered meanwhile
                        // The same server under its longer name, "name.local", so its key goes along.
                        if at != asked, case let k = Keychain.get(Keychain.server(asked)), !k.isEmpty { _ = Keychain.set(Keychain.server(at), k) }
                        terp.prefs.serverAddress = at; offered = names
                        if let one = names.first, names.count == 1 || !names.contains(terp.prefs.serverModel) { terp.prefs.serverModel = one }
                        result = names.isEmpty ? (false, "The server answers but has no model yet.") : (true, names.count == 1 ? "Found it." : "Found \(names.count) models.")
                    } catch { result = (false, (error as? Down)?.description ?? "That did not work.") }
                }
            }.buttonStyle(Pill()).disabled(testing)
        }
    }
    private func field(_ t: String, _ v: Binding<String>, _ hint: String) -> some View { HStack { Text(t).font(.system(size: 13.5)).foregroundStyle(Look.dim).frame(width: 170, alignment: .leading).accessibilityHidden(true); Box(text: v, hint: hint).accessibilityLabel(t) } }
    private func secret(_ t: String) -> some View {
        HStack {
            Text(t).font(.system(size: 13.5)).foregroundStyle(Look.dim).frame(width: 170, alignment: .leading).accessibilityHidden(true)
            Box(text: $key, hint: saved ? "Saved in your Keychain" : "Paste it here", secret: true).accessibilityLabel(t)
            Button(saved && key.isEmpty ? "Remove" : "Save") {
                let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
                if k.isEmpty && !key.isEmpty { key = ""; return }
                let s = slot            // macOS may ask about the old entry first, and the window goes on meanwhile
                Task {
                    let done = await Task.detached { Keychain.set(s, k) }.value
                    if done { if s == slot { saved = !k.isEmpty; key = "" }; terp.renew() } else { result = (false, "macOS did not let me change the Keychain.") }
                }
            }.buttonStyle(Pill()).disabled(key.isEmpty && !saved)
        }
    }
}

// MARK: the first start

struct Welcome: View {
    @Bindable var terp: Assistant
    @State var step = 0
    var body: some View {
        VStack(spacing: 0) {
            Field(levels: terp.levels, mood: step == 0 || step == 3 ? .on : .off, speaking: step == 0 || step == 3).frame(height: step == 0 ? 270 : step == 3 ? 220 : step == 2 ? (terp.prefs.brain == .server ? 24 : 96) : 130).opacity(step == 2 && terp.prefs.brain == .server ? 0 : 1).padding(.top, step == 0 ? 44 : 30).padding(.horizontal, 60)
            VStack(spacing: 24) {
                switch step {
                case 0: title("Talk to your Mac.\nIt does the rest.", "Terp presses the real buttons in the apps you already have open, in the background, without touching your mouse.")
                case 1: title("Two things to allow", "macOS asks you for each. You can take them back at any time."); Permissions(terp: terp).frame(width: 540)
                case 2: title("Who does the thinking?", "Short commands never need it. For longer ones, choose where the text of your window may go."); BrainPicker(terp: terp, short: true).frame(width: 540)
                default: title("Tap this and talk", "It works in every app. Say “open Calculator”, or “set a timer for ten minutes”. Say “stop” to end anything."); Key(text: terp.shortcut).scaleEffect(1.9).padding(.vertical, 18)
                }
            }.padding(.top, step == 0 ? 20 : 8).id(step).transition(.opacity)
            Spacer(minLength: 16)
            HStack {
                if step > 0 { Button("Back") { withAnimation(Look.ease) { step -= 1 } }.buttonStyle(Pill(tall: 42)) }
                if step > 0 { Spacer() }
                Button(step == 0 ? "Get started" : step == 3 ? "Done" : step == 1 && !terp.permits.enough ? "Skip for now" : "Continue") { if step == 3 { withAnimation(Look.ease) { terp.prefs.ready = true } } else { withAnimation(Look.ease) { step += 1 } } }
                    .buttonStyle(Pill(kind: step == 1 && !terp.permits.enough ? .quiet : .main, tall: 42)).keyboardShortcut(.defaultAction).disabled(step == 2 && terp.prefs.brain.missing != nil)
            }.frame(width: 540).padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    private func title(_ t: String, _ sub: String) -> some View {
        VStack(spacing: 12) {
            Text(t).font(.wide(step == 0 ? 38 : 28)).multilineTextAlignment(.center).lineSpacing(2).accessibilityAddTraits(.isHeader)
            Text(sub).font(.system(size: 16)).foregroundStyle(Look.dim).multilineTextAlignment(.center).lineSpacing(4).frame(maxWidth: 500).fixedSize(horizontal: false, vertical: true)
        }
    }
}
