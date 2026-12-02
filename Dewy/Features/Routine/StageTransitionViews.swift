import SwiftUI

// MARK: - Package on the way

/// Shown while the next package is awaiting delivery. The day counter only starts on "arrived".
struct ShippingView: View {
    @Environment(AppModel.self) private var model
    var onArrived: () -> Void

    private let steps: [(String, String, Int)] = [
        ("ההזמנה התקבלה", "היום, 10:12", 1),
        ("נשלחה מהמחסן", "מחר", 1),
        ("בדרך אלייך", "צפי: בעוד 2–3 ימי עסקים", 2),
        ("הגיעה", "", 0),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("שלב \(model.currentStage.id) · \(model.currentStage.name)").captionStyle()
                    Text("החבילה בדרך").font(.system(size: 26, weight: .semibold))
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, item in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(spacing: 0) {
                                dot(state: item.2)
                                if index < steps.count - 1 {
                                    Rectangle().fill(item.2 == 1 ? Theme.ink : Theme.line).frame(width: 1, height: 30)
                                }
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.0)
                                    .font(.system(size: 14, weight: item.2 == 2 ? .semibold : .regular))
                                    .foregroundStyle(item.2 == 0 ? Theme.faint : Theme.ink)
                                if !item.1.isEmpty { Text(item.1).font(.system(size: 11)).foregroundStyle(Theme.muted) }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dewyCard(padding: 14)

                Text("ספירת \(model.currentStage.plannedDays) הימים של שלב ה\(model.currentStage.name) תתחיל רק כשתסמני שהחבילה הגיעה. עד אז ממשיכים עם המוצרים שנשארו: ניקוי, לחות ו־SPF.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.sageText)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))

                Button("החבילה הגיעה · להתחיל את השלב") {
                    model.markPackageArrived()
                    onArrived()
                }
                .buttonStyle(.dewyPrimary)

                Text("תזכורת תישלח ביום ההגעה הצפוי")
                    .captionStyle()
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func dot(state: Int) -> some View {
        switch state {
        case 1:
            Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                .frame(width: 19, height: 19).background(Circle().fill(Theme.ink))
        case 2:
            Circle().stroke(Theme.ink, lineWidth: 1.5).frame(width: 19, height: 19)
        default:
            Circle().stroke(Theme.chipBorder, lineWidth: 1).frame(width: 19, height: 19)
        }
    }
}

// MARK: - Stage complete

struct StageCompleteView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ZStack(alignment: .bottomLeading) {
                    Circle().stroke(Theme.ink, lineWidth: 1.2).frame(width: 118, height: 118)
                    FaceAvatar(index: 1, size: 100).padding(9)
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 28, height: 28).background(Circle().fill(Theme.ink))
                        .overlay(Circle().stroke(Theme.porcelain, lineWidth: 2))
                        .offset(x: 6, y: -4)
                }
                .padding(.top, 24)

                Text("\(model.currentStage.plannedDays) מתוך \(model.currentStage.plannedDays) ימים").captionStyle()
                Text("סיימת את שלב ה\(model.currentStage.name)").font(Theme.display(26))
                Text("\(model.successes.count + 2) הצלחות סומנו").captionStyle()

                if let next = model.nextStage {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("השלב הבא").captionStyle()
                        HStack(alignment: .firstTextBaseline) {
                            Text(next.name).font(.system(size: 17, weight: .semibold))
                            Spacer()
                            Text("\(next.weeks) שבועות · \(next.plannedDays) ימים").captionStyle()
                        }
                        Text(next.goal).font(.system(size: 13)).foregroundStyle(Color(hex: 0x5A5550))
                        HStack(spacing: 6) {
                            ForEach([Mock.centellaCream, Mock.niacinamide, Mock.plumToner, Mock.spf]) { p in
                                RoundedRectangle(cornerRadius: 9).fill(p.tint)
                                    .frame(height: 52)
                                    .overlay(BottleView(shape: p.shape, color: p.tint, height: 30))
                            }
                        }
                    }
                    .dewyCard()

                    NavigationLink {
                        ProductFeedbackView()
                    } label: {
                        Text("לחבילת ה\(next.name) · \(shekels(next.price))")
                    }
                    .buttonStyle(.dewyPrimary)

