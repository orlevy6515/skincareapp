import SwiftUI

/// Sales and decision screen shown after the scan: the stages, this stage's routine, alternatives and price.
struct RoutineOfferView: View {
    @Environment(AppModel.self) private var model
    var onDone: () -> Void

    @State private var part: Daypart = .morning
    @State private var chosen: [String: Product] = [:]   // step id → swapped product
    @State private var showCheckout = false
    @State private var addMasks = false

    private var steps: [RoutineStep] {
        let all = part == .morning ? Mock.morning : Mock.evening
        // A minimalist routine keeps only the essentials: cleanse, moisturize, protect.
        if model.quiz.routineStyle == "מינימליסטית" {
            return all.filter { ["ניקוי", "קרם", "SPF"].contains($0.slot) }
        }
        return all
    }

    private var total: Int {
        let all = Mock.morning + Mock.evening.filter { e in !Mock.morning.contains { $0.product.id == e.product.id } }
        return all.reduce(0) { $0 + (chosen[$1.id] ?? $1.product).price } + (addMasks ? 24 : 0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("שלב \(model.currentStage.id) · \(model.currentStage.name) · מספיק ל־\(model.currentStage.weeks) שבועות").captionStyle()
                Text("השגרה המומלצת לך").font(.system(size: 26, weight: .semibold))

                timeline

                if !model.quiz.goals.isEmpty {
                    Label("נבנתה לפי: " + model.quiz.goals.compactMap { Taxonomy.concern($0)?.title }.joined(separator: " · "), systemImage: "sparkles")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sageText)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.sage))
                }

                Picker("זמן", selection: $part) {
                    ForEach(Daypart.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                HStack(alignment: .firstTextBaseline) {
                    Text("\(steps.count) שלבים · כ־4 דקות").captionStyle()
                    Spacer()
                    Text("סה״כ לשלב ").captionStyle()
                    Text(shekels(total)).font(.system(size: 18, weight: .medium)).monospacedDigit()
                }

                ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                    stepCard(step, number: index + 1)
                }

                Toggle(isOn: $addMasks) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("תוספת: מסכת בד ×2 בשבוע").font(.system(size: 13, weight: .semibold))
                        Text("לא חובה · +₪24").captionStyle()
                    }
                }
                .tint(Theme.sageDeep)
                .dewyCard(padding: 10)

                Text("ההמלצות הן הכוונה קוסמטית בלבד ואינן ייעוץ רפואי. מומלץ לבצע בדיקת רגישות לפני שימוש במוצר חדש.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)

                Button("רכישת השגרה · \(shekels(total))") { showCheckout = true }
                    .buttonStyle(.dewyPrimary)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("השגרה שלך")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCheckout) {
            CheckoutSheet(title: "חבילת שלב \(model.currentStage.name)", total: total) {
                onDone()
                model.selectedTab = .routine
            }
            .presentationDetents([.medium])
        }
    }

    private var timeline: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(model.stages) { stage in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(stage.id). \(stage.name)").font(.system(size: 12, weight: .semibold))
                        Text("\(stage.weeks) שב׳ · \(shekels(stage.price))").font(.system(size: 10.5)).foregroundStyle(Theme.muted)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 10).fill(stage.status == .current ? Theme.stone : .white))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(stage.status == .current ? Theme.ink : Theme.line, lineWidth: stage.status == .current ? 1 : Theme.hairline))
                    .opacity(stage.status == .locked ? 0.6 : 1)
                }
            }
            .padding(1)
        }
    }

    private func stepCard(_ step: RoutineStep, number: Int) -> some View {
        let product = chosen[step.id] ?? step.product
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                ProductTile(product: product, size: 42, corner: 11)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(number). \(step.slot) · \(product.brand)").captionStyle()
                    Text(product.name).font(.system(size: 14, weight: .bold))
                    Text(product.keyActive).font(.system(size: 11)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(shekels(product.price)).font(.system(size: 14, weight: .medium)).monospacedDigit()
            }
            if !product.why.isEmpty {
                Label(product.why, systemImage: "sparkles")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.sageText)
            }
            if !step.alternatives.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        if chosen[step.id] != nil {
                            altButton(step: step, product: step.product, tradeOff: "המקורי")
                        }
                        ForEach(step.alternatives.filter { $0.product.id != product.id }) { alt in
                            altButton(step: step, product: alt.product, tradeOff: alt.tradeOff)
                        }
                    }
                }
            }
        }
        .dewyCard(padding: 10, highlighted: chosen[step.id] != nil)
    }

    private func altButton(step: RoutineStep, product: Product, tradeOff: String) -> some View {
        Button {
            withAnimation { chosen[step.id] = product.id == step.product.id ? nil : product }
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text("חלופה: \(product.name)").font(.system(size: 11, weight: .bold)).lineLimit(1)
                Text("\(product.brand) · \(shekels(product.price)) · \(tradeOff)").font(.system(size: 10.5)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.warm))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.chipBorder, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
            .foregroundStyle(Theme.ink)
        }
        .buttonStyle(.plain)
    }
}

/// Mock checkout. Real payments go through Apple Pay / cards via a payment provider (never In-App Purchase).
struct CheckoutSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let title: String
    let total: Int
    var onPaid: () -> Void
    @State private var paid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if paid {
                Spacer()
                Image(systemName: "checkmark.circle").font(.system(size: 48, weight: .thin)).frame(maxWidth: .infinity)
                Text("ההזמנה התקבלה").font(Theme.display(24)).frame(maxWidth: .infinity)
                Text("ספירת הימים תתחיל כשתסמני שהחבילה הגיעה.").captionStyle().frame(maxWidth: .infinity)
                Spacer()
                Button("סגירה") { dismiss(); onPaid() }.buttonStyle(.dewyPrimary)
            } else {
                Text(title).font(.system(size: 18, weight: .semibold))
                row("סכום ביניים", shekels(total))
                row("משלוח", "חינם")
                row("נקודות שיצברו", "+\(total)")
                Divider()
                row("לתשלום (כולל מע״מ)", shekels(total)).fontWeight(.semibold)
                Text("גרסת הדגמה: לא מתבצע חיוב אמיתי.").captionStyle()
                Spacer()
                Button {
                    withAnimation { paid = true }
                    model.points += total
                } label: {
                    Label("לתשלום עם Apple Pay", systemImage: "apple.logo")
                }
                .buttonStyle(.dewyPrimary)
            }
        }
        .padding(24)
        .background(Theme.porcelain)
    }

    private func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a); Spacer(); Text(b).monospacedDigit() }.font(.subheadline)
    }
}
