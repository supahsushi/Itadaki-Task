import SwiftUI

/// Live values for the name and sushi-count panels painted empty in the gachapon art.
struct GachaponHeader {
    var name: String
    var levelInfo: LevelInfo
    var eatenCount: Int
}

struct GachaponUnlockView: View {
    var achievement: Achievement
    var header: GachaponHeader? = nil
    var collect: () -> Void

    /// Runs from 0 to 1 while the machine shakes; it stands straight at both ends.
    @State private var shakeProgress: CGFloat = 0
    @State private var knobTurns = false
    @State private var capsuleDrops = false
    @State private var badgeAppears = false
    @State private var textAppears = false
    @State private var canCollect = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            Group {
                if size.height > 0, size.width / size.height > 0.54 {
                    wideStage(size: size)
                } else {
                    phoneStage(size: size)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        // Out here so folding or unfolding iPhone Duo midway doesn't restart it.
        .onAppear(perform: runSequence)
    }

    private func phoneStage(size: CGSize) -> some View {
        ZStack {
            machine(size: size, showsHeader: true)
            rewardFade
            rewardText(width: size.width)
                .padding(.bottom, max(24, size.height * 0.045))
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }

    /// iPhone Duo: the machine fills the closed screen, or the left half when open with the
    /// reward on the right. The painted header and menu fall outside the crop.
    private func wideStage(size: CGSize) -> some View {
        let isSideBySide = size.width > size.height
        let pane = CGSize(width: isSideBySide ? size.width / 2 : size.width, height: size.height)
        let layout = isSideBySide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(ZStackLayout(alignment: .bottom))

        return layout {
            croppedMachine(pane: pane)
                .overlay {
                    if !isSideBySide { rewardFade }
                }
            rewardText(width: pane.width)
                .padding(.bottom, isSideBySide ? 0 : 30)
                .frame(width: pane.width)
                .frame(maxHeight: isSideBySide ? .infinity : nil)
                .background {
                    if isSideBySide {
                        LinearGradient(colors: [WidePalette.wood, WidePalette.darkWood], startPoint: .top, endPoint: .bottom)
                    }
                }
        }
    }

    private func croppedMachine(pane: CGSize) -> some View {
        let art = HomeArtworkLayout.gachapon.artworkSize
        // From the painted Achievements sign down to above the painted menu.
        let top: CGFloat = 0.160
        let bottom: CGFloat = 0.872
        let aspect = art.height / art.width
        let width = max(pane.width, pane.height / (aspect * (bottom - top)))
        let height = width * aspect

        return machine(size: CGSize(width: width, height: height), showsHeader: false)
            .offset(y: -top * height)
            .frame(width: pane.width, height: pane.height, alignment: .top)
            .clipped()
    }

    private func machine(size: CGSize, showsHeader: Bool) -> some View {
        ZStack {
            Image("achievement_gachapon")
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()

            Color.black.opacity(0.10)

            if showsHeader, let header {
                let layout = HomeArtworkLayout.gachapon
                let mapper = ArtworkMapper(
                    frame: filledArtworkFrame(container: size, artwork: layout.artworkSize),
                    artworkSize: layout.artworkSize
                )
                ProfileLevelOverlay(name: header.name, levelInfo: header.levelInfo, layout: layout, mapper: mapper)
                MealCountOverlay(eatenCount: header.eatenCount, layout: layout, mapper: mapper)
            }

            KnobTurnOverlay(isTurning: knobTurns, size: size)

            capsuleLayer(size: size)

            sparkleLayer(size: size)
        }
        .frame(width: size.width, height: size.height)
        // Everything drawn on the art shakes with it, so it stays lined up.
        .modifier(MachineShake(progress: shakeProgress))
    }

    /// Where the aspect-filled background art lands on screen.
    private func filledArtworkFrame(container: CGSize, artwork: CGSize) -> CGRect {
        let scale = max(container.width / artwork.width, container.height / artwork.height)
        let size = CGSize(width: artwork.width * scale, height: artwork.height * scale)
        return CGRect(
            x: (container.width - size.width) / 2,
            y: (container.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
    }

    private func capsuleLayer(size: CGSize) -> some View {
        let capsuleSize = min(size.width * 0.27, 132)
        let startY = size.height * 0.49
        let landedY = size.height * 0.69

        return ZStack {
            BadgeArtwork(achievement: achievement)
                .frame(width: capsuleSize * 0.96, height: capsuleSize * 0.96)
                .clipShape(Circle())
                .shadow(color: Color(red: 1.0, green: 0.72, blue: 0.18).opacity(0.72), radius: badgeAppears ? 22 : 0)
                .scaleEffect(badgeAppears ? 1 : 0.18)
                .opacity(badgeAppears ? 1 : 0)
                .offset(y: capsuleDrops ? landedY - startY - capsuleSize * 0.88 : -capsuleSize * 0.88)
                .animation(.spring(response: 1.0, dampingFraction: 0.66), value: badgeAppears)
        }
        .position(x: size.width * 0.5, y: startY)
    }

    private func sparkleLayer(size: CGSize) -> some View {
        ZStack {
            ForEach(0..<14) { index in
                Image(systemName: index.isMultiple(of: 3) ? "sparkle" : "star.fill")
                    .font(.system(size: index.isMultiple(of: 2) ? 16 : 11, weight: .black))
                    .foregroundStyle(index.isMultiple(of: 2) ? Color.white : Color(red: 1.0, green: 0.77, blue: 0.25))
                    .scaleEffect(badgeAppears ? 1 : 0.2)
                    .opacity(badgeAppears ? 1 : 0)
                    .offset(
                        x: CGFloat(cos(Double(index) * .pi / 7.0) * Double(size.width * 0.23)),
                        y: CGFloat(sin(Double(index) * .pi / 7.0) * Double(size.width * 0.16))
                    )
                    .animation(
                        .spring(response: 0.82, dampingFraction: 0.58)
                            .delay(Double(index) * 0.018),
                        value: badgeAppears
                    )
            }
        }
        .position(x: size.width * 0.5, y: size.height * 0.57)
    }

    private var rewardFade: some View {
        LinearGradient(
            colors: [.clear, .clear, Color.black.opacity(0.48)],
            startPoint: .top,
            endPoint: .bottom
        )
        .allowsHitTesting(false)
    }

    private func rewardText(width: CGFloat) -> some View {
        VStack(spacing: 10) {
            VStack(spacing: 5) {
                Text("Achievement Unlocked!")
                    .font(.system(size: min(30, width * 0.075), weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 2)

                Text(achievement.title)
                    .font(.system(size: min(22, width * 0.056), weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.34))
                    .shadow(color: .black.opacity(0.55), radius: 3, y: 2)
            }
            .multilineTextAlignment(.center)
            .opacity(textAppears ? 1 : 0)
            .offset(y: textAppears ? 0 : 16)
            .animation(.spring(response: 0.72, dampingFraction: 0.80), value: textAppears)

            Button(action: collect) {
                Text("Collect")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: min(width * 0.58, 260), height: 52)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.24, blue: 0.52),
                                        Color(red: 1.0, green: 0.45, blue: 0.67)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.45), lineWidth: 1)
                    )
                    .shadow(color: Color(red: 1.0, green: 0.19, blue: 0.46).opacity(0.42), radius: 12, y: 6)
            }
            .buttonStyle(.plain)
            .disabled(!canCollect)
            .opacity(canCollect ? 1 : 0)
            .scaleEffect(canCollect ? 1 : 0.86)
            .animation(.spring(response: 0.42, dampingFraction: 0.68), value: canCollect)
        }
        .padding(.horizontal, 22)
    }

