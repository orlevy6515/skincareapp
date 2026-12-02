import SwiftUI

enum ScanStep: Hashable {
    case consent, capture, analysis, age, skin, offer
}

/// Free AI scan: consent → selfie → annotated result → prefilled questionnaire → routine offer.
struct ScanFlowView: View {
    @State private var path: [ScanStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScanIntroView(path: $path)
                .navigationDestination(for: ScanStep.self) { step in
                    switch step {
                    case .consent: ConsentView(path: $path)
                    case .capture: CaptureView(path: $path)
                    case .analysis: AnalysisView(path: $path)
                    case .age: AgeQuestionView(path: $path)
                    case .skin: SkinQuestionView(path: $path)
                    case .offer: RoutineOfferView(onDone: { path = [] })
                    }
                }
        }
    }
}

struct ScanIntroView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("סריקת עור").font(.system(size: 26, weight: .semibold)).padding(.top, 8)
                HStack(spacing: 12) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 28, weight: .light))
                        .frame(width: 56, height: 56)
                        .background(RoundedRectangle(cornerRadius: 16).fill(.white))
                    VStack(alignment: .leading, spacing: 3) {
                        Chip(title: "חינם", kind: .ai)
                        Text("סריקה בכ־30 שניות").font(.system(size: 16, weight: .bold))
                        Text("צילום סלפי באור יום, בלי איפור").captionStyle()
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 22).fill(
                    LinearGradient(colors: [Theme.stone, Theme.sage], startPoint: .topLeading, endPoint: .bottomTrailing)))

                VStack(alignment: .leading, spacing: 10) {
                    bullet("sparkles", "ה־AI מסמן על התמונה מה הוא רואה: אדמומיות, שומניות, כתמים ועוד")
                    bullet("list.bullet.clipboard", "שאלון קצר שכבר ממולא לפי הסריקה. את רק מאשרת או מתקנת")
                    bullet("drop", "מקבלים שגרה בשלבים, עם הסבר לכל מוצר")
                }

                Button(model.hasScanned ? "סריקה חדשה" : "להתחיל") {
                    path.append(model.hasConsented ? .capture : .consent)
                }
                .buttonStyle(.dewyPrimary)
                .padding(.top, 8)

                if model.hasScanned {
                    Button("לתוצאה האחרונה") { path.append(.analysis) }
                        .buttonStyle(.dewySecondary)
                }
            }
            .padding(.horizontal, 16)
        }
        .background(Theme.porcelain)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func bullet(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).frame(width: 22).foregroundStyle(Theme.sageDeep)
            Text(text).font(.subheadline)
        }
    }
}

// MARK: - Consent (blocking)

struct ConsentView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]
    @State private var notMedical = false
    @State private var photos = false
    @State private var age = false

    private var allChecked: Bool { notMedical && photos && age }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("לפני שמתחילים").font(.system(size: 17, weight: .semibold))
                Text("הניתוח נעשה על ידי בינה מלאכותית ונועד להמלצות טיפוח קוסמטיות בלבד. הוא אינו אבחנה רפואית ואינו מחליף רופא עור. ניתוח AI עלול להיות לא מדויק. אם את בהריון או מניקה, יש לך מצב עור מאובחן, או תגובה חזקה שנמשכת יותר משבוע, פני לרופא/ה או לרוקח/ת.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color(hex: 0x5A5550))
                    .dewyCard()

                CheckRow(isOn: $notMedical, text: "קראתי והבנתי שהניתוח אינו ייעוץ רפואי, ושהחברה אינה נושאת באחריות לתוצאות רפואיות של השימוש בהמלצות.")
                CheckRow(isOn: $photos, text: "אני מסכים/ה לעיבוד ושמירת תמונות הפנים שלי כמתואר במדיניות הפרטיות.")
                CheckRow(isOn: $age, text: "אני מעל גיל 18, או בגיל 13–17 והורה שלי יאשר את הסריקה.")

                HStack(spacing: 16) {
                    Link("תנאי שימוש", destination: URL(string: "https://example.com/terms")!)
                    Link("מדיניות פרטיות", destination: URL(string: "https://example.com/privacy")!)
                }
                .font(.footnote)

                Button("צילום סלפי") {
                    model.hasConsented = true
                    path.append(.capture)
                }
                .buttonStyle(.dewyPrimary)
                .disabled(!allChecked)
                .padding(.top, 6)

                if !allChecked {
                    Text("הכפתור נפתח אחרי סימון כל התיבות").captionStyle().frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("סריקת עור")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CheckRow: View {
    @Binding var isOn: Bool
    let text: String

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(isOn ? Theme.ink : .white)
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(isOn ? Theme.ink : Theme.chipBorder, lineWidth: 1.5))
                    .overlay {
                        if isOn { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white) }
                    }
                    .frame(width: 22, height: 22)
                Text(text).font(.system(size: 13)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Theme.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Capture (simulated for now)

struct CaptureView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]
    @State private var scanning = false
    @State private var progress = 0.0

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 28).fill(Color(hex: 0x2A2624))
                FacePhoto(index: 1)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .opacity(0.9)
                Ellipse()
                    .stroke(.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .padding(.horizontal, 60)
                    .padding(.vertical, 50)
                if scanning {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, Theme.sage.opacity(0.8), .clear], startPoint: .top, endPoint: .bottom))
                            .frame(height: 60)
                            .offset(y: geo.size.height * progress - 30)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                }
            }
            .frame(maxHeight: 420)

            HStack(spacing: 8) {
                Chip(title: "תאורה טובה", kind: .ai, systemImage: "checkmark")
                Chip(title: "פנים במרכז", kind: .ai, systemImage: "checkmark")
                Chip(title: "בלי איפור", kind: .plain)
            }

            Text("בגרסה הזו הצילום מדומה. המצלמה האמיתית עם בדיקת איכות תתווסף בשלב הבא.")
                .captionStyle()
                .multilineTextAlignment(.center)

            Spacer()
            Button(scanning ? "מנתחים..." : "צילום") { startScan() }
                .buttonStyle(.dewyPrimary)
                .disabled(scanning)
        }
        .padding(16)
        .background(Theme.porcelain)
        .navigationTitle("צילום סלפי")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func startScan() {
        scanning = true
        withAnimation(.easeInOut(duration: 1.0).repeatCount(2, autoreverses: true)) { progress = 1 }
        Task {
            try? await Task.sleep(for: .seconds(2.2))
            model.hasScanned = true
            scanning = false
            progress = 0
            path.append(.analysis)
        }
    }
}

