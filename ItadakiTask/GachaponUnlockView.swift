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

    /// Set when it opens, so the scene never changes partway through.
    @State private var scene = GachaponScene(date: .now)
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
            machine(size: size)
            rewardFade
            rewardText(width: size.width)
                .padding(.bottom, max(24, size.height * 0.045))
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }

    /// iPhone Duo has its own art: portrait when closed, and when open a landscape with the
    /// machine left of the fold and calm water on the right for the reward.
    private func wideStage(size: CGSize) -> some View {
        let isOpen = size.width > size.height

        return ZStack(alignment: isOpen ? .trailing : .bottom) {
            croppedMachine(.art(for: scene, isOpen: isOpen), pane: size)
            if !isOpen { rewardFade }
            rewardText(width: isOpen ? size.width / 2 : size.width)
                .frame(width: isOpen ? size.width / 2 : size.width)
                .padding(.bottom, isOpen ? 0 : 30)
                // Open, the title clears the far shore and sits on the water.
                .offset(y: isOpen ? size.height * 0.09 : 0)
        }
    }

    private func croppedMachine(_ art: DuoGachaponArt, pane: CGSize) -> some View {
        let scale = max(pane.width / art.size.width, pane.height / art.size.height)
        let size = CGSize(width: art.size.width * scale, height: art.size.height * scale)
        // Most of any vertical cropping comes off the empty floor, not the sky above the machine.
        let y = (pane.height - size.height) * 0.3

        return wideMachine(art, scale: scale)
            .frame(width: size.width, height: size.height)
            .modifier(MachineShake(progress: shakeProgress))
            .offset(x: (pane.width - size.width) / 2, y: y)
            .frame(width: pane.width, height: pane.height, alignment: .topLeading)
            .clipped()
    }

    private func wideMachine(_ art: DuoGachaponArt, scale: CGFloat) -> some View {
        let knobSize = art.knobRadius * 2 * scale
        let badgeSize = art.badgeSize * scale
        let badge = badgeAppears ? art.badgeCenter : capsuleDrops ? art.chuteFloor : art.chuteTop

        return ZStack(alignment: .topLeading) {
            Image(art.asset)
                .resizable()
                .frame(width: art.size.width * scale, height: art.size.height * scale)

            // The painted knob itself, turned once.
            Image(art.asset)
                .resizable()
                .frame(width: art.size.width * scale, height: art.size.height * scale)
                .offset(x: -(art.knobCenter.x - art.knobRadius) * scale, y: -(art.knobCenter.y - art.knobRadius) * scale)
                .frame(width: knobSize, height: knobSize, alignment: .topLeading)
                .clipShape(Circle())
                .rotationEffect(.degrees(knobTurns ? 360 : 0))
                .animation(.easeInOut(duration: 0.75), value: knobTurns)
                .position(x: art.knobCenter.x * scale, y: art.knobCenter.y * scale)

            // The prize drops into the chute, then pops out.
            BadgeArtwork(achievement: achievement)
                .frame(width: badgeSize, height: badgeSize)
                .clipShape(Circle())
                .shadow(color: Color(red: 1.0, green: 0.72, blue: 0.18).opacity(0.72), radius: badgeAppears ? 22 : 0)
                .scaleEffect(badgeAppears ? 1 : 0.36)
                .opacity(capsuleDrops ? 1 : 0)
                .position(x: badge.x * scale, y: badge.y * scale)
                .animation(.spring(response: 0.5, dampingFraction: 0.5), value: capsuleDrops)
                .animation(.spring(response: 0.8, dampingFraction: 0.66), value: badgeAppears)

            sparkles(width: art.badgeSize * 3.4 * scale)
                .position(x: art.badgeCenter.x * scale, y: art.badgeCenter.y * scale)
        }
        .accessibilityHidden(true)
    }

    private func machine(size: CGSize) -> some View {
        ZStack {
            Image("achievement_gachapon")
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()

            Color.black.opacity(0.10)

            if let header {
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

            sparkles(width: size.width)
                .position(x: size.width * 0.5, y: size.height * 0.57)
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

    private func sparkles(width: CGFloat) -> some View {
        ZStack {
            ForEach(0..<14) { index in
                Image(systemName: index.isMultiple(of: 3) ? "sparkle" : "star.fill")
                    .font(.system(size: index.isMultiple(of: 2) ? 16 : 11, weight: .black))
                    .foregroundStyle(index.isMultiple(of: 2) ? Color.white : Color(red: 1.0, green: 0.77, blue: 0.25))
                    .scaleEffect(badgeAppears ? 1 : 0.2)
                    .opacity(badgeAppears ? 1 : 0)
                    .offset(
                        x: CGFloat(cos(Double(index) * .pi / 7.0) * Double(width * 0.23)),
                        y: CGFloat(sin(Double(index) * .pi / 7.0) * Double(width * 0.16))
                    )
                    .animation(
                        .spring(response: 0.82, dampingFraction: 0.58)
                            .delay(Double(index) * 0.018),
                        value: badgeAppears
                    )
            }
        }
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

/// The calendar picks the season, and the clock picks morning or evening.
private enum GachaponScene: String {
    case springMorning = "SpringMorning"
    case springEvening = "SpringEvening"
    case summerMorning = "SummerMorning"
    case summerEvening = "SummerEvening"
    case autumnMorning = "AutumnMorning"
    case autumnEvening = "AutumnEvening"
    case winterMorning = "WinterMorning"
    case winterEvening = "WinterEvening"

    init(date: Date) {
        let isMorning = Daypart(date: date) == .morning
        switch Calendar(identifier: .gregorian).component(.month, from: date) {
        case 3...5: self = isMorning ? .springMorning : .springEvening
        case 6...8: self = isMorning ? .summerMorning : .summerEvening
        case 9...11: self = isMorning ? .autumnMorning : .autumnEvening
        default: self = isMorning ? .winterMorning : .winterEvening
        }
    }
}

/// The gachapon art made for iPhone Duo, and where things sit in it, in its own pixels.
private struct DuoGachaponArt {
    var asset: String
    var size: CGSize
    var knobCenter: CGPoint
    var knobRadius: CGFloat
    var chuteTop: CGPoint
    var chuteFloor: CGPoint
    var badgeCenter: CGPoint
    var badgeSize: CGFloat

    static func art(for scene: GachaponScene, isOpen: Bool) -> DuoGachaponArt {
        if isOpen {
            return DuoGachaponArt(
                asset: "GachaponDuoOpen" + scene.rawValue,
                size: CGSize(width: 1536, height: 1024),
                knobCenter: CGPoint(x: 413, y: 626), knobRadius: 59,
                chuteTop: CGPoint(x: 413, y: 743), chuteFloor: CGPoint(x: 413, y: 780),
                badgeCenter: CGPoint(x: 413, y: 745), badgeSize: 220
            )
        }
        var art = DuoGachaponArt(
            asset: "GachaponDuoClosed" + scene.rawValue,
            size: CGSize(width: 1024, height: 1536),
            knobCenter: CGPoint(x: 516, y: 811.5), knobRadius: 78,
            chuteTop: CGPoint(x: 515, y: 965), chuteFloor: CGPoint(x: 515, y: 1018),
            badgeCenter: CGPoint(x: 515, y: 962), badgeSize: 270
        )
        if scene == .autumnEvening {
            // Drawn first, with a slightly larger machine set lower down.
            art.knobCenter = CGPoint(x: 511.5, y: 876)
            art.knobRadius = 83
            art.chuteTop = CGPoint(x: 512, y: 1040)
            art.chuteFloor = CGPoint(x: 512, y: 1092)
            art.badgeCenter = CGPoint(x: 512, y: 1030)
            art.badgeSize = 280
        }
        return art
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
