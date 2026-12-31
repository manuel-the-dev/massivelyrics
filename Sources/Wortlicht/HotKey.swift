import Carbon.HIToolbox

/// Tasten, die überall gelten, solange die App läuft. Braucht keine Berechtigung.
enum HotKey: UInt32 {
    case front = 1      // ⌃⌥⌘L: Text vor oder hinter die Fenster
    case menu = 2       // ⌘L: Menü auf und zu
    private static let signature: OSType = 0x4D4C5952
    private static var actions: [UInt32: () -> Void] = [:], refs: [UInt32: EventHotKeyRef] = [:], installed = false
    static var active: [UInt32] { refs.keys.sorted() }

    @discardableResult static func register(_ k: HotKey, _ f: @escaping () -> Void) -> Bool {
        remove(k); actions[k.rawValue] = f
        if !installed {
            installed = true
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, e, _ in
                var id = EventHotKeyID()
                GetEventParameter(e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
                HotKey.actions[id.id]?(); return noErr
            }, 1, &spec, nil, nil)
        }
        var ref: EventHotKeyRef?
        let mods = k == .menu ? cmdKey : controlKey | optionKey | cmdKey
        guard RegisterEventHotKey(UInt32(kVK_ANSI_L), UInt32(mods), EventHotKeyID(signature: signature, id: k.rawValue), GetApplicationEventTarget(), 0, &ref) == noErr, let ref else { return false }
        refs[k.rawValue] = ref; return true
    }
    static func remove(_ k: HotKey) { if let r = refs.removeValue(forKey: k.rawValue) { UnregisterEventHotKey(r) }; actions[k.rawValue] = nil }
    /// Nur für den Prüfmodus: dieselbe Meldung, die macOS beim Drücken schickt.
    static func fire(_ k: HotKey) {
        var e: EventRef?, id = EventHotKeyID(signature: signature, id: k.rawValue)
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &e)
        guard let e else { return }
        SetEventParameter(e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &id)
        SendEventToEventTarget(e, GetApplicationEventTarget()); ReleaseEvent(e)
    }
}
