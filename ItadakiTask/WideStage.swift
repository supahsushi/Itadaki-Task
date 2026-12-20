import SwiftUI

/// Layout for iPhone Duo, closed or open, and any other screen too short for the tall painted art.
/// The scenes are cropped out of the same artwork; the board, header, and menu are drawn live.
enum WideStageMetrics {
    /// The art is about 0.46 wide for each unit of height. Past this ratio, filling the screen
    /// with it would crop away the painted header and bottom menu.
    static func isWide(_ proxy: GeometryProxy) -> Bool {
        let size = fullSize(proxy)
        return size.height > 0 && size.width / size.height > 0.54
    }

    /// The size including the safe areas around the proxy's view.
    static func fullSize(_ proxy: GeometryProxy) -> CGSize {
        let insets = proxy.safeAreaInsets
        return CGSize(
            width: proxy.size.width + insets.leading + insets.trailing,
            height: proxy.size.height + insets.top + insets.bottom
        )
    }
}

/// Which parts of a portrait artwork hold its two scenes, as fractions of the artwork.
struct WideScene {
    var asset: String
    /// Chef at the counter: below the painted header, above the painted board.
    var counter: CGRect
    /// The picture between the painted board and the painted menu.
    var lower: CGRect

    private init(_ asset: String, counter: ClosedRange<CGFloat>, lower: ClosedRange<CGFloat>) {
        self.asset = asset
        self.counter = CGRect(x: 0, y: counter.lowerBound, width: 1, height: counter.upperBound - counter.lowerBound)
        self.lower = CGRect(x: 0, y: lower.lowerBound, width: 1, height: lower.upperBound - lower.lowerBound)
    }

    static func chef(_ daypart: Daypart) -> WideScene {
        switch daypart {
        case .morning: WideScene(daypart.chefAsset, counter: 0.112...0.436, lower: 0.728...0.886)
        case .noon: WideScene(daypart.chefAsset, counter: 0.114...0.438, lower: 0.692...0.896)
        case .night: WideScene(daypart.chefAsset, counter: 0.116...0.412, lower: 0.682...0.894)
        }
    }

    static func order(_ daypart: Daypart) -> WideScene {
        switch daypart {
        case .morning: WideScene(daypart.orderAsset, counter: 0.116...0.434, lower: 0.736...0.886)
        case .noon: WideScene(daypart.orderAsset, counter: 0.116...0.434, lower: 0.734...0.900)
        case .night: WideScene(daypart.orderAsset, counter: 0.116...0.434, lower: 0.736...0.905)
        }
    }

    /// The "customer is full" art, shown once the daily limit is reached.
    static func full(_ daypart: Daypart) -> WideScene {
        WideScene(daypart.thankAsset, counter: 0.116...0.442, lower: 0.672...0.890)
    }

    static let profile = WideScene("HomeProfile", counter: 0.108...0.392, lower: 0.730...0.900)
}

/// Fills its space with one region of a portrait artwork.
struct ArtCrop: View {
    var asset: String
    /// The region to show, as fractions of the artwork.
    var region: CGRect
    /// Which part of the region stays visible when its top and bottom have to be cropped.
    var focusY: CGFloat = 0.5

    /// Height over width; every screen background shares this shape.
    private static let artworkAspect: CGFloat = 1848 / 851

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let width = max(size.width / region.width, size.height / (region.height * Self.artworkAspect))
            let height = width * Self.artworkAspect
            let focus = region.minY + region.height * focusY
            let y = min(-region.minY * height, max(size.height - region.maxY * height, size.height / 2 - focus * height))

            Image(asset)
                .resizable()
                .frame(width: width, height: height)
                .offset(x: size.width / 2 - region.midX * width, y: y)
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .clipped()
        }
        .accessibilityHidden(true)
    }
}

enum WideMenuItem: CaseIterable, Identifiable {
    case home
    case orders
    case chef
    case collection
    case achievements

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "Home"
        case .orders: "Orders"
        case .chef: "Chef"
        case .collection: "Collection"
        case .achievements: "Achievements"
        }
    }

    var icon: String {
        switch self {
        case .home: "house.fill"
        case .orders: "list.clipboard.fill"
        case .chef: "fork.knife"
        case .collection: "book.fill"
        case .achievements: "trophy.fill"
        }
    }

    /// Nil for Chef, the to-do board every other screen sits on top of.
    var destination: AddTaskMenuDestination? {
        switch self {
        case .home: .profile
        case .orders: .orders
        case .chef: nil
        case .collection: .collection
        case .achievements: .achievements
        }
    }
}

