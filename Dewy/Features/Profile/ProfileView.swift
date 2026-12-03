import SwiftUI
import PhotosUI

struct ProfileView: View {
    @Environment(AppModel.self) private var model
    @State private var editing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ProfileHeader(person: model.me, isMe: true, streak: model.streak,
                                  journey: model.sharesProgress
                                    ? "אני ביום \(min(model.dayInStage, model.currentStage.plannedDays)) מתוך \(model.currentStage.plannedDays) · שלב ה\(model.currentStage.name)"
                                    : nil,
                                  // Same source as the skin profile card, so they always agree.
                                  skinTags: ["עור \(model.quiz.effectiveSkinType)", model.quiz.sensitivityText,
                                             model.quiz.ranking.first?.rawValue].compactMap { $0 },
                                  avatar: model.avatar,
                                  bio: model.profileBio,
                                  onAvatarPicked: { model.setAvatar($0) },
                                  onEdit: { editing = true })

                    SkinProfileCard()

                    ReorderCard(title: "מוצרים להזמנה חוזרת", showsWhenEmpty: true)

                    MyShelfCard()

                    ActiveLaddersCard()

                    if model.packageState == .active { NextStageGateCard() }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("ההתקדמות שלי").font(Theme.headline(19))
                        ProgressPhotos(face: Mock.me.face)
                        Text("תמונות פנים פרטיות כברירת מחדל. את בוחרת מה לפרסם.").captionStyle()
                    }

                    if !model.successes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("ההצלחות שלי").font(Theme.headline(19))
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

                    if !model.perfectWeeks.isEmpty {
                        HStack(spacing: 10) {
                            PerfectWeekBadge(size: 44)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("שבוע מושלם × \(model.perfectWeeks.count)").font(.dewy(14, .semibold))
                                Text("7 ימים ברצף, בוקר וערב").captionStyle()
                            }
                            Spacer()
                        }
                        .dewyCard(padding: 10)
                    }

                    VStack(spacing: 0) {
                        NavigationLink { RewardsView() } label: {
                            settingsRowLabel("נקודות והטבות", icon: "star", value: model.points.formatted())
                        }
                        .buttonStyle(.plain)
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
            .dewyBackground()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $editing) { EditProfileSheet() }
        }
    }

    private func settingsRow(_ title: String, icon: String, value: String?) -> some View {
        settingsRowLabel(title, icon: icon, value: value)
    }

    private func settingsRowLabel(_ title: String, icon: String, value: String?) -> some View {
        HStack(spacing: 12) {
            Group {
                switch icon {
                case "star": GlyphView(glyph: .star, size: 17, accent: true)
                case "person.2": GlyphView(glyph: .heart, size: 16, accent: true)
                default: Image(systemName: icon).font(.dewy(15)).foregroundStyle(Theme.sageText)
                }
            }
            .frame(width: 32, height: 32)
            .background(Circle().fill(Theme.sage))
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
    var streak: Int? = nil
    /// Public commitment line; defaults to the person's own.
    var journey: String? = nil
    var skinTags: [String]? = nil
    /// The person's own photo from the gallery, in place of the drawn avatar.
    var avatar: UIImage? = nil
    var bio: String? = nil
    /// Set on the person's own profile: tapping the photo opens the gallery.
    var onAvatarPicked: ((UIImage) -> Void)? = nil
    var onEdit: (() -> Void)? = nil
    @State private var following = false
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LinearGradient(colors: [Theme.stone, Theme.sage], startPoint: .leading, endPoint: .trailing)
                .frame(height: 84)
                .padding(.horizontal, -16)
            HStack(alignment: .bottom) {
                if let onAvatarPicked {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        avatarView
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "camera.fill")
                                    .font(.dewy(11))
                                    .foregroundStyle(.white)
                                    .frame(width: 26, height: 26)
                                    .background(Circle().fill(Theme.iris))
                                    .overlay(Circle().stroke(.white, lineWidth: 2))
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("שינוי תמונת הפרופיל")
                    .onChange(of: pickerItem) { _, item in
                        guard let item else { return }
                        Task {
                            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                                onAvatarPicked(image)
                            }
                            pickerItem = nil
                        }
                    }
                } else {
                    avatarView
                }
                Spacer()
                if isMe {
                    Button("עריכה") { onEdit?() }
                        .buttonStyle(.dewySecondary)
                        .frame(width: 100)
                } else {
                    Button(following ? "במעקב" : "עקבו") { following.toggle() }
                        .buttonStyle(.dewyPrimary)
                        .frame(width: 110)
                }
            }
            .padding(.top, -42)
            Text(person.name).font(Theme.display(24))
            Text(verbatim: "@\(person.handle)").captionStyle()
            if let bio, isMe {
                Text(bio).font(.dewy(14)).foregroundStyle(Theme.ink)
            }
            if let line = isMe ? journey : person.journey {
                Label(line, systemImage: "flag.checkered")
                    .font(.dewy(13, .medium))
                    .foregroundStyle(Theme.sageText)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(Theme.sage))
            }
            HStack(spacing: 18) {
                stat(person.followers.formatted(), "עוקבים")
                stat("\(person.following)", "במעקב")
                stat("\(streak ?? person.streak)", "ימי רצף")
            }
            FlowLayout {
                ForEach(skinTags ?? person.skin, id: \.self) { Chip(title: $0) }
            }
        }
    }

    @ViewBuilder
    private var avatarView: some View {
        if let avatar, isMe {
            Image(uiImage: avatar)
                .resizable()
                .scaledToFill()
                .frame(width: 72, height: 72)
                .clipShape(Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
        } else {
            FaceAvatar(index: person.face, size: 72, ring: true)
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
                            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.surface))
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
                Text("ההתקדמות של \(person.name)").font(Theme.headline(19))
                ProgressPhotos(face: person.face)
                Text("השגרה של \(person.name)").font(Theme.headline(19))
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
        .dewyBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmReset = false
    @State private var confirmSimulation = false
    @State private var language = "עברית"

    private func time(_ hour: KeyPath<ReminderSettings, Int>, _ minute: KeyPath<ReminderSettings, Int>,
                      set: @escaping (inout ReminderSettings, Int, Int) -> Void) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: model.reminders[keyPath: hour], minute: model.reminders[keyPath: minute], second: 0, of: .now) ?? .now
            },
            set: { date in
                var r = model.reminders
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                set(&r, c.hour ?? 8, c.minute ?? 0)
                model.updateReminders(r)
            })
    }

    private func toggle(_ path: WritableKeyPath<ReminderSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { model.reminders[keyPath: path] },
            set: { on in
                var r = model.reminders
                r[keyPath: path] = on
                model.updateReminders(r)
                if on && !r.allowed { Task { await model.enableReminders() } }
            })
    }

    var body: some View {
        Form {
            Section("שפה") {
                Picker("שפה", selection: $language) {
                    Text("עברית").tag("עברית")
                    Text("English").tag("English")
                }
            }
            Section {
                Toggle("שגרת בוקר", isOn: toggle(\.morningOn))
                if model.reminders.morningOn {
                    DatePicker("שעה", selection: time(\.morningHour, \.morningMinute) { r, h, m in r.morningHour = h; r.morningMinute = m },
                               displayedComponents: .hourAndMinute)
                }
                Toggle("שגרת ערב", isOn: toggle(\.eveningOn))
                if model.reminders.eveningOn {
                    DatePicker("שעה", selection: time(\.eveningHour, \.eveningMinute) { r, h, m in r.eveningHour = h; r.eveningMinute = m },
                               displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("תזכורות")
            } footer: {
                if model.reminders.asked && !model.reminders.allowed {
                    Text("ההתראות כבויות בהגדרות של הטלפון. אפשר להפעיל אותן בהגדרות > Dewy > עדכונים.")
                }
            }
            Section {
                Picker("מצב לילה", selection: Binding(get: { model.nightMode }, set: { model.setNightMode($0) })) {
                    ForEach(NightMode.allCases) { Text($0.title).tag($0) }
                }
            } header: {
                Text("מראה")
            } footer: {
                Text("באוטומטי האפליקציה עוברת למראה לילה כהה בשעות הערב (19:00 עד 05:00) וכשפותחים את שגרת הערב.")
            }
            Section("פרופיל ציבורי") {
                Toggle("להציג \"אני ביום X מתוך Y\"", isOn: Binding(
                    get: { model.sharesProgress },
                    set: { model.sharesProgress = $0; model.save() }))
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
                Button("סימולציה מחדש מיצירת חשבון") { confirmSimulation = true }
            } header: {
                Text("סימולציה")
            } footer: {
                Text("מוחק הכול ומתחיל מהמסך הראשון: יצירת חשבון, סריקה ושאלון, כמו משתמשת חדשה.")
            }
            Section {
                Button("התחלה מחדש עם נתוני הדגמה", role: .destructive) { confirmReset = true }
                Text("גרסה 0.1 · נתוני הדגמה").captionStyle()
            }
        }
        .alert("להתחיל מחדש?", isPresented: $confirmReset) {
            Button("להתחיל מחדש", role: .destructive) { model.resetDemo() }
            Button("ביטול", role: .cancel) {}
        } message: {
            Text("התשובות, הסריקה והסל יימחקו ונחזור לנתוני ההדגמה.")
        }
        .alert("להתחיל סימולציה מחדש?", isPresented: $confirmSimulation) {
            Button("להתחיל מיצירת חשבון") { withAnimation { model.restartSimulation() } }
            Button("ביטול", role: .cancel) {}
        } message: {
            Text("החשבון, התשובות, הסריקות והסל יימחקו, והאפליקציה תיפתח ממסך יצירת החשבון.")
        }
        .tint(Theme.sageDeep)
        .navigationTitle("הגדרות")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

/// Basic profile editing: photo, name, username, a short line about yourself, and the public progress line.
struct EditProfileSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var handle = ""
    @State private var bio = ""
    @State private var sharesProgress = true
    @State private var newAvatar: UIImage?
    @State private var removeAvatar = false
    @State private var pickerItem: PhotosPickerItem?

    private var shownAvatar: UIImage? { newAvatar ?? (removeAvatar ? nil : model.avatar) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 10) {
                        Group {
                            if let shownAvatar {
                                Image(uiImage: shownAvatar).resizable().scaledToFill()
                            } else {
                                FaceAvatar(index: model.me.face, size: 88)
                            }
                        }
                        .frame(width: 88, height: 88)
                        .clipShape(Circle())
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Text(shownAvatar == nil ? "בחירת תמונה מהגלריה" : "החלפת התמונה").font(.dewy(14, .medium))
                        }
                        if shownAvatar != nil {
                            Button("הסרת התמונה", role: .destructive) {
                                newAvatar = nil
                                removeAvatar = true
                            }
                            .font(.dewy(13))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderless)
                }

                Section("פרטים") {
                    TextField("שם", text: $name)
                    HStack(spacing: 2) {
                        TextField("שם משתמש", text: $handle)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .environment(\.layoutDirection, .leftToRight)
                        Text(verbatim: "@").foregroundStyle(Theme.muted)
                    }
                    TextField("כמה מילים עלייך (לא חובה)", text: $bio, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Toggle("להציג \"אני ביום X מתוך Y\"", isOn: $sharesProgress)
                } header: {
                    Text("פרופיל ציבורי")
                } footer: {
                    Text("תמונות הפנים מהסריקות לא מוצגות בפרופיל.")
                }
            }
            .tint(Theme.sageDeep)
            .navigationTitle("עריכת פרופיל")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("ביטול") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה") {
                        model.updateProfile(name: name, handle: handle, bio: bio, avatar: newAvatar,
                                            removeAvatar: removeAvatar, sharesProgress: sharesProgress)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                name = model.me.name
                handle = model.me.handle
                bio = model.profileBio ?? ""
                sharesProgress = model.sharesProgress
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                        newAvatar = image
                        removeAvatar = false
                    }
                    pickerItem = nil
                }
            }
        }
    }
}
