import SwiftUI

/// On-screen joystick: drag from the centre. Direction sets the bearing
/// (up = north), distance from the centre sets the speed (0...1).
struct JoystickView: View {
    /// Bearing in degrees (0 = north, clockwise) and magnitude 0...1.
    var onMove: (Double, Double) -> Void
    var onEnd: () -> Void

    @State private var knob = CGSize.zero
    private let radius: CGFloat = 48

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.secondary.opacity(0.2))
                .frame(width: radius * 2 + 40, height: radius * 2 + 40)
            Circle()
                .fill(Color.accentColor)
                .frame(width: 56, height: 56)
                .offset(knob)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            var offset = value.translation
                            let length = sqrt(offset.width * offset.width + offset.height * offset.height)
                            if length > radius {
                                offset.width *= radius / length
                                offset.height *= radius / length
                            }
                            knob = offset
                            let magnitude = min(1, length / radius)
                            // 0 degrees = north; clockwise.
                            let bearing = (atan2(offset.width, -offset.height) * 180 / .pi + 360)
                                .truncatingRemainder(dividingBy: 360)
                            onMove(bearing, magnitude)
                        }
                        .onEnded { _ in
                            knob = .zero
                            onEnd()
                        }
                )
        }
        .frame(width: radius * 2 + 40, height: radius * 2 + 40)
    }
}
