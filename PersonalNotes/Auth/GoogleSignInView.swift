import SwiftUI

struct GoogleSignInView: View {
    @State private var viewModel = AuthViewModel()

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Logo
                VStack(spacing: 20) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(Constants.Colors.accent)
                            .frame(width: 100, height: 100)
                        Text("F")
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .shadow(color: Constants.Colors.accent.opacity(0.4), radius: 20, y: 8)

                    VStack(spacing: 8) {
                        Text(Constants.App.name)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        Text(Constants.App.tagline)
                            .font(.system(size: 17, weight: .regular))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
                Spacer()

                // Sign-in button
                VStack(spacing: 16) {
                    if viewModel.isLoading {
                        ProgressView()
                            .scaleEffect(1.2)
                            .frame(height: 54)
                    } else {
                        GoogleSignInButton {
                            Task { await viewModel.signInWithGoogle() }
                        }
                    }

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 60)
            }
        }
    }
}

// MARK: - Google Sign-In Button
struct GoogleSignInButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                GoogleLogoShape()
                    .frame(width: 22, height: 22)
                Text("Continue with Google")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color(.separator), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Google Logo (colored G)
struct GoogleLogoShape: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let radius = min(size.width, size.height) / 2

            // Draw G letter using arcs — simplified colored logo
            let colors: [(Color, Double, Double)] = [
                (.init(red: 0.26, green: 0.52, blue: 0.96), 270, 360),
                (.init(red: 0.92, green: 0.26, blue: 0.21), 0, 90),
                (.init(red: 0.99, green: 0.73, blue: 0.01), 90, 180),
                (.init(red: 0.20, green: 0.66, blue: 0.33), 180, 270)
            ]

            for (color, startDeg, endDeg) in colors {
                let path = Path { p in
                    p.move(to: center)
                    p.addArc(center: center, radius: radius,
                             startAngle: .degrees(startDeg),
                             endAngle: .degrees(endDeg),
                             clockwise: false)
                    p.closeSubpath()
                }
                context.fill(path, with: .color(color))
            }

            // White center circle
            let innerPath = Path(ellipseIn: CGRect(
                x: center.x - radius * 0.55,
                y: center.y - radius * 0.55,
                width: radius * 1.1,
                height: radius * 1.1
            ))
            context.fill(innerPath, with: .color(.white))

            // G bar
            let barRect = CGRect(
                x: center.x,
                y: center.y - radius * 0.15,
                width: radius * 0.9,
                height: radius * 0.3
            )
            context.fill(Path(barRect), with: .color(.init(red: 0.26, green: 0.52, blue: 0.96)))
        }
    }
}
