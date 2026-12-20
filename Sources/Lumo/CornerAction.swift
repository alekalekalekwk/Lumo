import AppKit
import LumoCore
import os

let log = Logger(subsystem: "io.github.alekalekalekwk.Lumo", category: "app")

struct KeyCombo: Codable, Equatable {
    var keyCode: UInt16
    var flags: UInt64
    var label: String
}

enum MediaKey: Int32, Codable, CaseIterable {
    // Nilai NX_KEYTYPE_* dari IOKit/hidsystem/ev_keymap.h
    case playPause = 16, next = 17, previous = 18, mute = 7

    var title: String {
        switch self {
        case .playPause: "Play / Pause"
        case .next: "Lagu berikutnya"
        case .previous: "Lagu sebelumnya"
        case .mute: "Mute"
        }
    }
}

/// Isi semua jenis aksi disimpan bareng, jadi gonta-ganti jenis tidak menghapus pilihan lama.
struct CornerAction: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        case none, app, keys, shortcut, media

        var title: String {
            switch self {
            case .none: "Tidak ada"
            case .app: "Buka app"
            case .keys: "Kombinasi keyboard"
            case .shortcut: "Jalankan Shortcut"
            case .media: "Kontrol media"
            }
        }
    }

    var kind = Kind.none
    var app: URL?
    var keys: KeyCombo?
    var shortcut: String?
    var media = MediaKey.playPause

    /// False = klik di pojok ini diteruskan seperti klik biasa.
    var isReady: Bool {
        switch kind {
        case .none: false
        case .app: app != nil
        case .keys: keys != nil
        case .shortcut: shortcut != nil
        case .media: true
        }
    }

    func run() {
        switch kind {
        case .none:
            break
        case .app:
            guard let app else { return }
            NSWorkspace.shared.openApplication(at: app, configuration: .init()) { _, error in
                if let error { log.error("Gagal buka app: \(error.localizedDescription, privacy: .public)") }
            }
        case .keys:
            guard let keys else { return }
            for down in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: keys.keyCode, keyDown: down)
                event?.flags = CGEventFlags(rawValue: keys.flags)
                event?.post(tap: .cghidEventTap)
            }
        case .shortcut:
            guard let shortcut else { return }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = ["run", shortcut]
            process.terminationHandler = {
                if $0.terminationStatus != 0 { log.error("Shortcut gagal, status \($0.terminationStatus)") }
            }
            do { try process.run() } catch { log.error("Shortcut tidak bisa dijalankan") }
        case .media:
            for down in [true, false] {
                let state = down ? 0xA : 0xB
                NSEvent.otherEvent(with: .systemDefined, location: .zero,
                                   modifierFlags: .init(rawValue: UInt(state << 8)), timestamp: 0,
                                   windowNumber: 0, context: nil, subtype: 8,
                                   data1: Int(media.rawValue) << 16 | state << 8, data2: -1)?
                    .cgEvent?.post(tap: .cghidEventTap)
            }
        }
    }
}

/// Aksi tiap pojok, disimpan di UserDefaults.
final class CornerStore: ObservableObject {
    private static let key = "cornerActions"

    @Published private(set) var actions: [String: CornerAction]

    init() {
        let data = UserDefaults.standard.data(forKey: Self.key)
        actions = data.flatMap { try? JSONDecoder().decode([String: CornerAction].self, from: $0) } ?? [:]
    }

    var isEmpty: Bool { !actions.values.contains(where: \.isReady) }

    subscript(corner: Corner) -> CornerAction {
        get { actions[corner.rawValue] ?? CornerAction() }
        set {
            actions[corner.rawValue] = newValue
            UserDefaults.standard.set(try? JSONEncoder().encode(actions), forKey: Self.key)
        }
    }
}