// MARK: - Annotated analysis result

struct AnalysisView: View {
    @Binding var path: [ScanStep]
    @State private var selected: Finding?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                GeometryReader { geo in
                    ZStack {
                        FacePhoto(index: 0)
                        ForEach(Mock.findings) { f in
                            let x = geo.size.width * f.x
                            let y = geo.size.height * f.y
                            Circle()
                                .stroke(f.color, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(f.color).frame(width: 6, height: 6))
                                .contentShape(Circle())
                                .onTapGesture { selected = f }
                                .position(x: x, y: y)
                            Text(f.title)
                                .font(.system(size: 11))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Capsule().fill(.white.opacity(0.92)))
                                .overlay(Capsule().stroke(f.color, lineWidth: Theme.hairline))
                                .onTapGesture { selected = f }
                                .position(x: f.x > 0.5 ? geo.size.width - 50 : 50, y: y)
                        }
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .environment(\.layoutDirection, .leftToRight)

                if let selected {
                    Text("\(selected.title): ביטחון \(Int(selected.confidence * 100))%. " + (selected.confidence >= 0.7 ? "סומן מראש בשאלון." : "נשאל אותך בשאלון אם זה נכון."))
                        .font(.footnote)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.sage))
                }

                HStack(spacing: 12) {
                    Text("78").font(.system(size: 44, weight: .ultraLight))
                    VStack(alignment: .leading) {
                        Text("ציון עור").font(.system(size: 15, weight: .semibold))
                        Text("עור מעורב, רגישות קלה").captionStyle()
                    }
                }

                meter("לחות", 62, Color(hex: 0x8EA596))
                meter("שומניות", 71, Theme.ink)
                meter("אדמומיות", 38, Theme.rose)

                Text("הניתוח נועד להכוונה קוסמטית בלבד ואינו אבחנה רפואית.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)

                Button("המשך לשאלון") { path.append(.age) }
                    .buttonStyle(.dewyPrimary)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("ניתוח העור")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func meter(_ title: String, _ value: Int, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 12)).frame(width: 62, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.track)
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(value) / 100)
                }
            }
            .frame(height: 8)
            Text("\(value)").font(.system(size: 12, weight: .medium)).monospacedDigit().frame(width: 28)
        }
    }
}

// MARK: - Questionnaire

struct QuizHeader: View {
    let step: Int
    let total: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: Double(step), total: Double(total)).tint(Theme.ink)
        }
    }
}

