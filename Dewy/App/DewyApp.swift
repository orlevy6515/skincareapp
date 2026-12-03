import SwiftUI

@main
struct DewyApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        DewyFonts.register()
        let title = DewyFonts.uiFont(17, .medium)
        UINavigationBar.appearance().titleTextAttributes = [.font: title]
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: DewyFonts.uiFont(32, .medium)]
        UITabBarItem.appearance().setTitleTextAttributes([.font: DewyFonts.uiFont(10, .medium)], for: .normal)
        // The tab bar ignores UITabBarItem appearance on iOS 15+, so set its own appearance too.
        let tabs = UITabBarAppearance()
        tabs.configureWithDefaultBackground()
        tabs.shadowColor = .clear
        for layout in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            layout.normal.titleTextAttributes = [.font: DewyFonts.uiFont(10, .medium)]
            layout.normal.iconColor = UIColor(Theme.muted)
            layout.normal.titleTextAttributes[.foregroundColor] = UIColor(Theme.muted)
            layout.selected.titleTextAttributes = [.font: DewyFonts.uiFont(10, .semibold), .foregroundColor: UIColor(Theme.iris)]
            layout.selected.iconColor = UIColor(Theme.iris)
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
        UISegmentedControl.appearance().setTitleTextAttributes([.font: DewyFonts.uiFont(14, .medium)], for: .normal)
        UIBarButtonItem.appearance().setTitleTextAttributes([.font: DewyFonts.uiFont(16)], for: .normal)
    }

    var body: some Scene {
        WindowGroup {
            // Checked every minute, so the night mood comes on by itself in the evening.
            TimelineView(.everyMinute) { context in
                RootView()
                    .environment(model)
                    // The app is Hebrew-first and right-to-left, whatever the device language is.
                    .environment(\.locale, Locale(identifier: "he_IL"))
                    .environment(\.layoutDirection, .rightToLeft)
                    .preferredColorScheme(model.isNight(at: context.date) ? .dark : .light)
            }
                .tint(Theme.iris)
                .font(.dewy(16))
                // A new day moves the stage counter and clears today's ticks.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { model.rollover() }
                }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if model.hasAccount {
                MainTabView()
                    .id(model.sessionID)
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
            if showSplash {
                SplashView {
                    withAnimation(.easeOut(duration: 0.4)) { showSplash = false }
                }
                .transition(.opacity)
                .zIndex(1)
            }
        }
    }
}

enum AppTab: Hashable {
    case home, routine, scan, shop, profile
}

struct MainTabView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            HomeView()
                .tabItem { tab("בית", .home) }
                .tag(AppTab.home)
            MyRoutineView()
                .tabItem { tab("שגרה", .drop) }
                .tag(AppTab.routine)
            ScanFlowView()
                .tabItem { tab("סריקה", .scan) }
                .tag(AppTab.scan)
            ShopView()
                .tabItem { tab("חנות", .bag) }
                .badge(model.cartCount)
                .tag(AppTab.shop)
            ProfileView()
                .tabItem { tab("פרופיל", .person) }
                .tag(AppTab.profile)
        }
        .sensoryFeedback(.selection, trigger: model.selectedTab)
        // A full day of routine ends in confetti, wherever it was ticked.
        .confetti(trigger: model.dayCompletedCelebration)
    }

    private func tab(_ title: String, _ glyph: Glyph) -> some View {
        Label { Text(title) } icon: { Image(uiImage: Self.icons[glyph] ?? UIImage()) }
    }

    /// The custom tab icons, rendered once.
    @MainActor private static let icons: [Glyph: UIImage] = Dictionary(
        uniqueKeysWithValues: [Glyph.home, .drop, .scan, .bag, .person].map { ($0, $0.tabImage()) })
}

struct SplashView: View {
    /// Called once the wordmark has been written and held for a moment.
    var onFinished: () -> Void = {}
    @State private var shown = false
    @State private var written: CGFloat = 0

    var body: some View {
        ZStack {
            AuroraBackground().ignoresSafeArea()
            VStack(spacing: 22) {
                GlassTile(corner: 44) {
                    DewyWordmark(size: 50, color: .white, written: written)
                        .frame(width: 150, height: 150)
                }
                .scaleEffect(shown ? 1 : 0.92)
                Text("טיפוח קוריאני\nשנבנה סביב העור שלך")
                    .font(.dewy(20, .regular))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.92))
            }
            .opacity(shown ? 1 : 0)
        }
        .task {
            // Starts timing only once the splash is on screen, so a slow first launch doesn't eat it.
            await Task.yield()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { shown = true }
            withAnimation(.easeInOut(duration: 1.1).delay(0.15)) { written = 1 }
            try? await Task.sleep(for: .seconds(2.0))
            onFinished()
        }
    }
}

/// The "dewy" wordmark: one continuous monoline script stroke (Assets: Wordmark, drawn from the
/// OFL font Sacramento with a thickened stroke). `written` animates it being written left to right.
struct DewyWordmark: View {
    var size: CGFloat = 40
    var color: Color = Theme.ink
    var written: CGFloat = 1

    var body: some View {
        Image("Wordmark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(height: size * 1.4)
            .foregroundStyle(color)
            .mask {
                // Slightly larger than the image so the tail of the "y" is never cut.
                Rectangle()
                    .padding(-6)
                    .scaleEffect(x: written, y: 1, anchor: .leading)
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("Dewy")
    }
}

/// The water-drop mark (kept for small decorative uses).
struct DropLogo: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.64),
                   control1: CGPoint(x: rect.midX + w * 0.25, y: rect.minY + h * 0.25),
                   control2: CGPoint(x: rect.maxX, y: rect.minY + h * 0.42))
        p.addArc(center: CGPoint(x: rect.midX, y: rect.minY + h * 0.64),
                 radius: w / 2, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.minX, y: rect.minY + h * 0.42),
                   control2: CGPoint(x: rect.midX - w * 0.25, y: rect.minY + h * 0.25))
        return p
    }
}

#Preview {
    RootView().environment(AppModel())
        .environment(\.layoutDirection, .rightToLeft)
}
