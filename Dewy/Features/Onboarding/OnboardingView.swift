import SwiftUI

/// First launch after download: welcome → create an account → first characterisation (consent, selfie,
/// questionnaire, plan) → "your account is ready" → into the app on the account page.
/// Settings > "סימולציה מחדש מיצירת חשבון" brings it back from the start.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model

    enum Stage { case welcome, account, scan, ready }
    @State private var stage: Stage = .welcome
    @State private var scanPath: [ScanStep] = []

    var body: some View {
        Group {
            switch stage {
            case .welcome:
                WelcomeScreen { withAnimation { stage = .account } }
            case .account:
                NavigationStack {
                    CreateAccountScreen(onBack: { withAnimation { stage = .welcome } }) {
                        withAnimation { stage = .scan }
                        if model.quiz.localEnvironment == nil {
                            Task { await model.refreshEnvironment() }
                        }
                    }
                }
            case .scan:
                NavigationStack(path: $scanPath) {
                    ConsentView(path: $scanPath)
                        .navigationDestination(for: ScanStep.self) { step in
                            switch step {
                            case .consent: ConsentView(path: $scanPath)
                            case .capture: CaptureView(path: $scanPath)
                            case .analysis: AnalysisView(path: $scanPath)
                            case .quiz: QuizStepView(path: $scanPath)
                            case .summary: QuizSummaryView(path: $scanPath)
                            case .offer: RoutineOfferView(onDone: { finishScan() }, onSkip: { finishScan() })
                            }
                        }
                }
            case .ready:
                AccountReadyScreen { withAnimation { model.completeOnboarding() } }
            }
        }
        .transition(.opacity)
    }

    private func finishScan() {
        withAnimation { stage = .ready }
    }
}

// MARK: - Welcome

private struct WelcomeScreen: View {
    var onStart: () -> Void
    @State private var shown = false

    var body: some View {
        ZStack {
            AuroraBackground().ignoresSafeArea()
            VStack(spacing: 20) {
                Spacer()
                GlassTile(corner: 40) {
                    DewyWordmark(size: 44, color: .white)
                        .frame(width: 132, height: 132)
                }
                Text("טיפוח קוריאני\nשנבנה סביב העור שלך")
                    .font(.dewy(22))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 10) {
                    row("person.crop.circle.badge.plus", "יוצרים חשבון בחצי דקה")
                    row("viewfinder", "סריקת פנים ושאלון קצר")
                    row("map", "מקבלים תוכנית בשלבים, שמתעדכנת עם העור")
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 20).fill(.white.opacity(0.16)))
                Spacer()
                Button("יצירת חשבון", action: onStart)
                    .buttonStyle(.dewyPrimary)
                Text("גרסת הדגמה. הנתונים נשמרים רק בטלפון.")
                    .font(.dewy(12)).foregroundStyle(.white.opacity(0.85))
            }
            .padding(24)
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 12)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.5)) { shown = true } }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.dewy(16)).frame(width: 28)
            Text(text).font(.dewy(15))
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
    }
}

// MARK: - Create account

private struct CreateAccountScreen: View {
    @Environment(AppModel.self) private var model
    var onBack: () -> Void
    var onCreated: () -> Void

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var acceptedTerms = false
    @FocusState private var focus: Field?

    private enum Field { case name, email, password }