struct AgeQuestionView: View {
    @Binding var path: [ScanStep]
    @State private var selected = "18–24"
    private let options = ["מתחת ל־13", "13–17", "18–24", "25–34", "35–44", "45–54", "55+"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                QuizHeader(step: 1, total: 7)
                Text("בת כמה את?").font(Theme.display(22))
                Text("הגיל משנה את מה שהעור צריך, ומה שעדיף לו לא לקבל.").captionStyle()

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(options, id: \.self) { option in
                        Button { selected = option } label: {
                            Text(option)
                                .font(.system(size: 14))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .foregroundStyle(selected == option ? .white : Theme.ink)
                                .background(RoundedRectangle(cornerRadius: 10).fill(selected == option ? Theme.ink : .white))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: Theme.hairline))
                        }
                        .buttonStyle(.plain)
                    }
                }

                ageNote

                Button("הבא") { path.append(.skin) }
                    .buttonStyle(.dewyPrimary)
                    .disabled(selected == options[0])
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("שאלה 1 מתוך 7")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var ageNote: some View {
        if selected == options[0] {
            note(title: "פרופיל ילד בחשבון של הורה",
                 body: "מתחת לגיל 13 אין סריקה ואין תמונות. ההורה מוסיף פרופיל ילד מתוך החשבון שלו ומקבל שגרה בסיסית: ניקוי עדין, לחות והגנה. זה כל מה שעור של ילד צריך.")
        } else if selected == options[1] {
            note(title: "שגרה עדינה לגיל ההתבגרות",
                 body: "3 שלבים: ניקוי עדין, לחות והגנה. בלי רטינול, חומצות חזקות או אנטי־אייג׳ינג. החשבון יקושר להורה, שמאשר הסכמה ורכישות. התמונות נשארות פרטיות.")
        }
    }

    private func note(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 13, weight: .semibold))
            Text(body).font(.system(size: 12))
        }
        .foregroundStyle(Theme.sageText)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
    }
}

struct SkinQuestionView: View {
    @Binding var path: [ScanStep]
    @State private var skinType = "מעורב"
    @State private var concerns: Set<String> = ["אדמומיות", "נקבוביות"]
    @State private var budget = 250.0
    @State private var pregnant = false

    private let types: [[String]] = [["יבש", "תחושת מתיחה"], ["שמן", "ברק לאורך היום"], ["מעורב", "שומני באזור T"], ["רגיש", "מגיב בקלות"]]
    private let allConcerns = ["אדמומיות", "נקבוביות", "קמטוטים", "כתמים", "אקנה", "יובש", "כהות"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                QuizHeader(step: 2, total: 7)
                Text("מה סוג העור שלך?").font(.system(size: 20, weight: .semibold))
                Text("מילאנו מראש לפי הסריקה. אפשר לשנות.").captionStyle()

                ForEach(types, id: \.self) { type in
                    Button { skinType = type[0] } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(type[0]).font(.system(size: 14, weight: .semibold))
                                Text(type[1]).captionStyle()
                            }
                            Spacer()
                            if type[0] == "מעורב" {
                                Chip(title: "AI", kind: .ai, systemImage: "checkmark")
                            }
                            Image(systemName: skinType == type[0] ? "largecircle.fill.circle" : "circle")
                                .foregroundStyle(skinType == type[0] ? Theme.ink : Theme.chipBorder)
                        }
                        .foregroundStyle(Theme.ink)
                        .dewyCard(padding: 10, highlighted: skinType == type[0])
                    }
                    .buttonStyle(.plain)
                }

                Text("מה מטריד אותך?").font(.system(size: 15, weight: .semibold)).padding(.top, 8)
                FlowLayout {
                    ForEach(allConcerns, id: \.self) { c in
                        ToggleChip(title: c, isOn: Binding(
                            get: { concerns.contains(c) },
                            set: { on in if on { concerns.insert(c) } else { concerns.remove(c) } }))
                    }
                }

                Text("תקציב לשלב").font(.system(size: 15, weight: .semibold)).padding(.top, 8)
                Slider(value: $budget, in: 100...500, step: 10).tint(Theme.ink)
                HStack {
                    Text("₪100").captionStyle()
                    Spacer()
                    Text("עד \(shekels(Int(budget)))").font(.system(size: 14, weight: .semibold)).monospacedDigit()
                    Spacer()
                    Text("₪500").captionStyle()
                }

                Toggle("בהריון או מניקה", isOn: $pregnant)
                    .tint(Theme.sageDeep)
                    .padding(.top, 8)
                if pregnant {
                    Text("נוריד מהשגרה רטינואידים מכל סוג, ונמליץ להתייעץ עם רופא/ה לפני חומרים פעילים חזקים.")
                        .font(.system(size: 12)).foregroundStyle(Theme.sageText)
                }

                Text("שאלות 3–7 (רגישות, מוצרים נוכחיים, חשיפה לשמש, כמות שלבים ויעדים) יתווספו בגרסה הבאה.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted).padding(.top, 4)

                Button("לבניית השגרה שלי") { path.append(.offer) }
                    .buttonStyle(.dewyPrimary)
                    .padding(.top, 6)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("שאלה 2 מתוך 7")
        .navigationBarTitleDisplayMode(.inline)
    }
}
