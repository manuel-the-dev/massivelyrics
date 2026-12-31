import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers
import LyricsCore

/// Kleine Vorschaubilder, werden einmal im Hintergrund gezeichnet.
final class Previews: ObservableObject {
    static let shared = Previews()
    @Published var images: [String: NSImage] = [:]
    private var started = false
    func start(_ state: AppState) {
        guard !started, let scenes = state.scenes else { return }
        started = true
        DispatchQueue.global(qos: .utility).async {
            for s in SceneInfo.all { if let i = scenes.still(s, 320, 180) { self.put("s." + s.id, i) } }
            guard let r = Renderer() else { return }
            r.glyphs.setFont("AvenirNext-Heavy")
            let c = LayoutContext(timeline: .demo, palette: .named("Violett"), aspect: 16.0 / 9, size: 1.25, icons: true, measure: r.glyphs.measure)
            for t in Template.allCases { self.put("t." + t.rawValue, Snapshot.image(r, [Layout.sprites(t, at: 7.6, c)], 320, 180)) }
        }
    }
    private func put(_ k: String, _ i: CGImage) { let n = NSImage(cgImage: i, size: NSSize(width: 160, height: 90)); DispatchQueue.main.async { self.images[k] = n } }
}

/// Knopf zum Nachladen des Hörmodells; verschwindet, sobald es da ist
private struct ModelSection: View {
    @ObservedObject var m = ModelLoader.shared
    var body: some View {
        if m.phase != .ready {
            Section("Genaues Timing") {
                switch m.phase {
                case .loading(let f): HStack { ProgressView(value: f); Text("\(Int(f * 100)) %").monospacedDigit(); Button("Abbrechen") { m.cancel() } }
                case .checking: HStack { ProgressView().controlSize(.small); Text("Wird geprüft und eingerichtet") }
                default:
                    Text("Mit dem Hörmodell lernt die App, wann jedes Wort gesungen wird. Ohne Modell gelten die Zeiten aus dem Internet.")
                    if case .failed(let e) = m.phase { Text(e).foregroundStyle(.red) }
                    Button("Hörmodell laden (rund 550 MB)") { m.start() }
                }
            }
        }
    }
}

struct SettingsView: View {
    enum Page: String, CaseIterable, Identifiable { case song = "Läuft gerade", text = "Text", look = "Farben und Leuchten", scenes = "Szenen", combos = "Kombinationen", general = "Allgemein"
        var id: String { rawValue }
        var icon: String { switch self { case .song: "music.note"; case .text: "text.quote"; case .look: "paintpalette"; case .scenes: "sparkles.tv"; case .combos: "square.stack"; case .general: "gearshape" } }
    }
    @ObservedObject var state: AppState
    @ObservedObject private var previews = Previews.shared
    @State var page: Page? = .song
    let record: (Double) -> Void

    var body: some View {
        NavigationSplitView {
            List(Page.allCases, selection: $page) { p in Label(p.rawValue, systemImage: p.icon).tag(p) }.navigationSplitViewColumnWidth(200)
        } detail: {
            Form {
                switch page ?? .song { case .song: song; case .text: text; case .look: look; case .scenes: scenes; case .combos: CombosView(state: state); case .general: general }
            }.formStyle(.grouped).navigationTitle((page ?? .song).rawValue)
        }
        .frame(minWidth: 780, idealWidth: 840, minHeight: 560, idealHeight: 660).onAppear { previews.start(state) }
    }

