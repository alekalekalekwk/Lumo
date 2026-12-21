import AppKit
import LumoCore
import SwiftUI

final class HUDModel: ObservableObject {
    @Published var side = Side.left
    @Published var value: Float = 0
}

struct HUDView: View {
    @ObservedObject var model: HUDModel

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .frame(height: 18)
            GeometryReader { geometry in
                ZStack(alignment: .bottom) {
                    Capsule().fill(.primary.opacity(0.15))
                    Capsule().fill(.primary)
                        .frame(height: model.value > 0 ? max(geometry.size.height * CGFloat(model.value), 8) : 0)
                }
            }
            .frame(width: 8)
            Text("\(percent)")
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .frame(height: 14)
        }
        .padding(.vertical, 14)
        .frame(width: SlideHUD.size.width, height: SlideHUD.size.height)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel(model.side == .left ? "Volume" : "Brightness")
        .accessibilityValue("\(percent) persen")
    }

    private var percent: Int { Int((model.value * 100).rounded()) }

    private var symbol: String {
        switch model.side {
        case .left:
            switch model.value {
            case 0: "speaker.slash.fill"
            case ..<0.34: "speaker.wave.1.fill"
            case ..<0.67: "speaker.wave.2.fill"
            default: "speaker.wave.3.fill"
            }
        case .right:
            model.value < 0.5 ? "sun.min.fill" : "sun.max.fill"
        }
    }
}

/// Bar kecil di pinggir layar, di sisi yang sama dengan slide. Tidak bisa diklik
/// dan tidak mengambil fokus dari app lain.
final class SlideHUD {
    static let size = CGSize(width: 44, height: 220)
    private static let margin: CGFloat = 16

    private let model = HUDModel()
    private var hideTask: DispatchWorkItem?
    private var isShown = false

    private lazy var panel: NSPanel = {
        let panel = NSPanel(contentRect: CGRect(origin: .zero, size: Self.size),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        let host = NSHostingView(rootView: HUDView(model: model))
        host.frame = CGRect(origin: .zero, size: Self.size)
        panel.contentView = host
        return panel
    }()

    func show(_ side: Side, value: Float) {
        hideTask?.cancel()
        model.value = value
        guard !isShown || model.side != side else { return }
        model.side = side
        isShown = true
        panel.setFrameOrigin(origin(for: side))
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        fade(to: 1, duration: 0.12)
    }

    /// Hilang sebentar setelah jari dilepas, supaya angka terakhir sempat kebaca.
    func hide() {
        hideTask?.cancel()
        let task = DispatchWorkItem { [weak self] in
            guard let self else { return }
            isShown = false
            fade(to: 0, duration: 0.25) { [weak self] in
                guard let self, !isShown else { return }
                panel.orderOut(nil)
            }
        }
        hideTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: task)
    }

    private func fade(to alpha: CGFloat, duration: TimeInterval, completion: (() -> Void)? = nil) {
        let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = animate ? duration : 0
            panel.animator().alphaValue = alpha
        }, completionHandler: completion)
    }

    /// Di layar tempat kursor berada, di tengah tinggi layar.
    private func origin(for side: Side) -> CGPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        let frame = screen?.visibleFrame ?? .zero
        let x = side == .left ? frame.minX + Self.margin : frame.maxX - Self.margin - Self.size.width
        return CGPoint(x: x, y: frame.midY - Self.size.height / 2)
    }
}
