import CMultitouch
import Foundation
import LumoCore

// Prototype: cuma membaca dan mencetak posisi jari. Tidak mengubah apa pun di sistem.
// Pakai: swift run LumoProbe [detik]   (tanpa angka = jalan sampai Ctrl+C)

setvbuf(stdout, nil, _IOLBF, 0)

// Hanya disentuh dari thread callback touchpad.
var startZones: [Int32: Zone] = [:]
var lastPrint: [Int32: Double] = [:]

func format(_ value: Float) -> String { String(format: "%.2f", value) }

let onFrame: MTFrameCallback = { _, touches, count, timestamp, _ in
    var active: Set<Int32> = []
    if let touches {
        for touch in UnsafeBufferPointer(start: touches, count: Int(count)) where touch.state == 4 {
            let id = touch.identifier
            let p = touch.normalized.position
            let zone = Zone(x: p.x, y: p.y)
            active.insert(id)

            if startZones[id] == nil {
                startZones[id] = zone
                lastPrint[id] = timestamp
                print("[jari \(id)] MULAI di \(zone.rawValue)  x=\(format(p.x)) y=\(format(p.y))")
            } else if timestamp - (lastPrint[id] ?? 0) > 0.1 {
                lastPrint[id] = timestamp
                print("[jari \(id)]   x=\(format(p.x)) y=\(format(p.y))  \(zone.rawValue)")
            }
        }
    }
    for id in startZones.keys where !active.contains(id) {
        print("[jari \(id)] LEPAS")
        startZones[id] = nil
        lastPrint[id] = nil
    }
}

guard LumoMTLoad() else {
    print("GAGAL: MultitouchSupport tidak bisa dimuat di macOS ini.")
    exit(1)
}
let started = LumoMTStart(onFrame)
guard started > 0 else {
    print("GAGAL: touchpad bawaan tidak ditemukan atau tidak bisa dijalankan.")
    exit(1)
}
print("Siap, \(started) touchpad aktif. Sentuh pinggir dan pojok touchpad. Ctrl+C buat berhenti.")

if CommandLine.arguments.count > 1, let seconds = Double(CommandLine.arguments[1]) {
    RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    LumoMTStop()
    print("Selesai.")
} else {
    RunLoop.main.run()
}
