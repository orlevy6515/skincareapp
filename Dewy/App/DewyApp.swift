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
            CloudDrift().ignoresSafeArea()
            // Just the wordmark, floating on a soft cloud. No frame and no tagline.
            DewyWordmark(size: 64, color: .white, written: written)
                .background { CloudPuff().frame(width: 330, height: 170).opacity(shown ? 0.5 : 0) }
                .scaleEffect(shown ? 1 : 0.94)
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

/// The "dewy" wordmark: real pen handwriting (the OFL font La Belle Aurore), with a soft glow like
/// light through a cloud and a faint violet shadow so it stays crisp on white.
/// `written` animates it being written left to right.
struct DewyWordmark: View {
    var size: CGFloat = 40
    var color: Color = Theme.ink
    var written: CGFloat = 1

    var body: some View {
        Text(verbatim: "dewy")
            .font(.custom("LaBelleAurore", size: size * 1.6))
            .foregroundStyle(color)
            // Handwriting reaches past its letter boxes (the tail of the "y"), so leave room on every side.
            .padding(.leading, size * 0.3)
            .padding(.trailing, size * 0.75)
            .padding(.vertical, size * 0.35)
            .fixedSize()
            .offset(x: size * 0.22)
            .shadow(color: .white.opacity(color == .white ? 0.75 : 0), radius: size * 0.22)
            .shadow(color: Color(hex: 0x3A1D99).opacity(0.28), radius: size * 0.12, y: size * 0.05)
            .mask {
                Rectangle()
                    .padding(-size * 0.4)
                    .scaleEffect(x: written, y: 1, anchor: .leading)
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("Dewy")
    }
}

/// A soft cloud: overlapping blurred puffs, lit from the top.
struct CloudPuff: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Ellipse().frame(width: w * 0.9, height: h * 0.5).position(x: w * 0.5, y: h * 0.68)
                Circle().frame(width: h * 0.62).position(x: w * 0.32, y: h * 0.5)
                Circle().frame(width: h * 0.8).position(x: w * 0.55, y: h * 0.4)
                Circle().frame(width: h * 0.55).position(x: w * 0.76, y: h * 0.55)
            }
            .foregroundStyle(LinearGradient(colors: [.white, .white.opacity(0.75)], startPoint: .top, endPoint: .bottom))
            .blur(radius: h * 0.14)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Clouds drifting slowly across the sky behind the logo.
struct CloudDrift: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack {
                    cloud(w * 0.9, x: drift(t, speed: 14, phase: 0, width: w), y: h * 0.16, opacity: 0.35)
                    cloud(w * 0.7, x: drift(t, speed: 9, phase: 0.55, width: w), y: h * 0.3, opacity: 0.22)
                    cloud(w * 1.1, x: drift(t, speed: 11, phase: 0.3, width: w), y: h * 0.74, opacity: 0.3)
                    cloud(w * 0.8, x: drift(t, speed: 16, phase: 0.8, width: w), y: h * 0.9, opacity: 0.25)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Moves across the screen and wraps around, so the sky never empties.
    private func drift(_ t: Double, speed: Double, phase: Double, width: CGFloat) -> CGFloat {
        let span = Double(width) * 2
        let x = (t * speed + phase * span).truncatingRemainder(dividingBy: span)
        return CGFloat(x) - width * 0.5
    }

    private func cloud(_ width: CGFloat, x: CGFloat, y: CGFloat, opacity: Double) -> some View {
        CloudPuff().frame(width: width, height: width * 0.45).position(x: x, y: y).opacity(opacity)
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
