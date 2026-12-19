import SwiftUI

/// A keyboard key. `isDown` pushes it into its socket.
struct KeyCap: View {
    @Environment(\.look) private var look
    var text: String
    var height: CGFloat = 24
    var isDown = false
    var isLit = false

    var body: some View {
        let radius = height * 0.29
        let depth = max(1.5, height * 0.07)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Text(text)
            .font(.system(size: height * 0.5, weight: .medium))
            .foregroundStyle(isLit ? (look.dark ? Color.black.opacity(0.85) : .white) : look.label)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, height * 0.3)
            .frame(minWidth: height * 1.08)
            .frame(height: height)
            .background {
                shape.fill(isLit ? AnyShapeStyle(look.accent) : AnyShapeStyle(face))
                    .overlay {
                        // The dish of the key: lighter at the bottom lip, where the light falls on it.
                        shape.inset(by: height * 0.09).fill(LinearGradient(colors: [.black.opacity(look.dark ? 0.16 : 0.05), .white.opacity(look.dark ? 0.05 : 0.5)], startPoint: .top, endPoint: .bottom))
                            .blur(radius: height * 0.03)
                    }
                    .overlay(shape.strokeBorder(LinearGradient(colors: look.dark ? [.white.opacity(0.5), .white.opacity(0.08)] : [.white, .black.opacity(0.12)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
            }
            .offset(y: isDown ? depth : 0)
            .background {
                // The socket and the side of the key.
                shape.fill(look.dark ? Color.black.opacity(0.55) : .black.opacity(0.24)).offset(y: depth)
            }
    }

    private var face: LinearGradient {
        look.dark
            ? LinearGradient(colors: [.white.opacity(0.24), .white.opacity(0.12)], startPoint: .top, endPoint: .bottom)
            : LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.7)], startPoint: .top, endPoint: .bottom)
    }
}