enum WidePalette {
    static let ink = Color(red: 0.24, green: 0.13, blue: 0.06)
    static let softInk = Color(red: 0.43, green: 0.27, blue: 0.16)
    static let paper = Color(red: 0.99, green: 0.93, blue: 0.86)
    static let paperShade = Color(red: 0.98, green: 0.85, blue: 0.69)
    static let tile = Color(red: 1.0, green: 0.98, blue: 0.96)
    static let tileEdge = Color(red: 0.91, green: 0.78, blue: 0.65)
    static let wood = Color(red: 0.30, green: 0.15, blue: 0.08)
    static let darkWood = Color(red: 0.17, green: 0.08, blue: 0.04)
    static let woodEdge = Color(red: 0.72, green: 0.40, blue: 0.18)
    static let cream = Color(red: 1.0, green: 0.87, blue: 0.67)
    static let red = Color(red: 0.80, green: 0.07, blue: 0.17)
    static let pink = Color(red: 0.91, green: 0.13, blue: 0.42)
}

/// Open and lying flat, the scene and the board each take one half so nothing sits on the fold.
/// Taller than wide (closed), the scene sits above the board.
struct WideStage<Board: View>: View {
    var scene: WideScene
    var selected: WideMenuItem
    var header: GachaponHeader?
    /// How much of the closed screen's height the scene gets.
    var sceneShare: CGFloat = 0.36
    var navigate: (AddTaskMenuDestination?) -> Void
    @ViewBuilder var board: Board

    private let gutter: CGFloat = 12

