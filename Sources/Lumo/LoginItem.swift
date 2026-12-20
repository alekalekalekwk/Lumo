import ServiceManagement

/// Buka Lumo otomatis saat login. Statusnya disimpan macOS, jadi ikut berubah
/// kalau diatur dari System Settings > General > Login Items.
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func toggle() {
        let service = SMAppService.mainApp
        do {
            if isEnabled { try service.unregister() } else { try service.register() }
        } catch {
            log.error("Gagal ubah auto-start: \(error.localizedDescription, privacy: .public)")
        }
        // Pernah dimatikan dari System Settings: cuma user yang bisa menyalakannya lagi.
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        logStatus()
    }

    static func logStatus() { log.notice("Auto-start: \(isEnabled), status \(SMAppService.mainApp.status.rawValue)") }
}