    private var emailValid: Bool {
        let e = email.trimmingCharacters(in: .whitespaces)
        guard let at = e.firstIndex(of: "@") else { return false }
        return e[e.index(after: at)...].contains(".") && at != e.startIndex && !e.contains(" ")
    }
    private var nameValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }
    private var passwordValid: Bool { password.count >= 6 }
    private var canCreate: Bool { nameValid && emailValid && passwordValid && acceptedTerms }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                QuizTitle("יצירת חשבון", "כדי לשמור את הסריקות, התוכנית וההתקדמות שלך.")

                field("שם", systemImage: "person") {
                    TextField("איך לקרוא לך?", text: $name)
                        .textContentType(.givenName)
                        .focused($focus, equals: .name)
                        .submitLabel(.next)
                        .onSubmit { focus = .email }
                }
                field("אימייל", systemImage: "envelope", error: !email.isEmpty && !emailValid ? "כתובת אימייל לא תקינה" : nil) {
                    TextField(text: $email, prompt: Text(verbatim: "name@example.com")) { Text("אימייל") }
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .environment(\.layoutDirection, .leftToRight)
                        .focused($focus, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { focus = .password }
                }
                field("סיסמה", systemImage: "lock", error: !password.isEmpty && !passwordValid ? "לפחות 6 תווים" : nil) {
                    SecureField("לפחות 6 תווים", text: $password)
                        .textContentType(.newPassword)
                        .focused($focus, equals: .password)
                        .submitLabel(.done)
                }

                Button {
                    acceptedTerms.toggle()
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: acceptedTerms ? "checkmark.square.fill" : "square")
                            .font(.dewy(20))
                            .foregroundStyle(acceptedTerms ? Theme.iris : Theme.muted)
                        Text("אני מאשר/ת את תנאי השימוש ומדיניות הפרטיות.")
                            .font(.dewy(14))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)

                Button("יצירת חשבון והמשך לסריקה") {
                    model.createAccount(name: name, email: email)
                    password = ""
                    onCreated()
                }
                .buttonStyle(.dewyPrimary)
                .disabled(!canCreate)
                .padding(.top, 6)

                Label("גרסת הדגמה: אין עדיין שרת. החשבון נשמר רק בטלפון, והסיסמה לא נשמרת בכלל.", systemImage: "info.circle")
                    .font(.dewy(12))
                    .foregroundStyle(Theme.muted)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.porcelain)
        .navigationTitle("שלב 1 מתוך 2")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button { onBack() } label: { Image(systemName: "chevron.backward") }
                    .accessibilityLabel("חזרה")
            }
        }
        .onAppear { focus = .name }
    }

    private func field<Content: View>(_ title: String, systemImage: String, error: String? = nil,
                                      @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage).font(.dewy(13, .medium)).foregroundStyle(Theme.muted)
            content()
                .font(.dewy(16))
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(error == nil ? Theme.line : Theme.rose, lineWidth: 1))
            if let error {
                Text(error).font(.dewy(12)).foregroundStyle(Theme.rose)
            }
        }
    }
}

// MARK: - Ready

private struct AccountReadyScreen: View {
    @Environment(AppModel.self) private var model
    var onContinue: () -> Void

    var body: some View {
        let quiz = model.quiz
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.dewy(54))
                        .foregroundStyle(Theme.iris)
                    Text("החשבון של \(model.me.name) מוכן")
                        .font(Theme.display(28))
                        .multilineTextAlignment(.center)
                    Text(verbatim: model.accountEmail ?? "").captionStyle()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)

                VStack(alignment: .leading, spacing: 10) {
                    Text("מה כבר יש בחשבון").font(.dewy(15, .semibold))
                    row("drop", "סוג עור", "עור \(quiz.effectiveSkinType)\(quiz.sensitivityText.map { " · \($0)" } ?? "")")
                    if !quiz.ranking.isEmpty {
                        row("list.number", "על מה עובדים", quiz.ranking.map(\.rawValue).joined(separator: " ← "))
                    }
                    if let score = model.scans.last?.skinScore {
                        row("sparkles", "ציון עור", "\(score)")
                    }
                    row("map", "התוכנית", model.purchasedAt != nil
                        ? "שלב 1 · \(model.currentStage.name), החבילה בדרך"
                        : "\(model.stages.count) שלבים. אפשר לרכוש מלשונית הסריקה")
                }
                .dewyCard()

                Button("לחשבון שלי", action: onContinue)
                    .buttonStyle(.dewyPrimary)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
    }

    private func row(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: icon).foregroundStyle(Theme.iris).frame(width: 22)
            Text(title).font(.dewy(14)).foregroundStyle(Theme.muted)
            Spacer(minLength: 8)
            Text(value).font(.dewy(14, .medium)).multilineTextAlignment(.trailing)
        }
    }
}