    @ViewBuilder private var song: some View {
        Section {
            if let t = state.track {
                HStack(spacing: 12) {
                    if let i = state.cover { Image(nsImage: i).resizable().aspectRatio(contentMode: .fill).frame(width: 54, height: 54).clipShape(RoundedRectangle(cornerRadius: 8)) }
                    VStack(alignment: .leading) { Text(t.title).font(.headline); Text(t.artist).foregroundStyle(.secondary) }
                }
                LabeledContent("Songtext") { Text(state.own ? "Eigene Datei" : state.status) }
                LabeledContent("Zeit verschieben") {
                    HStack {
                        Button("Später") { state.shift(-0.1) }
                        Text(String(format: "%+.1f s", state.offset)).monospacedDigit().frame(width: 60)
                        Button("Früher") { state.shift(0.1) }
                        Button("Zurücksetzen") { state.shift(0) }.disabled(state.offset == 0)
                    }
                }
                LabeledContent("Textdatei") {
                    HStack {
                        Button("Eigene Datei laden …") { pick() }
                        if state.own { Button("Eigene entfernen") { state.removeOwnLyrics() } } else { Button("Neu suchen") { state.reload() } }
                    }
                }
            } else { Text(state.status == "Kein Song" ? "Starte einen Song in Spotify oder Apple Music." : state.status) }
            Toggle("Übungstext zeigen", isOn: Binding(get: { state.demo }, set: { if $0 != state.demo { state.toggleDemo() } }))
        } footer: { Text("Eigene Dateien: LRC, YRC, SRT, VTT, TTML und JSON. Sie gelten nur für den laufenden Song.") }
        Section("Ton") {
            LabeledContent("Lautsprecher") { Text("\(state.output.name), \(Int(state.output.delay * 1000)) ms ausgeglichen") }
            Toggle("Beim ersten Hören Wortzeiten lernen", isOn: $state.listen)
            if state.deaf { HStack { Text("Der Mac-Ton kommt nicht an. Bitte erlauben."); Spacer(); Button("Tonaufnahme öffnen") { AppDelegate.openCapture() } } }
            if let app = state.denied { HStack { Text("MassiveLyrics darf \(app) noch nicht lesen."); Spacer(); Button("Automation öffnen") { AppDelegate.openAutomation() } } }
        }
    }
    private func pick() {
        let p = NSOpenPanel(); p.allowedContentTypes = ["lrc", "yrc", "srt", "vtt", "ttml", "json", "txt"].compactMap { UTType(filenameExtension: $0) }
        guard p.runModal() == .OK, let u = p.url else { return }
        if !state.importLyrics(u) { let a = NSAlert(); a.messageText = "Diese Datei konnte nicht gelesen werden."; a.informativeText = "Sie braucht Zeiten pro Zeile oder pro Wort."; a.runModal() }
    }

