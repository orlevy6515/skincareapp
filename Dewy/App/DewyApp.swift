import SwiftUI

@main
struct DewyApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                // The app is Hebrew-first and right-to-left, whatever the device language is.
                .environment(\.locale, Locale(identifier: "he_IL"))
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.light)
                .tint(Theme.iris)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var showSplash = true

    var body: some View {
        ZStack {
            MainTabView()
            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.easeOut(duration: 0.4)) { showSplash = false }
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
                .tabItem { Label("בית", systemImage: "house") }
                .tag(AppTab.home)
            MyRoutineView()
                .tabItem { Label("שגרה", systemImage: "drop") }
                .tag(AppTab.routine)
            ScanFlowView()
                .tabItem { Label("סריקה", systemImage: "viewfinder") }
                .tag(AppTab.scan)
            ShopView()
                .tabItem { Label("חנות", systemImage: "bag") }
                .badge(model.cartCount)
                .tag(AppTab.shop)
            ProfileView()
                .tabItem { Label("פרופיל", systemImage: "person") }
                .tag(AppTab.profile)
        }
    }
}

struct SplashView: View {
    @State private var shown = false

    var body: some View {
        ZStack {
            AuroraBackground().ignoresSafeArea()
            VStack(spacing: 22) {
                GlassTile(corner: 44) {
                    DropLogo()
                        .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .frame(width: 48, height: 62)
                        .frame(width: 150, height: 150)
                }
                .scaleEffect(shown ? 1 : 0.86)
                Text(verbatim: "dewy")
                    .font(.system(size: 34, weight: .medium))
                    .tracking(1)
                    .foregroundStyle(.white)
                Text("טיפוח קוריאני בהתאמה אישית,\nשאפשר לסמוך עליו")
                    .font(.system(size: 20, weight: .regular))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.92))
            }
            .opacity(shown ? 1 : 0)
        }
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) { shown = true } }
    }
}

/// The water-drop mark used on the splash screen.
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
