import SwiftUI

struct ProfileView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ProfileHeader(person: Mock.me, isMe: true)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("ההתקדמות שלי").font(.dewy(15, .semibold))
                        ProgressPhotos(face: Mock.me.face)
                        Text("תמונות פנים פרטיות כברירת מחדל. את בוחרת מה לפרסם.").captionStyle()
                    }

                    if !model.successes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("ההצלחות שלי").font(.dewy(15, .semibold))
                            ForEach(model.successes) { s in
                                HStack {
                                    Text(s.improvements.joined(separator: ", ")).font(.dewy(15))
                                    Spacer()
                                    StarsView(rating: s.stars, size: 9)
                                }
                                .dewyCard(padding: 10)
                            }
                        }
                    }

                    VStack(spacing: 0) {
                        settingsRow("נקודות והטבות", icon: "star", value: model.points.formatted())
                        Divider()
                        settingsRow("חשבון משפחתי", icon: "person.2", value: "הוספת ילד או נער/ה")
                        Divider()
                        NavigationLink { SettingsView() } label: {
                            settingsRowLabel("הגדרות", icon: "gearshape", value: nil)
                        }
                        .buttonStyle(.plain)
                    }
                    .dewyCard(padding: 0)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Theme.porcelain)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func settingsRow(_ title: String, icon: String, value: String?) -> some View {
        settingsRowLabel(title, icon: icon, value: value)
    }

    private func settingsRowLabel(_ title: String, icon: String, value: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).frame(width: 22).foregroundStyle(Theme.muted)
            Text(title)
            Spacer()
            if let value { Text(value).captionStyle() }
            Image(systemName: "chevron.forward").font(.dewy(12)).foregroundStyle(Theme.faint)
        }
        .padding(14)
        .foregroundStyle(Theme.ink)
        .contentShape(Rectangle())
    }
}

struct ProfileHeader: View {
    let person: Person
    var isMe = false
    @State private var following = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LinearGradient(colors: [Theme.stone, Theme.sage], startPoint: .leading, endPoint: .trailing)
                .frame(height: 84)
                .padding(.horizontal, -16)
            HStack(alignment: .bottom) {
                FaceAvatar(index: person.face, size: 72, ring: true)
                Spacer()
                if isMe {
                    Button("עריכה") {}
                        .buttonStyle(.dewySecondary)
                        .frame(width: 100)
                } else {
                    Button(following ? "במעקב" : "עקבו") { following.toggle() }
                        .buttonStyle(.dewyPrimary)
                        .frame(width: 110)
                }
            }
            .padding(.top, -42)
            Text(person.name).font(.dewy(20, .semibold))
            Text(verbatim: "@\(person.handle)").captionStyle()
            HStack(spacing: 18) {
                stat(person.followers.formatted(), "עוקבים")
                stat("\(person.following)", "במעקב")
                stat("\(person.streak)", "ימי רצף")
            }
            FlowLayout {
                ForEach(person.skin, id: \.self) { Chip(title: $0) }
            }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(value).font(.dewy(16, .semibold)).monospacedDigit()
            Text(label).captionStyle()
        }
    }
}

struct ProgressPhotos: View {
    let face: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(["יום 1", "יום 14", "יום 30"], id: \.self) { day in
                FacePhoto(index: face, redness: day == "יום 1")
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .bottomTrailing) {
                        Text(day).font(.dewy(10))
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(RoundedRectangle(cornerRadius: 8).fill(.white))
                            .padding(4)
                    }
            }
        }
    }
}

struct PublicProfileView: View {
    let person: Person

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ProfileHeader(person: person)
                Text("ההתקדמות של \(person.name)").font(.dewy(15, .semibold))
                ProgressPhotos(face: person.face)
                Text("השגרה של \(person.name)").font(.dewy(15, .semibold))
                HStack {
                    HStack(spacing: -6) {
                        ForEach(Mock.evening.prefix(4)) { step in
                            Circle().fill(step.product.tint)
                                .frame(width: 34, height: 34)
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                                .overlay(BottleView(shape: step.product.shape, color: .white, height: 18))
                        }
                    }
                    Text("ערב · \(shekels(246))").captionStyle()
                    Spacer()
                    Text("העתקה").font(.dewy(14, .bold))
                }
                .dewyCard()
                Text("\"העתקה\" מריצה את השגרה דרך כללי הבטיחות וההתאמה שלך לפני שהיא מוצעת לך.")
                    .captionStyle()
            }
            .padding(.horizontal, 16)
        }
        .background(Theme.porcelain)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmReset = false
    @State private var amReminder = true
    @State private var pmReminder = true
    @State private var language = "עברית"

    var body: some View {
        Form {
            Section("שפה") {
                Picker("שפה", selection: $language) {
                    Text("עברית").tag("עברית")
                    Text("English").tag("English")
                }
            }
            Section("תזכורות") {
                Toggle("שגרת בוקר", isOn: $amReminder)
                Toggle("שגרת ערב", isOn: $pmReminder)
            }
            Section("פרטיות") {
                Text("ייצוא הנתונים שלי")
                Text("מחיקת חשבון וכל התמונות").foregroundStyle(Theme.rose)
            }
            Section("הצהרה") {
                Text("האפליקציה נותנת הכוונה קוסמטית בלבד. היא אינה מכשיר רפואי ואינה מאבחנת, מטפלת או מונעת מחלה. ניתוח AI עלול להיות לא מדויק. במקרה של הריון, הנקה, מצב עור מאובחן או תגובה חזקה, יש לפנות לרופא/ה או לרוקח/ת.")
                    .font(.dewy(13))
                    .foregroundStyle(Theme.muted)
            }
            Section {
                Button("התחלה מחדש עם נתוני הדגמה", role: .destructive) { confirmReset = true }
                Text("גרסה 0.1 · נתוני הדגמה").captionStyle()
            }
        }
        .confirmationDialog("למחוק את התשובות, הסריקה והסל ולחזור לנתוני ההדגמה?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("להתחיל מחדש", role: .destructive) { model.resetDemo() }
            Button("ביטול", role: .cancel) {}
        }
        .tint(Theme.sageDeep)
        .navigationTitle("הגדרות")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}
