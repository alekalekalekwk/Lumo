import LumoCore
import SwiftUI
import UniformTypeIdentifiers

final class SettingsModel: ObservableObject {
    @Published var hasPermission = false
    @Published var shortcuts: [String] = []

    func loadShortcuts() {
        DispatchQueue.global().async {
            let process = Process()
            let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = ["list"]
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            guard (try? process.run()) != nil else { return }
            let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            let names = output.split(separator: "\n").map(String.init)
            DispatchQueue.main.async { self.shortcuts = names }
        }
    }
}

struct SettingsView: View {
    @ObservedObject var store: CornerStore
    @ObservedObject var model: SettingsModel
    @ObservedObject var recorder: KeyRecorder
    let openPermission: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pojok touchpad").font(.title2.bold())
                Text("Pencet pojoknya sampai bunyi klik. Tap biasa tidak dihitung.")
                    .foregroundStyle(.secondary)
            }
            if !model.hasPermission {
                HStack {
                    Label("Klik pojok butuh izin Accessibility.", systemImage: "exclamationmark.triangle.fill")
                    Spacer()
                    Button("Buka pengaturan izin", action: openPermission)
                }
                .padding(10)
                .background(.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
            }
            // Susunannya sama dengan posisi pojok di touchpad.
            VStack {
                HStack { editor(.topLeft, "Kiri atas"); Spacer(); editor(.topRight, "Kanan atas") }
                Spacer()
                HStack { editor(.bottomLeft, "Kiri bawah"); Spacer(); editor(.bottomRight, "Kanan bawah") }
            }
            .padding(16)
            .frame(height: 300)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.quaternary))
        }
        .padding(24)
        .frame(width: 600)
    }

    private func editor(_ corner: Corner, _ title: String) -> some View {
        CornerEditor(title: title, corner: corner,
                     action: Binding(get: { store[corner] }, set: { store[corner] = $0 }),
                     model: model, recorder: recorder)
    }
}

private struct CornerEditor: View {
    let title: String
    let corner: Corner
    @Binding var action: CornerAction
    @ObservedObject var model: SettingsModel
    @ObservedObject var recorder: KeyRecorder

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Picker("Aksi \(title)", selection: $action.kind) {
                ForEach(CornerAction.Kind.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .labelsHidden()
            detail.frame(height: 24)
        }
        .frame(width: 220, alignment: .leading)
        .padding(12)
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder private var detail: some View {
        switch action.kind {
        case .none:
            Text("Klik seperti biasa").font(.callout).foregroundStyle(.secondary)
        case .app:
            Button(action.app?.deletingPathExtension().lastPathComponent ?? "Pilih app…", action: chooseApp)
        case .keys:
            if recorder.corner == corner {
                Button("Tekan tombolnya… (Esc batal)") { recorder.cancel() }
            } else {
                Button(action.keys?.label ?? "Rekam kombinasi…") {
                    recorder.start(for: corner) { action.keys = $0 }
                }
                .disabled(!model.hasPermission)
            }
        case .shortcut:
            Picker("Shortcut \(title)", selection: $action.shortcut) {
                Text("Pilih Shortcut…").tag(String?.none)
                ForEach(shortcutNames, id: \.self) { Text($0).tag(Optional($0)) }
            }
            .labelsHidden()
        case .media:
            Picker("Media \(title)", selection: $action.media) {
                ForEach(MediaKey.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .labelsHidden()
        }
    }

    /// Shortcut yang tersimpan tetap muncul walau daftarnya belum kebaca.
    private var shortcutNames: [String] {
        guard let saved = action.shortcut, !model.shortcuts.contains(saved) else { return model.shortcuts }
        return [saved] + model.shortcuts
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.prompt = "Pilih"
        if panel.runModal() == .OK { action.app = panel.url }
    }
}

final class SettingsWindow: NSObject, NSWindowDelegate {
    private let recorder = KeyRecorder()
    private let model: SettingsModel
    private let window: NSWindow

    init(store: CornerStore, model: SettingsModel, openPermission: @escaping () -> Void) {
        self.model = model
        let view = SettingsView(store: store, model: model, recorder: recorder, openPermission: openPermission)
        window = NSWindow(contentViewController: NSHostingController(rootView: view))
        super.init()
        window.title = "Pengaturan Lumo"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
    }

    func show() {
        model.loadShortcuts()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func windowDidResignKey(_ notification: Notification) { recorder.cancel() }
    func windowWillClose(_ notification: Notification) { recorder.cancel() }
}
