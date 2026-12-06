import SwiftUI
import FarwingSessionCore

@MainActor struct QosHudOverlayView: View {
    @ObservedObject var model: SessionViewModel
    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            ForEach(Array(model.network.hudLines().enumerated()), id: \.offset) { _, line in Text(line.text).foregroundColor(SessionStyle.severity(line.severity)) }
        }.font(.system(size: 10, design: .monospaced)).padding(9).background(SessionStyle.hud).cornerRadius(10)
            .padding(.trailing, 10) // The stage already reserves the full docked rail width.
            .padding(.bottom, model.preferences.mode().isPointerMode && model.preferences.mouseButtons ? 76 : 10)
            .allowsHitTesting(false).accessibilityElement(children: .combine)
    }
}
