import SwiftUI
import FarwingSessionCore

@MainActor struct QosHudOverlayView: View {
    @ObservedObject var model: SessionViewModel
    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            ForEach(Array(model.network.hudLines().enumerated()), id: \.offset) { _, line in Text(line.text).foregroundColor(SessionStyle.severity(line.severity)) }
        }.font(.system(size: 10, design: .monospaced)).padding(9).background(SessionStyle.hud).cornerRadius(10)
            .padding(.trailing, model.preferences.toolbarDockEdge == "RIGHT" && model.toolbar.state == .expanded ? 80 : 10)
            .padding(.bottom, model.preferences.mode().isPointerMode && model.preferences.mouseButtons ? 62 : 10)
            .allowsHitTesting(false).accessibilityElement(children: .combine)
    }
}