    @ViewBuilder private var text: some View {
        Section {
            Toggle("Songtext anzeigen", isOn: $state.visible)
            Toggle("Jeder Song bekommt eine andere Vorlage", isOn: $state.shuffle)
            Picker("Schrift", selection: $state.font) { ForEach(AppState.fonts, id: \.1) { Text($0.0).tag($0.1) } }
            LabeledContent("Grösse") { Slider(value: $state.size, in: 0.5...1.6) }
            Toggle("Piktogramme zu passenden Wörtern", isOn: $state.icons)
            Toggle("Farbige Emojis statt Zeichnungen", isOn: $state.emoji).disabled(!state.icons)
        } footer: { if state.shuffle { Text(state.favorites.isEmpty ? "Ausgewählt wird aus allen Vorlagen. Mit dem Stern grenzt du die Auswahl ein." : "Ausgewählt wird aus deinen \(state.favorites.count) Vorlagen mit Stern.") } }
        ForEach(Template.groups, id: \.0) { g in
            Section(g.0) { grid(g.1.map { ($0.rawValue, $0.rawValue, "t.") }, on: { !state.shuffle && state.template.rawValue == $0 }, star: { state.favorites.contains($0) }, pick: { state.shuffle = false; state.template = Template(rawValue: $0) ?? state.template }, mark: { state.favorites.formSymmetricDifference([$0]) }) }
        }
        if NSScreen.screens.count > 1 {
            Section("Pro Bildschirm") { ForEach(NSScreen.screens.map(\.localizedName), id: \.self) { n in
                Picker(n, selection: Binding(get: { state.screenTemplates[n] ?? "" }, set: { state.screenTemplates[n] = $0.isEmpty ? nil : $0 })) { Text("Wie eingestellt").tag(""); Text("Kein Text").tag("-"); ForEach(Template.allCases, id: \.self) { Text($0.rawValue).tag($0.rawValue) } }
            } }
        }
    }
    private func grid(_ items: [(String, String, String)], on: @escaping (String) -> Bool, star: @escaping (String) -> Bool, pick: @escaping (String) -> Void, mark: @escaping (String) -> Void) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 10)], spacing: 12) {
            ForEach(items, id: \.0) { i in
                VStack(spacing: 5) {
                    Button { pick(i.0) } label: {
                        ZStack { Color.black; if let p = previews.images[i.2 + i.0] { Image(nsImage: p).resizable().aspectRatio(contentMode: .fill) } }
                            .aspectRatio(16.0 / 9, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.accentColor, lineWidth: on(i.0) ? 3 : 0))
                    }.buttonStyle(.plain).accessibilityLabel(i.1).accessibilityAddTraits(on(i.0) ? .isSelected : [])
                    HStack(spacing: 4) {
                        Text(i.1).font(.callout).lineLimit(1); Spacer(minLength: 0)
                        Button { mark(i.0) } label: { Image(systemName: star(i.0) ? "star.fill" : "star").foregroundStyle(star(i.0) ? Color.yellow : Color.secondary) }.buttonStyle(.plain).help("Favorit").accessibilityLabel("\(i.1) als Favorit")
                    }
                }
            }
        }.padding(.vertical, 4)
    }

    @ViewBuilder private var look: some View {
        Section("Textfarben") {
            Picker("Farben", selection: $state.colorSource) { ForEach(ColorSource.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
            if state.colorSource == .fixed {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                    ForEach(Palette.all) { p in Button { state.palette = p.name } label: { swatch(p, state.palette == p.name) }.buttonStyle(.plain).help(p.name).accessibilityLabel(p.name) }
                }
                LabeledContent("Eigene Farbe") { Text(state.usesCustom ? state.palette : "Ins Farbfeld klicken oder ziehen").foregroundStyle(.secondary).textSelection(.enabled) }
                Spectrum(state: state, height: 130)
            } else { LabeledContent("Jetzt") { swatch(state.colors, false).frame(width: 110) } }
        }
        Section {
            Picker("Leuchten", selection: $state.glow) { ForEach(GlowMode.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
            Picker("Hintergrund abdunkeln", selection: $state.backdrop) { ForEach(BackdropMode.choices, id: \.self) { Text($0.rawValue).tag($0) } }
            Toggle("Text über allen Fenstern statt dahinter", isOn: $state.above)
        } footer: { Text(state.above ? "Im Vordergrund erscheint nur der Text, ohne Leuchten und Abdunklung. Zurück geht es überall mit ⌃⌥⌘L." : "Leuchten legt die Farben des Covers um den Rand. Aura verformt den Hintergrund rund um den Text. Vordergrund umschalten: ⌃⌥⌘L.") }
    }
    private func swatch(_ p: Palette, _ on: Bool) -> some View {
        HStack(spacing: 0) { Color(p.text); Color(p.highlight); Color(p.secondary) }.frame(height: 26).clipShape(RoundedRectangle(cornerRadius: 6)).overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.primary, lineWidth: on ? 2.5 : 0))
    }

    @ViewBuilder private var scenes: some View {
        Section {
            HStack { Text(state.scene.isEmpty ? "Keine Szene, dein Hintergrundbild bleibt sichtbar" : state.sceneTitle); Spacer(); if state.hasScene { Button("Szene ausschalten") { state.scene = "" } } }
            Toggle("Schwarzer Hintergrund", isOn: $state.isBlack)
            if state.hasScene {
                LabeledContent("Stärke der Reaktion") { Slider(value: $state.ranges.strength, in: 0...1.6) }
                Picker("Folgt stufenlos", selection: band(\.followLow, \.followHigh)) { bands }
                Picker("Schläge kommen von", selection: band(\.hitLow, \.hitHigh)) { bands }
                LabeledContent("In den Textfarben einfärben") { Slider(value: $state.tint, in: 0...1) }
                Button("Klang zurücksetzen") { state.resetRanges() }
            }
            Picker("Szenen abwechseln", selection: $state.rotation) { Text("Nie").tag(0); ForEach([5, 15, 30, 60], id: \.self) { Text("Alle \($0) Minuten").tag($0) } }
        } footer: { if state.rotation > 0 { Text("Gewechselt wird zwischen den Szenen mit Stern, bei weniger als zwei Sternen zwischen allen.") } }
        ForEach(SceneInfo.groups, id: \.self) { g in
            Section(g) { grid(SceneInfo.all.filter { $0.group == g }.map { ($0.id, $0.title, "s.") }, on: { state.scene == $0 }, star: { state.sceneFavorites.contains($0) }, pick: { state.scene = $0 }, mark: { state.sceneFavorites.formSymmetricDifference([$0]) }) }
        }
        Section("Bild") {
            Picker("Bilder pro Sekunde", selection: $state.fps) { Text("30").tag(30); Text("60").tag(60) }
            Picker("Schärfe", selection: $state.quality) { Text("Sparsam").tag(0.35); Text("Normal").tag(0.5); Text("Hoch").tag(0.75); Text("Voll").tag(1.0) }
            Toggle("Im Akkubetrieb sparen", isOn: $state.saver)
            if NSScreen.screens.count > 1 { ForEach(NSScreen.screens.map(\.localizedName), id: \.self) { n in Toggle("Szene auf \(n)", isOn: Binding(get: { !state.sceneOff.contains(n) }, set: { if $0 { state.sceneOff.remove(n) } else { state.sceneOff.insert(n) } })) } }
        }
        Section {
            HStack {
                if let r = state.recording { Text("Aufnahme läuft, noch \(Int(r.rounded(.up))) s"); Spacer(); Button("Beenden") { record(0) } }
                else { Text("Szene und Text als Video sichern, ohne Ton"); Spacer(); Button("15 Sekunden") { record(15) }; Button("60 Sekunden") { record(60) } }
            }
            if let u = state.lastVideo { Button("\(u.lastPathComponent) im Finder zeigen") { NSWorkspace.shared.activateFileViewerSelecting([u]) } }
        }
    }
    private static let ranges: [(String, Double, Double)] = [("Tiefer Bass", 30, 90), ("Bass", 30, 160), ("Stimme", 250, 2200), ("Hohe Töne", 3000, 7900), ("Alles", 30, 7900)]
    @ViewBuilder private var bands: some View { ForEach(Self.ranges.indices, id: \.self) { Text(Self.ranges[$0].0).tag($0) } }
    private func band(_ lo: WritableKeyPath<Ranges, Double>, _ hi: WritableKeyPath<Ranges, Double>) -> Binding<Int> {
        Binding(get: { Self.ranges.firstIndex { $0.1 == state.ranges[keyPath: lo] && $0.2 == state.ranges[keyPath: hi] } ?? 1 }, set: { var r = state.ranges; r[keyPath: lo] = Self.ranges[$0].1; r[keyPath: hi] = Self.ranges[$0].2; state.ranges = r })
    }

    @ViewBuilder private var general: some View {
        ModelSection()
        Section {
            Picker("Glas im Menü", selection: $state.glass) { ForEach(GlassStyle.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
            Toggle("Menü überall mit ⌘L öffnen", isOn: $state.menuKey)
            Toggle("Beim Anmelden starten", isOn: Binding(get: { SMAppService.mainApp.status == .enabled }, set: { if $0 { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }; state.objectWillChange.send() }))
        } footer: { Text("Das Menü öffnet sich mit einem Klick auf das Symbol in der Menüleiste oder mit ⌘L. Solange ⌘L eingeschaltet ist, reagieren andere Apps nicht darauf, zum Beispiel die Adresszeile im Browser. Rechtsklick zeigt eine einfache Liste. Schneller Wechsel zwischen Vordergrund und Hintergrund: ⌃⌥⌘L") }
        Section("Quellen") {
            Text("Songtexte: LRCLIB und NetEase. Dafür werden Titel und Künstler des laufenden Songs dorthin geschickt. Der Ton bleibt auf dem Mac und wird nicht gespeichert.").foregroundStyle(.secondary)
            Text("Automodell in den Szenen: «Porsche 911 (930) Turbo 1975» von Lexyc16, Sketchfab, CC BY 4.0. Modell zum Lernen der Wortzeiten: MMS_FA, CC BY-NC 4.0 (Meta), für Core ML umgewandelt, nicht für kommerzielle Zwecke.").foregroundStyle(.secondary)
        }
    }
}

private struct CombosView: View {
    @ObservedObject var state: AppState
    @State private var name = ""
    var body: some View {
        Section {
            HStack { TextField("Name", text: $name, prompt: Text("z. B. Abend")); Button("Jetziges Aussehen speichern") { state.combos.append(Combo(name: name.trimmingCharacters(in: .whitespaces), look: state.look)); name = "" }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty) }
        } footer: { Text("Eine Kombination merkt sich Vorlage, Farben, Schrift, Leuchten und Szene. Sie kann bei einem Song, einem Künstler oder zu einer Tageszeit von selbst starten. Danach kommt dein altes Aussehen zurück.") }
        ForEach($state.combos) { $c in
            Section {
                HStack { TextField("Name", text: $c.name).labelsHidden(); Button("Einschalten") { state.use(c) }; Button("Überschreiben") { c.look = state.look }; Button(role: .destructive) { state.combos.removeAll { $0.id == c.id } } label: { Image(systemName: "trash") }.accessibilityLabel("Löschen") }
                HStack {
                    Text("Startet \(c.text)"); Spacer()
                    Menu("Ändern") {
                        Button("Nur von Hand") { c.rule = .none }
                        if let t = state.track { Button("Bei diesem Song: \(t.title)") { c.rule = .song(t.key, t.title) }; Button("Bei \(t.artist)") { c.rule = .artist(t.artist) } }
                        Button("Morgens, 6 bis 11 Uhr") { c.rule = .hours(6, 11) }; Button("Tagsüber, 11 bis 18 Uhr") { c.rule = .hours(11, 18) }
                        Button("Abends, 18 bis 23 Uhr") { c.rule = .hours(18, 23) }; Button("Nachts, 23 bis 6 Uhr") { c.rule = .hours(23, 6) }
                    }.fixedSize()
                }
            }
        }
    }
}
extension Color { init(_ c: RGB) { self.init(.sRGB, red: c.r, green: c.g, blue: c.b) } }