    var body: some View {
        GeometryReader { proxy in
            let full = WideStageMetrics.fullSize(proxy)
            let insets = proxy.safeAreaInsets
            let isSideBySide = full.width > full.height
            let sceneHeight = full.height * sceneShare

            // Closed, the status area only reaches down the side of the scene, so the board
            // and menu below it can use the full width.
            let lowerEdges: Edge.Set = isSideBySide ? [] : .horizontal

            let layout = isSideBySide
                ? AnyLayout(HStackLayout(spacing: 0))
                : AnyLayout(VStackLayout(spacing: 0))

            ZStack {
                backdrop(isSideBySide: isSideBySide, sceneHeight: sceneHeight)
                    .ignoresSafeArea()

                if isSideBySide {
                    VStack(spacing: 0) {
                        headerRow
                        Spacer(minLength: 0)
                        WideMenuBar(selected: selected, navigate: navigate)
                    }
                    .padding(gutter)
                    .frame(width: max(0, full.width / 2 - insets.leading))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // One board in both poses, so folding keeps its scroll position and text entry.
                layout {
                    if isSideBySide {
                        Color.clear
                            .frame(width: max(0, full.width / 2 - insets.leading))
                            .allowsHitTesting(false)
                    } else {
                        headerRow
                            .padding([.top, .horizontal], gutter)
                            .frame(height: max(0, sceneHeight - insets.top - 20), alignment: .top)
                    }

                    board
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(WidePaper())
                        .padding(gutter)
                        .ignoresSafeArea(.container, edges: lowerEdges)

                    if !isSideBySide {
                        WideMenuBar(selected: selected, navigate: navigate)
                            .padding(.horizontal, gutter)
                            .padding(.bottom, 4)
                            .ignoresSafeArea(.container, edges: lowerEdges)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea(.keyboard)
        .background(WidePalette.darkWood.ignoresSafeArea())
    }

    private var headerRow: some View {
        HStack(alignment: .top, spacing: 8) {
            if let header {
                VStack(alignment: .leading, spacing: 5) {
                    WideHeader(header: header)
                    WideScoreSign(eatenCount: header.eatenCount)
                }
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func backdrop(isSideBySide: Bool, sceneHeight: CGFloat) -> some View {
        let wood = LinearGradient(colors: [WidePalette.wood, WidePalette.darkWood], startPoint: .top, endPoint: .bottom)
        if isSideBySide {
            HStack(spacing: 0) {
                GeometryReader { proxy in
                    VStack(spacing: 0) {
                        ArtCrop(asset: scene.asset, region: scene.counter, focusY: 0.6)
                            .frame(height: proxy.size.height * 0.56)
                        WidePalette.woodEdge.frame(height: 4)
                        ArtCrop(asset: scene.asset, region: scene.lower)
                        // The menu sits here, below the characters rather than over them.
                        wood.frame(height: 72)
                    }
                }
                wood
            }
        } else {
            VStack(spacing: 0) {
                ArtCrop(asset: scene.asset, region: scene.counter, focusY: 0.68)
                    .frame(height: sceneHeight)
                wood
            }
        }
    }
}

/// The board's paper, framed in wood like the painted one.
struct WidePaper: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(LinearGradient(colors: [WidePalette.paper, WidePalette.paperShade], startPoint: .top, endPoint: .bottom))
            .strokeBorder(WidePalette.woodEdge, lineWidth: 4)
            .shadow(color: .black.opacity(0.4), radius: 8, y: 3)
    }
}

/// Name, level, and sushi count.
struct WideHeader: View {
    var header: GachaponHeader

    var body: some View {
        HStack(spacing: 8) {
            ArtCrop(asset: "ChefNoon", region: CGRect(x: 0.016, y: 0.0435, width: 0.104, height: 0.048))
                .frame(width: 38, height: 38)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(header.name)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text("Lv. \(header.levelInfo.level)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .fixedSize()
                    ProfileLevelMeter(
                        progress: header.levelInfo.progress,
                        fill: [Color(red: 1.0, green: 0.86, blue: 0.48), Color(red: 0.96, green: 0.68, blue: 0.28)]
                    )
                    .frame(width: 46, height: 6)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(.white)
        .padding(.leading, 5)
        .padding(.trailing, 14)
        .padding(.vertical, 5)
        .background(WidePalette.wood.opacity(0.92), in: Capsule())
        .overlay(Capsule().strokeBorder(WidePalette.woodEdge, lineWidth: 2))
    }
}

/// The painted "Sushi Eaten Today" sign, cut out of the night art, with the live count on it.
struct WideScoreSign: View {
    var eatenCount: Int

    /// The sign's place in the 851 x 1847 ChefNight artwork.
    private static let sign = CGRect(x: 625, y: 97, width: 210, height: 106)
    private static let width: CGFloat = 116

    var body: some View {
        let scale = Self.width / Self.sign.width
        ZStack(alignment: .topLeading) {
            ArtCrop(asset: "ChefNight", region: CGRect(
                x: Self.sign.minX / 851,
                y: Self.sign.minY / 1847,
                width: Self.sign.width / 851,
                height: Self.sign.height / 1847
            ))
            Text(MealLimit.countText(eatenCount))
                .font(.system(size: 40 * scale, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 112 * scale)
                .position(x: 147 * scale, y: 38 * scale)
            Text("Sushi Eaten Today")
                .font(.system(size: 21 * scale, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 186 * scale)
                .position(x: 105 * scale, y: 77 * scale)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.55), radius: 1.5, y: 1)
        .frame(width: Self.width, height: Self.sign.height * scale)
        .clipShape(RoundedRectangle(cornerRadius: 21 * scale))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MealLimit.accessibilityText(eatenCount))
    }
}

struct WideMenuBar: View {
    var selected: WideMenuItem
    var navigate: (AddTaskMenuDestination?) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(WideMenuItem.allCases) { item in
                Button {
                    guard item != selected else { return }
                    navigate(item.destination)
                } label: {
                    VStack(spacing: 2) {
                        icon(for: item)
                            .frame(height: 30)
                        Text(item.title)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(item == selected ? Color(red: 1.0, green: 0.55, blue: 0.78) : WidePalette.cream)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(item == selected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: [WidePalette.wood, WidePalette.darkWood], startPoint: .top, endPoint: .bottom))
                .strokeBorder(WidePalette.woodEdge, lineWidth: 2)
        )
    }

    @ViewBuilder
    private func icon(for item: WideMenuItem) -> some View {
        if item == .chef {
            ArtCrop(asset: "ChefNoon", region: CGRect(x: 0.440, y: 0.8975, width: 0.118, height: 0.0545))
                .frame(width: 34, height: 34)
                .clipShape(Circle())
        } else {
            Image(systemName: item.icon)
                .font(.system(size: 20, weight: .bold))
        }
    }
}

// MARK: - To-do board

struct WideTodoBoard: View {
    var sections: [TodoBoardSection]
    var daypart: Daypart
    var now: Date
    var add: () -> Void
    var toggle: (SushiTask) -> Void
    var delete: (SushiTask) -> Void
    var edit: (SushiTask) -> Void
    var reorder: ([SushiTask.ID]) -> Void

    private var openCount: Int {
        sections.filter { $0.kind != .done }.reduce(0) { $0 + $1.tasks.count }
    }

    private var subtitle: String {
        if sections.isEmpty { return "Tell Chef what to remember." }
        return openCount == 0 ? "All done. Enjoy your sushi!" : "\(openCount) to do"
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Your Orders")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                    Text(subtitle)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(WidePalette.softInk)
                }
                .foregroundStyle(WidePalette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                Spacer(minLength: 0)

                Button(action: add) {
                    Label("Add a Task", systemImage: "plus")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(WidePalette.red.gradient, in: Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize()
            }

            if sections.isEmpty {
                VStack(spacing: 8) {
                    Text("🍣")
                        .font(.system(size: 44))
                        .accessibilityHidden(true)
                    Text("Nothing on the board")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                    Text("Add a to-do and Chef will keep track of it.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(WidePalette.softInk)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(WidePalette.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                TaskBoardView(
                    sections: sections,
                    showsHeaders: true,
                    daypart: daypart,
                    now: now,
                    rowHeight: 52,
                    rowSpacing: 7,
                    toggle: toggle,
                    delete: delete,
                    edit: edit,
                    reorder: reorder
                )
            }
        }
        .padding(14)
    }
}

/// The whole painted "Your customer is full!" sign, hung on the board as a framed picture.
struct WideFullBoard: View {
    var daypart: Daypart

    /// The small side signs hang lower in the daytime art.
    private var sign: CGRect {
        CGRect(x: 0.015, y: 0.440, width: 0.970, height: daypart == .night ? 0.262 : 0.290)
    }

    var body: some View {
        ArtCrop(asset: daypart.thankAsset, region: sign)
            .aspectRatio(sign.width * 851 / (sign.height * 1848), contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(WidePalette.woodEdge, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 5, y: 3)
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(MealLimit.fullMessage)
    }
}

// MARK: - Add or edit a to-do

struct WideTaskForm: View {
    var isEditing: Bool
    @Binding var title: String
    @Binding var category: TaskCategory
    @Binding var repeatOption: AddTaskRepeatOption
    var dateText: String
    var timeText: String
    var reminderIsOn: Bool
    /// Reminders are Premium, so without it the button opens the Premium sheet.
    var reminderIsLocked: Bool
    /// A to-do with no time has nothing to remind about.
    var reminderIsAvailable: Bool
    var chooseDate: () -> Void
    var chooseTime: () -> Void
    var toggleReminder: () -> Void
    var submit: () -> Void
    var close: () -> Void

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(isEditing ? "Edit Task" : "Add a Task")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(WidePalette.ink)
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(WidePalette.pink.gradient, in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isEditing ? "Close Edit Task" : "Close Add Task")
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    TextField(
                        "What do you need to do?",
                        text: $title,
                        prompt: Text("What do you need to do?").foregroundStyle(WidePalette.softInk.opacity(0.75))
                    )
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(WidePalette.ink)
                    .submitLabel(.done)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 50)
                    .modifier(WideTile())
                    .onChange(of: title) { _, newValue in
                        if newValue.count > 60 { title = String(newValue.prefix(60)) }
                    }

                    HStack(spacing: 10) {
                        pickerTile("Date", value: dateText, icon: "calendar", action: chooseDate)
                        pickerTile("Time", value: timeText, icon: "clock", action: chooseTime)
                    }

                    HStack(spacing: 10) {
                        reminderTile
                        categoryTile
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Repeat")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(WidePalette.softInk)
                        HStack(spacing: 6) {
                            ForEach(AddTaskRepeatOption.allCases) { option in
                                repeatButton(option)
                            }
                        }
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)

            Button(action: submit) {
                Text(isEditing ? "Save" : "Add Task")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(WidePalette.pink.gradient, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canSubmit)
            .opacity(canSubmit ? 1 : 0.5)
        }
        .padding(14)
    }

    private func pickerTile(_ caption: String, value: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            tileLabel(caption, value: value, icon: icon)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(caption), \(value)")
    }

    private var reminderTile: some View {
        Button(action: toggleReminder) {
            tileLabel(
                "Reminder",
                value: reminderIsLocked ? "Premium" : reminderIsOn ? "On" : "Off",
                icon: reminderIsLocked ? "crown.fill" : reminderIsOn ? "bell.fill" : "bell.slash.fill"
            )
        }
        .buttonStyle(.plain)
        .disabled(!reminderIsLocked && !reminderIsAvailable)
        .opacity(!reminderIsLocked && !reminderIsAvailable ? 0.5 : 1)
        .accessibilityLabel(reminderIsLocked ? "Reminders, Premium" : "Reminder \(reminderIsOn ? "on" : "off")")
    }

    private var categoryTile: some View {
        Menu {
            Picker("Category", selection: $category) {
                ForEach(TaskCategory.allCases) { option in
                    Label(option.displayName, systemImage: option.icon).tag(option)
                }
            }
        } label: {
            tileLabel("Category", value: category.displayName, icon: category.icon)
        }
        .accessibilityLabel("Category, \(category.displayName)")
    }

    private func tileLabel(_ caption: String, value: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(WidePalette.pink)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text(caption)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(WidePalette.softInk)
                Text(value)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(WidePalette.ink)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 50)
        .modifier(WideTile())
        .contentShape(Rectangle())
    }

    private func repeatButton(_ option: AddTaskRepeatOption) -> some View {
        let isSelected = repeatOption == option
        return Button {
            repeatOption = option
        } label: {
            Text(option.title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? WidePalette.pink : WidePalette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity, minHeight: 44)
                .modifier(WideTile(isSelected: isSelected))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct WideTile: ViewModifier {
    var isSelected = false

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color(red: 1.0, green: 0.92, blue: 0.94) : WidePalette.tile)
                .strokeBorder(isSelected ? WidePalette.pink : WidePalette.tileEdge, lineWidth: isSelected ? 2 : 1)
        )
    }
}

/// Sizing for the tall character and achievement illustrations (850 x 1850 pixels).
enum PosterPage {
    static let designSize = CGSize(width: 850, height: 1850)

    /// Fills a phone screen. On iPhone Duo's open screen held upright, fits the whole page instead.
    static func width(in screen: CGSize) -> CGFloat {
        guard screen.width > 480 else { return screen.width }
        return min(480, screen.height * designSize.width / designSize.height)
    }
}

/// A tall illustration opened like a book for iPhone Duo's open screen:
/// the character on the left, the detail boxes on the right.
struct PosterSpread<Poster: View>: View {
    var asset: String
    /// Where the detail boxes start, in source pixels.
    var detailsTop: CGFloat
    var size: CGSize
    /// Draws the whole illustration at a scale.
    var poster: (CGFloat) -> Poster

    /// The detail boxes sit inside these source columns; the rest is scenery.
    private let detailsColumns: ClosedRange<CGFloat> = 22...828
    /// Keeps the boxes below the clock and battery in the top right corner.
    private let statusHeight: CGFloat = 112
    private let margin: CGFloat = 16

    /// Only the open screen is tall enough. Folded, even turned sideways, the page stays in one piece and scrolls.
    static func fits(_ screen: CGSize) -> Bool {
        screen.height > 600 && screen.width > screen.height
    }

    var body: some View {
        let page = PosterPage.designSize
        let heroWidth = size.width * 0.47
        let heroScale = max(size.height / detailsTop, heroWidth / page.width)

        let columnWidth = size.width - heroWidth
        let sourceWidth = detailsColumns.upperBound - detailsColumns.lowerBound
        let sourceHeight = page.height - detailsTop
        let room = size.height - statusHeight - margin
        let detailsScale = min((columnWidth - margin * 2) / sourceWidth, room / sourceHeight)
        let detailsSize = CGSize(width: sourceWidth * detailsScale, height: sourceHeight * detailsScale)

        ZStack(alignment: .topLeading) {
            PosterBackdrop(asset: asset)
                .frame(width: size.width, height: size.height)
                .clipped()

            poster(heroScale)
                .offset(x: (heroWidth - page.width * heroScale) / 2)
                .frame(width: heroWidth, height: size.height, alignment: .topLeading)
                .clipped()
                .shadow(color: .black.opacity(0.45), radius: 14, x: 4)

            poster(detailsScale)
                .offset(x: -detailsColumns.lowerBound * detailsScale, y: -detailsTop * detailsScale)
                .frame(width: detailsSize.width, height: detailsSize.height, alignment: .topLeading)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(WidePalette.woodEdge, lineWidth: 3)
                }
                .shadow(color: .black.opacity(0.4), radius: 12, y: 5)
                .offset(
                    x: heroWidth + (columnWidth - detailsSize.width) / 2,
                    y: statusHeight + (room - detailsSize.height) / 2
                )
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
    }
}

/// The illustration itself, softly blurred and dimmed, for the space around a page.
struct PosterBackdrop: View {
    var asset: String

    var body: some View {
        GeometryReader { proxy in
            Image(asset)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                .blur(radius: 24, opaque: true)
                .overlay(WidePalette.darkWood.opacity(0.45))
                .clipped()
        }
        .accessibilityHidden(true)
    }
}

/// The round back button over a full-screen illustration. Place it inside the safe area.
struct PosterBackButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(Color(red: 0.24, green: 0.12, blue: 0.06))
                .frame(width: 42, height: 42)
                .background(Circle().fill(Color(red: 1.0, green: 0.92, blue: 0.80)))
                .overlay(Circle().stroke(Color.white.opacity(0.80), lineWidth: 2))
                .shadow(color: .black.opacity(0.24), radius: 8, y: 4)
        }
        .accessibilityLabel("Back")
        .padding(.leading, 10)
        .padding(.top, 8)
    }
}