                    Button("להמשיך עוד שבוע בשלב הנוכחי") {
                        model.dayInStage = model.currentStage.plannedDays - 7
                    }
                    .buttonStyle(.dewySecondary)
                } else {
                    Text("סיימת את כל התוכנית. מכאן ממשיכים בשגרת תחזוקה.")
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Feedback on carried-over products

struct ProductFeedbackView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var liked: [String: Bool] = [Mock.centellaCream.id: true, Mock.plumToner.id: false]
    @State private var swapped: Set<String> = []
    @State private var reasons: Set<String> = ["דביק מדי"]

    private let carried = [Mock.centellaCream, Mock.plumToner]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("איך היו המוצרים שממשיכים איתך?").font(Theme.display(22))
                Text("\(carried.count) מוצרים מהשלב הנוכחי נמצאים גם בחבילה הבאה.").captionStyle()

                ForEach(carried) { product in
                    card(for: product)
                }

                Label("כל תשובה מדייקת את ההמלצות הבאות שלך.", systemImage: "sparkles")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sageText)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))

                Text("הניתוח וההמלצות הם הכוונה קוסמטית בלבד ואינם ייעוץ רפואי.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)

                Button("רכישת החבילה · \(shekels(model.nextStage?.price ?? 0))") {
                    model.purchaseNextStage()
                    dismiss()
                }
                .buttonStyle(.dewyPrimary)
                Text("תשלום ב־Apple Pay או בכרטיס אשראי (בגרסת ההדגמה לא מתבצע חיוב)")
                    .captionStyle().frame(maxWidth: .infinity)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("לפני השלב הבא")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private func card(for product: Product) -> some View {
        let isLiked = liked[product.id] ?? true
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ProductTile(product: swapped.contains(product.id) ? Mock.riceToner : product, size: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(swapped.contains(product.id) ? Mock.riceToner.brand : product.brand).captionStyle()
                    Text(swapped.contains(product.id) ? Mock.riceToner.name : product.name).font(.system(size: 14, weight: .semibold))
                }
            }
            HStack(spacing: 6) {
                Button { liked[product.id] = true } label: {
                    Chip(title: "אהבתי", kind: isLiked ? .selected : .plain).frame(maxWidth: .infinity)
                }
                Button { liked[product.id] = false } label: {
                    Chip(title: "לא התחברתי", kind: isLiked ? .plain : .selected).frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)
            if isLiked {
                Text("ממשיך בחבילה הבאה").font(.system(size: 11)).foregroundStyle(Theme.muted)
            } else {
                Divider()
                FlowLayout {
                    ForEach(["דביק מדי", "ריח חזק", "בלי שינוי", "גרם לגירוי", "יקר מדי"], id: \.self) { r in
                        ToggleChip(title: r, isOn: Binding(
                            get: { reasons.contains(r) },
                            set: { on in if on { reasons.insert(r) } else { reasons.remove(r) } }))
                    }
                }
                if !swapped.contains(product.id) {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("נחליף ב־").font(.system(size: 11)).foregroundStyle(Theme.muted)
                            Text("\(Mock.riceToner.name) · \(Mock.riceToner.brand)").font(.system(size: 12.5, weight: .semibold))
                        }
                        Spacer()
                        Button("החלפה") { swapped.insert(product.id) }
                            .font(.system(size: 13)).foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Capsule().fill(Theme.ink))
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 9).fill(Theme.warm))
                } else {
                    Label("הוחלף", systemImage: "checkmark").font(.caption).foregroundStyle(Theme.sageDeep)
                }
            }
        }
        .dewyCard(padding: 10)
    }
}

// MARK: - Stage started celebration

struct StageStartView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var animate = false

    var body: some View {
        ZStack {
            Theme.porcelain.ignoresSafeArea()
            ConfettiView(animate: animate)
            VStack(spacing: 10) {
                Spacer().frame(height: 30)
                Circle().stroke(Theme.ink, lineWidth: 1.2)
                    .frame(width: 96, height: 96)
                    .overlay(Text("\(model.currentStage.id)").font(.system(size: 44, weight: .ultraLight)))
                    .scaleEffect(animate ? 1 : 0.6)
                Text("יום 1 מתוך \(model.currentStage.plannedDays)").captionStyle().padding(.top, 8)
                Text("התחלת את שלב ה\(model.currentStage.name)").font(Theme.display(28)).multilineTextAlignment(.center)
                Text("החבילה הגיעה. מכאן העור רק משתפר.").captionStyle()

                VStack(alignment: .leading, spacing: 4) {
                    Text("פתחת הטבה חדשה").captionStyle()
                    Text(model.currentStage.reward.title).font(Theme.display(22))
                    Text("ההטבה מופעלת אוטומטית בקופה").font(.system(size: 12)).foregroundStyle(Color(hex: 0x5A5550))
                    Divider().padding(.vertical, 4)
                    HStack {
                        Text("+150 נקודות")
                        Spacer()
                        Text("יתרה ").foregroundStyle(Theme.muted) + Text(model.points, format: .number).bold()
                    }
                    .font(.system(size: 13))
                }
                .dewyCard()
                .padding(.top, 14)

                if let next = model.nextStage {
                    Label("בשלב הבא, \(next.name), מחכה לך \(next.reward.title)", systemImage: "gift")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sageText)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
                }
                Spacer()
                Button("לשגרה של היום") { dismiss() }
                    .buttonStyle(.dewyPrimary)
            }
            .padding(20)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8)) { animate = true }
        }
    }
}

struct ConfettiView: View {
    let animate: Bool
    private let colors: [Color] = [Theme.ink, Color(hex: 0x8EA596), Theme.rose, Theme.chipBorder]

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<24, id: \.self) { k in
                let r = Double((k * 7919 + 13) % 97) / 97
                let q = Double((k * 104729 + 7) % 89) / 89
                RoundedRectangle(cornerRadius: k % 3 == 0 ? 1 : 3)
                    .fill(colors[k % colors.count])
                    .frame(width: k % 3 == 0 ? 9 : 5, height: k % 3 == 0 ? 1.5 : 5)
                    .rotationEffect(.degrees(Double(k * 37)))
                    .position(x: geo.size.width * (r < 0.5 ? 0.03 + r * 0.4 : 0.57 + r * 0.4),
                              y: geo.size.height * (0.03 + q * 0.22) + (animate ? 10 : -30))
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1.2).delay(Double(k % 7) * 0.08), value: animate)
            }
        }
        .allowsHitTesting(false)
        .environment(\.layoutDirection, .leftToRight)
    }
}