    private func runSequence() {
        shakeProgress = 0
        knobTurns = false
        capsuleDrops = false
        badgeAppears = false
        textAppears = false
        canCollect = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.linear(duration: 1.5)) { shakeProgress = 1 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.55) {
            knobTurns = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            capsuleDrops = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            badgeAppears = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.35) {
            textAppears = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.1) {
            canCollect = true
        }
    }
}

private struct MachineShake: ViewModifier, Animatable {
    var progress: CGFloat

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        // Eases in and out, and zooms in slightly so tilting never shows the art's edges.
        let strength = min(1, progress * 6, (1 - progress) * 6)
        let swing = sin(progress * .pi * 10) * strength
        content
            .scaleEffect(1 + 0.07 * strength)
            .rotationEffect(.degrees(1.3 * swing))
            .offset(x: -4 * swing)
    }
}

private struct KnobTurnOverlay: View {
    var isTurning: Bool
    var size: CGSize

    var body: some View {
        ZStack {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.98, green: 0.73, blue: 0.34).opacity(0.38),
                            Color(red: 0.45, green: 0.20, blue: 0.06).opacity(0.28)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size.width * 0.135, height: size.width * 0.035)
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.44), lineWidth: 1)
                )
                .rotationEffect(.degrees(isTurning ? 360 : 0))
                .animation(.easeInOut(duration: 0.75), value: isTurning)
        }
        .position(x: size.width * 0.5, y: size.height * 0.615)
        .allowsHitTesting(false)
    }
}
