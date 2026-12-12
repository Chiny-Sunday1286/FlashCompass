//
//  ContentView.swift
//  FlashCompass
//

import SwiftUI

struct ContentView: View {
    @StateObject private var torch = TorchManager()
    @StateObject private var compass = CompassManager()

    var body: some View {
        VStack(spacing: 24) {
            headingReadout
                .frame(height: 90)

            CompassDial(heading: compass.heading ?? 0)
                .frame(maxWidth: 400)
                .aspectRatio(1, contentMode: .fit)
                .padding(.horizontal, 12)

            calibrationHint

            torchControls
                .padding(.top, 4)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
    }

    // MARK: - Heading

    private var headingReadout: some View {
        Group {
            if let raw = compass.heading {
                // heading is wrap-free for smooth dial rotation; normalize for readout
                let h = (raw.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
                VStack(spacing: 4) {
                    Text(String(format: "%03d°", Int(h.rounded()) % 360))
                        .font(.system(size: 56, weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(cardinal(for: h))
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.orange)
                }
            } else {
                VStack(spacing: 6) {
                    Text("Searching…")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    if compass.authorization == .denied || compass.authorization == .restricted {
                        Text("Enable Location in Settings for compass heading")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .multilineTextAlignment(.center)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var calibrationHint: some View {
        if let acc = compass.headingAccuracy, acc < 0 {
            Label("Move in a figure-8 to calibrate", systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(.orange)
        } else {
            Color.clear.frame(height: 18)
        }
    }

    private func cardinal(for heading: Double) -> String {
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let idx = Int(((heading.truncatingRemainder(dividingBy: 360) + 22.5) / 45).rounded()) % 8
        return dirs[idx]
    }

    // MARK: - Torch

    private var torchControls: some View {
        VStack(spacing: 20) {
            Button(action: { torch.toggle() }) {
                Image(systemName: torch.isOn ? "flashlight.on.fill" : "flashlight.off.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(torch.isOn ? .black : .orange)
                    .frame(width: 84, height: 84)
                    .background(
                        Circle().fill(torch.isOn ? AnyShapeStyle(.orange) : AnyShapeStyle(.white.opacity(0.12)))
                    )
                    .overlay(
                        Circle().strokeBorder(.orange.opacity(torch.isOn ? 0 : 0.6), lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!torch.available)
            .accessibilityLabel(torch.isOn ? "Turn flashlight off" : "Turn flashlight on")

            if torch.isOn {
                HStack(spacing: 12) {
                    Image(systemName: "flashlight.off.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Slider(value: $torch.level, in: 0.05...1.0)
                        .tint(.orange)
                    Image(systemName: "flashlight.on.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 24)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: torch.isOn)
    }
}

// MARK: - Compass dial

struct CompassDial: View {
    let heading: Double

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width, geo.size.height)
            ZStack {
                dial
                    .rotationEffect(.degrees(-heading))
                    .animation(.easeOut(duration: 0.2), value: heading)

                // Fixed bezel + north pointer
                Circle()
                    .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                    .frame(width: w, height: w)
                Path { p in
                    p.move(to: CGPoint(x: w / 2, y: 0))
                    p.addLine(to: CGPoint(x: w * 0.44, y: w * 0.09))
                    p.addLine(to: CGPoint(x: w * 0.56, y: w * 0.09))
                    p.closeSubpath()
                }
                .fill(.red)
                .frame(width: w, height: w)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var dial: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(size.width, size.height) / 2 - 4

            ctx.stroke(
                Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                with: .color(.white.opacity(0.35)),
                lineWidth: 1.5
            )

            // Ticks every 5°, majors every 45°
            for deg in stride(from: 0, to: 360, by: 5) {
                let major = deg % 45 == 0
                let len: CGFloat = major ? r * 0.10 : r * 0.045
                let angle = Angle(degrees: Double(deg) - 90)
                let rad = Double(angle.radians)
                let outer = CGPoint(x: c.x + r * CGFloat(cos(rad)),
                                    y: c.y + r * CGFloat(sin(rad)))
                let inner = CGPoint(x: c.x + (r - len) * CGFloat(cos(rad)),
                                    y: c.y + (r - len) * CGFloat(sin(rad)))
                var p = Path()
                p.move(to: outer)
                p.addLine(to: inner)
                ctx.stroke(p,
                           with: .color(deg == 0 ? .red : .white.opacity(major ? 0.9 : 0.4)),
                           lineWidth: major ? 2.5 : 1)
            }

            // Cardinal letters
            let letters: [(String, Int)] = [("N", 0), ("E", 90), ("S", 180), ("W", 270)]
            for (letter, deg) in letters {
                let angle = Angle(degrees: Double(deg) - 90)
                let rad = Double(angle.radians)
                let pos = CGPoint(x: c.x + r * 0.76 * CGFloat(cos(rad)),
                                  y: c.y + r * 0.76 * CGFloat(sin(rad)))
                ctx.draw(
                    Text(letter)
                        .font(.system(size: r * 0.16, weight: letter == "N" ? .bold : .regular, design: .rounded))
                        .foregroundColor(letter == "N" ? .red : .white),
                    at: pos
                )
            }
        }
    }
}

#Preview {
    ContentView()
        .preferredColorScheme(.dark)
}
