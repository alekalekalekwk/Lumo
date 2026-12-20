import Foundation
import LumoCore

// swift run LumoChecks              -> cek logika slide
// swift run LumoChecks --hardware   -> plus geser volume dan brightness sedikit, lalu balikin

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "OK    \(name)" : "GAGAL \(name)")
    if !ok { failures += 1 }
}

func run(_ frames: [[Touch]], canBegin: Bool = true) -> [SlideEvent] {
    var recognizer = SlideRecognizer()
    return frames.compactMap { recognizer.update($0, canBegin: canBegin) }
}
func path(_ points: [(Float, Float)], id: Int32 = 1) -> [[Touch]] {
    points.map { [Touch(id: id, x: $0.0, y: $0.1)] } + [[]]
}

check("naik di kiri = slide kiri",
      run(path([(0.02, 0.25), (0.02, 0.5), (0.02, 0.75)])) == [.armed, .began(.left), .moved(.left, delta: 0.25), .ended(.left)])
check("turun di kanan = slide kanan",
      run(path([(0.98, 0.75), (0.98, 0.5), (0.98, 0.25)])) == [.armed, .began(.right), .moved(.right, delta: -0.25), .ended(.right)])
check("slide tetap jalan walau jari melenceng ke tengah",
      run(path([(0.02, 0.25), (0.02, 0.5), (0.3, 0.75)])).contains(.moved(.left, delta: 0.25)))
check("mulai dari tengah diabaikan", run(path([(0.5, 0.2), (0.02, 0.5), (0.02, 0.9)])).isEmpty)
check("gerak horizontal dari strip diabaikan", run(path([(0.99, 0.5), (0.8, 0.5), (0.8, 0.9)])) == [.armed])
check("tap tanpa gerak bukan slide", run(path([(0.02, 0.5), (0.021, 0.505)])) == [.armed])
check("dua jari dari pinggir kanan (Notification Center) diabaikan",
      run([[Touch(id: 1, x: 1, y: 0.65)],
           [Touch(id: 1, x: 0.99, y: 0.65), Touch(id: 2, x: 0.99, y: 0.75)],
           [Touch(id: 1, x: 0.5, y: 0.3), Touch(id: 2, x: 0.5, y: 0.4)],
           [Touch(id: 1, x: 0.98, y: 0.9)], []]) == [.armed])
check("jari kedua menghentikan slide",
      run([[Touch(id: 1, x: 0.02, y: 0.2)], [Touch(id: 1, x: 0.02, y: 0.4)],
           [Touch(id: 1, x: 0.02, y: 0.5), Touch(id: 2, x: 0.5, y: 0.5)],
           [Touch(id: 1, x: 0.02, y: 0.8)], []]) == [.armed, .began(.left), .ended(.left)])
check("canBegin false diabaikan", run(path([(0.02, 0.2), (0.02, 0.6)]), canBegin: false).isEmpty)

func pressed(_ frames: [[Touch]]) -> Corner? {
    var tracker = CornerTracker()
    frames.forEach { tracker.update($0) }
    return tracker.pressed
}
func one(_ x: Float, _ y: Float, id: Int32 = 1) -> [Touch] { [Touch(id: id, x: x, y: y)] }

check("klik di keempat pojok kedeteksi",
      pressed([one(0.05, 0.95)]) == .topLeft && pressed([one(0.95, 0.95)]) == .topRight
      && pressed([one(0.05, 0.05)]) == .bottomLeft && pressed([one(0.95, 0.05)]) == .bottomRight)
check("klik di tengah bukan pojok", pressed([one(0.5, 0.5)]) == nil)
check("tap (jari sudah lepas) bukan klik pojok", pressed([one(0.05, 0.95), []]) == nil)
check("jari yang nyasar dari tengah ke pojok diabaikan", pressed([one(0.5, 0.5), one(0.05, 0.95)]) == nil)
check("klik dua jari di pojok diabaikan",
      pressed([one(0.95, 0.05) + one(0.9, 0.1, id: 2)]) == nil)
check("pojok kebaca lagi setelah jari dilepas",
      pressed([one(0.5, 0.5), [], one(0.05, 0.95)]) == .topLeft)

if CommandLine.arguments.contains("--hardware") {
    func roundTrip(_ name: String, get: () -> Float?, set: (Float) -> Bool) {
        guard let original = get() else { return check("\(name) bisa dibaca", false) }
        let target = original > 0.5 ? original - 0.1 : original + 0.1
        let accepted = set(target)
        usleep(300_000)
        let changed = get() ?? -1
        _ = set(original)
        usleep(300_000)
        let restored = get() ?? -1
        print("      \(name): \(original) -> \(changed) -> \(restored)")
        check("\(name) berubah", accepted && abs(changed - target) < 0.04)
        check("\(name) balik ke semula", abs(restored - original) < 0.04)
    }
    roundTrip("volume", get: Volume.get, set: { Volume.set($0) })
    roundTrip("brightness", get: Brightness.get, set: { Brightness.set($0) })
}

print(failures == 0 ? "Semua lolos." : "\(failures) gagal.")
exit(failures == 0 ? 0 : 1)
