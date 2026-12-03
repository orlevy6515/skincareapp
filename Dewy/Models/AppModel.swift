import SwiftUI
import Observation

/// All app state for the mock version. Later this talks to the backend.
@Observable
final class AppModel {
    var selectedTab: AppTab = .home

    // Program and current stage
    var stages: [Stage] = Mock.stages
    var currentStageIndex = 2            // stage 3, "הבהרה"
    var dayInStage = 18
    var packageState: PackageState = .active
    var packageArrivedOn = "15.11"
    var purchasedAt: Date?

    // Today's routine
    var morning: [RoutineStep] = Mock.morning
    var evening: [RoutineStep] = Mock.evening
    var daypart: Daypart = Daypart.now()
    var nightMode: NightMode = .auto
    /// Products the person already owns: in the routine, or waiting on her shelf.
    var shelf: [ShelfItem] = []
    /// Bumped when every step of today is ticked, to play the confetti.
    var dayCompletedCelebration = 0
    var doneSteps: Set<String> = ["m1", "m2"]

    // Rewards
    var points = 1_390

    // Shop
    var cart: [CartLine] = [
        CartLine(product: Mock.seaweedMask, quantity: 2),
        CartLine(product: Mock.niacinamide, quantity: 1),
    ]

    // Scan
    var quiz = QuizAnswers()
    var hasConsented = false
    var hasScanned = false
    var quizIndex = 0

    // Account: created on first launch. Demo only: kept on the phone, no server, the password is never stored.
    var hasAccount = false
    /// Changes on every new account, so the app's screens start fresh (no navigation left open).
    var sessionID = UUID()
    var accountEmail: String?

    func createAccount(name: String, email: String) {
        profileName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        accountEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let local = accountEmail?.split(separator: "@").first.map(String.init) ?? ""
        if !local.isEmpty { profileHandle = local.lowercased() }
        save()
    }

    /// End of the first-launch flow: into the app, on the account page.
    func completeOnboarding() {
        hasAccount = true
        sessionID = UUID()
        selectedTab = .profile
        markProfileUpdated(by: "סריקה ושאלון")
        save()
    }

    /// For testing: wipe everything and start again from account creation.
    func restartSimulation() {
        resetDemo()
        hasAccount = false
        accountEmail = nil
        save()
    }

    // Profile (edited by the person; the demo name until then)
    var profileName: String?
    var profileHandle: String?
    var profileBio: String?
    var avatar: UIImage? = AvatarStore.load()

    /// The person as shown on their own profile.
    var me: Person {
        let p = Mock.me
        return Person(id: p.id, name: profileName ?? p.name, handle: profileHandle ?? p.handle, face: p.face, skin: p.skin,
                      followers: p.followers, following: p.following, streak: p.streak, isCreator: p.isCreator, journey: p.journey)
    }

    func updateProfile(name: String, handle: String, bio: String, avatar newAvatar: UIImage?, removeAvatar: Bool, sharesProgress shares: Bool) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !n.isEmpty { profileName = n }
        let h = handle.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "@", with: "").replacingOccurrences(of: " ", with: ".").lowercased()
        if !h.isEmpty { profileHandle = h }
        let b = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        profileBio = b.isEmpty ? nil : b
        if let newAvatar { avatar = AvatarStore.save(newAvatar) }
        else if removeAvatar { AvatarStore.delete(); avatar = nil }
        sharesProgress = shares
        save()
    }

    func setAvatar(_ image: UIImage) {
        avatar = AvatarStore.save(image)
    }

    // Successes
    var successes: [SuccessEntry] = []

    // Journey: daily log, readiness, streaks, reminders, dose ladders
    var dayLog: [String: DayLog] = Mock.demoLog(days: 40)
    var irritations: [IrritationReport] = []
    var checkIns: [StageCheckIn] = []
    var reminders = ReminderSettings()
    var lastActiveAt: Date = .now
    var lastOpenedDay = DayKey.key()
    var perfectWeeks: [String] = []
    var pointsAwarded: Set<String> = []
    var sharesProgress = true
    var disliked: Set<String> = []
    var ladders: [ActiveFamily: ActiveProgress] = Mock.demoLadders
    /// "Not now" on a level-up nudge: hidden until this date, and how many times it was put off.
    var levelUpSnoozed: [ActiveFamily: Date] = [:]
    var levelUpPostponed: [ActiveFamily: Int] = [:]
    /// When the skin profile last changed, and from where (the scan, a re-fit questionnaire).
    var profileUpdatedAt: Date?
    var profileUpdatedBy: String?
    /// Face scan numbers over time: the first scan, then one at the end of each stage.
    var scans: [ScanRecord] = Mock.demoScans
    /// The routine of every finished stage, by stage id, for the map.
    var stageRoutines: [Int: StageRoutine] = Mock.demoStageRoutines
    /// When each product in use was opened, for the reorder estimate.
    var supplyStart: [String: Date] = Mock.demoSupplyStart
    /// Products in the package that is on its way; they start counting when it arrives.
    var pendingPackage: Set<String> = []
    /// Set once when points expired after a long break, shown on Home.
    var expiredPoints: Int?
    /// A moment to celebrate on Home (a perfect week).
    var celebratePerfectWeek = false

    @ObservationIgnored let locationService = LocationService()

    init() {
        guard let s = StateStore.load() else { return }
        stages = s.stages
        currentStageIndex = min(s.currentStageIndex, max(0, s.stages.count - 1))
        dayInStage = s.dayInStage
        packageState = s.packageState
        packageArrivedOn = s.packageArrivedOn
        purchasedAt = s.purchasedAt
        morning = s.morning
        evening = s.evening
        doneSteps = s.doneSteps
        points = s.points
        cart = s.cart
        hasConsented = s.hasConsented
        hasScanned = s.hasScanned
        quizIndex = s.quizIndex
        quiz.restore(s.quiz)
        dayLog = s.dayLog ?? dayLog
        irritations = s.irritations ?? []
        checkIns = s.checkIns ?? []
        reminders = s.reminders ?? ReminderSettings()
        lastActiveAt = s.lastActiveAt ?? .now
        lastOpenedDay = s.lastOpenedDay ?? DayKey.key()
        perfectWeeks = s.perfectWeeks ?? []
        pointsAwarded = s.pointsAwarded ?? []
        sharesProgress = s.sharesProgress ?? true
        disliked = s.disliked ?? []
        ladders = s.ladders ?? ladders
        supplyStart = s.supplyStart ?? supplyStart
        pendingPackage = s.pendingPackage ?? []
        profileUpdatedAt = s.profileUpdatedAt
        profileUpdatedBy = s.profileUpdatedBy
        scans = s.scans ?? scans
        stageRoutines = s.stageRoutines ?? stageRoutines
        levelUpSnoozed = s.levelUpSnoozed ?? [:]
        levelUpPostponed = s.levelUpPostponed ?? [:]
        profileName = s.profileName
        profileHandle = s.profileHandle
        profileBio = s.profileBio
        hasAccount = s.hasAccount ?? false
        accountEmail = s.accountEmail
        nightMode = s.nightMode ?? .auto
        shelf = s.shelf ?? []
        rollover()
    }

    // MARK: Saving

    func save() {
        StateStore.save(SavedState(
            stages: stages, currentStageIndex: currentStageIndex, dayInStage: dayInStage,
            packageState: packageState, packageArrivedOn: packageArrivedOn, purchasedAt: purchasedAt,
            morning: morning, evening: evening, doneSteps: doneSteps, points: points, cart: cart,
            hasConsented: hasConsented, hasScanned: hasScanned, quizIndex: quizIndex, quiz: quiz.snapshot,
            dayLog: dayLog, irritations: irritations, checkIns: checkIns, reminders: reminders,
            lastActiveAt: lastActiveAt, lastOpenedDay: lastOpenedDay, perfectWeeks: perfectWeeks,
            pointsAwarded: pointsAwarded, sharesProgress: sharesProgress, disliked: disliked, ladders: ladders,
            supplyStart: supplyStart, pendingPackage: pendingPackage,
            profileUpdatedAt: profileUpdatedAt, profileUpdatedBy: profileUpdatedBy, scans: scans,
            stageRoutines: stageRoutines, levelUpSnoozed: levelUpSnoozed, levelUpPostponed: levelUpPostponed,
            profileName: profileName, profileHandle: profileHandle, profileBio: profileBio,
            hasAccount: hasAccount, accountEmail: accountEmail, nightMode: nightMode, shelf: shelf))
    }

    /// Back to the demo data, for testing from scratch.
    func resetDemo() {
        StateStore.clear()
        stages = Mock.stages
        currentStageIndex = 2
        dayInStage = 18
        packageState = .active
        packageArrivedOn = "15.11"
        purchasedAt = nil
        morning = Mock.morning
        evening = Mock.evening
        doneSteps = []
        points = 1_390
        cart = []
        hasConsented = false
        hasScanned = false
        quizIndex = 0
        quiz = QuizAnswers()
        dayLog = Mock.demoLog(days: 40)
        irritations = []
        checkIns = []
        lastActiveAt = .now
        lastOpenedDay = DayKey.key()
        perfectWeeks = []
        pointsAwarded = []
        disliked = []
        ladders = Mock.demoLadders
        supplyStart = Mock.demoSupplyStart
        pendingPackage = []
        profileUpdatedAt = nil
        profileUpdatedBy = nil
        scans = Mock.demoScans
        stageRoutines = Mock.demoStageRoutines
        levelUpSnoozed = [:]
        levelUpPostponed = [:]
        profileName = nil
        profileHandle = nil
        profileBio = nil
        AvatarStore.delete()
        avatar = nil
        shelf = []
        expiredPoints = nil
        selectedTab = .home
    }

    /// Weather and air quality where the person is. Asks for location permission once (the system prompt);
    /// without it the recommender quietly uses typical Israeli values.
    func refreshEnvironment() async {
        if let env = await locationService.fetch() {
            quiz.localEnvironment = env
            quiz.city = env.city
            save()
        }
    }

    // MARK: Derived

    var currentStage: Stage { stages[currentStageIndex] }
    var nextStage: Stage? { currentStageIndex + 1 < stages.count ? stages[currentStageIndex + 1] : nil }
    var daysLeft: Int { max(0, currentStage.plannedDays - dayInStage) }
    var cartCount: Int { cart.reduce(0) { $0 + $1.quantity } }
    var cartTotal: Int { cart.reduce(0) { $0 + $1.product.price * $1.quantity } }

    /// Whether the app shows its dark night mood at this moment.
    func isNight(at date: Date) -> Bool {
        switch nightMode {
        case .always: true
        case .off: false
        case .auto: NightMode.isEveningHours(date) || (hasAccount && selectedTab == .routine && daypart == .evening)
        }
    }

    func setNightMode(_ mode: NightMode) {
        nightMode = mode
        save()
    }

    // MARK: My shelf

    /// Adds a product she owns: into the routine when it fits now, otherwise onto the shelf.
    @discardableResult
    func addToShelf(_ item: ShelfItem, use verdict: ShelfAdvisor.Verdict) -> ShelfItem {
        var item = item
        item.note = verdict.detail
        switch verdict.action {
        case .shelve(let stageID):
            item.placement = .onShelf
            item.targetStageID = stageID
        case .replace, .add:
            apply(verdict.action, to: &item)
        }
        shelf.removeAll { $0.id == item.id }
        shelf.insert(item, at: 0)
        markProfileUpdated(by: "המדף שלי")
        save()
        return item
    }

    private func apply(_ action: ShelfAdvisor.Verdict.Action, to item: inout ShelfItem) {
        let product = item.product
        switch action {
        case .replace(let stepIDs):
            for id in stepIDs {
                if let i = morning.firstIndex(where: { $0.id == id }) {
                    item.replaced[id] = morning[i].product
                    morning[i].product = product
                }
                if let i = evening.firstIndex(where: { $0.id == id }) {
                    item.replaced[id] = evening[i].product
                    evening[i].product = product
                }
            }
        case .add(let part):
            let step = RoutineStep(id: "own-\(item.id)-\(part == .morning ? "m" : "e")", slot: item.kind.slot,
                                   product: product, amount: item.kind.amount, reason: "מהמדף שלך")
            var steps = part == .morning ? morning : evening
            // Before the moisturiser and sunscreen, after cleansing and toning.
            let at = steps.firstIndex { $0.slot == "קרם" || $0.slot == "SPF" } ?? steps.count
            steps.insert(step, at: item.kind == .spf ? steps.count : at)
            if part == .morning { morning = steps } else { evening = steps }
            item.addedSteps.append(step.id)
        case .shelve:
            return
        }
        item.placement = .inRoutine
        item.targetStageID = nil
        syncLadders()
    }

    /// Takes her product out of the routine (the replaced products come back) and keeps it on the shelf.
    func moveToShelf(_ item: ShelfItem) {
        guard var item = shelf.first(where: { $0.id == item.id }) else { return }
        for (stepID, original) in item.replaced {
            if let i = morning.firstIndex(where: { $0.id == stepID }) { morning[i].product = original }
            if let i = evening.firstIndex(where: { $0.id == stepID }) { evening[i].product = original }
        }
        morning.removeAll { item.addedSteps.contains($0.id) }
        evening.removeAll { item.addedSteps.contains($0.id) }
        doneSteps.subtract(item.addedSteps)
        item.replaced = [:]
        item.addedSteps = []
        item.placement = .onShelf
        item.note = "הוצאת אותו מהשגרה. הוא מחכה במדף שלך."
        if let i = shelf.firstIndex(where: { $0.id == item.id }) { shelf[i] = item }
        // Keep the stage it suits, so we can suggest it again when that stage comes.
        if case .shelve(let stageID) = ShelfAdvisor.verdict(for: item, model: self).action, stageID != nil {
            if let i = shelf.firstIndex(where: { $0.id == item.id }) {
                shelf[i].targetStageID = stageID
                shelf[i].suggestionDismissed = stageID == currentStage.id
            }
        }
        save()
    }

    /// The shelf product behind a routine step, when the step uses her own product.
    func ownItem(for step: RoutineStep) -> ShelfItem? {
        shelf.first { $0.placement == .inRoutine && ($0.replaced.keys.contains(step.id) || $0.addedSteps.contains(step.id)) }
    }

    /// Puts a shelf product into today's routine, as the advisor suggests now.
    func useFromShelf(_ item: ShelfItem) {
        let verdict = ShelfAdvisor.verdict(for: item, model: self)
        var item = item
        item.suggestionDismissed = false
        if verdict.fitsNow {
            item.note = verdict.detail
            apply(verdict.action, to: &item)
        } else {
            // Not a fit by the rules, but it is her choice: add it where it would go.
            let part = item.actives.compactMap(\.part).first ?? (item.kind == .spf ? .morning : .evening)
            item.note = "הוספת אותו לשגרה בעצמך. אם העור מגיב, אפשר להוציא אותו בהקשה."
            apply(.add(part), to: &item)
        }
        if let i = shelf.firstIndex(where: { $0.id == item.id }) { shelf[i] = item }
        save()
    }

    func removeFromShelf(_ item: ShelfItem) {
        if item.placement == .inRoutine { moveToShelf(item) }
        shelf.removeAll { $0.id == item.id }
        save()
    }

    func dismissShelfSuggestion(_ item: ShelfItem) {
        if let i = shelf.firstIndex(where: { $0.id == item.id }) { shelf[i].suggestionDismissed = true }
        save()
    }

    /// Shelf products whose time has come: the current stage is the one we kept them for.
    var shelfSuggestions: [ShelfItem] {
        shelf.filter { $0.placement == .onShelf && !$0.suggestionDismissed && $0.targetStageID == currentStage.id }
    }

    /// A new stage brings a new routine: her products go back to the shelf and are suggested again for this stage.
    private func returnOwnProductsToShelf() {
        for i in shelf.indices where shelf[i].placement == .inRoutine {
            shelf[i].placement = .onShelf
            shelf[i].replaced = [:]
            shelf[i].addedSteps = []
            shelf[i].targetStageID = currentStage.id
            shelf[i].suggestionDismissed = false
            shelf[i].note = "השלב התחלף. נבדוק אם הוא עדיין מתאים לשגרה החדשה."
        }
    }

    func steps(for part: Daypart) -> [RoutineStep] {
        part == .morning ? morning : evening
    }

    func doneCount(for part: Daypart) -> Int {
        steps(for: part).filter { doneSteps.contains($0.id) }.count
    }

    // MARK: Actions

    func toggleStep(_ step: RoutineStep) {
        rollover()
        let wasFull = dayLog[DayKey.key()]?.isFull ?? false
        if doneSteps.contains(step.id) { doneSteps.remove(step.id) } else { doneSteps.insert(step.id) }
        updateTodayLog()
        if !wasFull && dayLog[DayKey.key()]?.isFull == true { dayCompletedCelebration += 1 }
        markActive()
        save()
    }

    // MARK: Days, streaks and points

    /// A new day: the stage day counter moves on and today's ticks start empty. Long breaks expire points.
    func rollover(now: Date = .now) {
        let today = DayKey.key(now)
        if today != lastOpenedDay {
            let elapsed = max(0, DayKey.daysBetween(DayKey.date(lastOpenedDay) ?? now, now))
            if packageState == .active { dayInStage += elapsed }
            doneSteps = []
            lastOpenedDay = today
            daypart = Daypart.now(now)
        }
        if points > 0 && DayKey.daysBetween(lastActiveAt, now) >= Rewards.pointsExpireAfterDays {
            expiredPoints = points
            points = 0
        }
        scheduleLadderReminder()
        save()
    }

    private func markActive() {
        lastActiveAt = .now
        ReminderScheduler.schedulePointsWarning(points: points, lastActive: lastActiveAt)
        if let first = nextToRunOut { ReminderScheduler.scheduleReorder(first) }
    }

    // MARK: Reorder

    /// How much is left of a product in today's routine, at the person's real pace.
    func supply(for p: Product) -> Supply? {
        guard let volume = Supply.volume(p) else { return nil }
        let inMorning = morning.contains { $0.product.id == p.id }
        let inEvening = evening.contains { $0.product.id == p.id }
        guard inMorning || inEvening else { return nil }
        let level = ActiveFamily.of(p).map { ladders[$0.family]?.level ?? 1 }
        let perWeek = Supply.usesPerWeek(p, inMorning: inMorning, inEvening: inEvening, level: level)
        let start = supplyStart[p.id] ?? Calendar.current.date(byAdding: .day, value: -max(0, dayInStage - 1), to: .now) ?? .now
        let days = max(0, DayKey.daysBetween(start, .now))

        // Uses so far follow the days the routine was really done.
        var done = 0.0
        for d in 0..<min(days, 365) {
            guard let log = dayLog[DayKey.key(daysBefore: d + 1)] else { continue }
            done += inMorning && inEvening ? log.share : (inMorning ? (log.morning ? 1 : 0) : (log.evening ? 1 : 0))
        }
        let pace = days > 0 ? max(0.5, done / Double(days)) : 1
        let perDay = perWeek / 7 * Supply.perUse(p) * pace
        let used = perDay * Double(days)
        let remaining = max(0, volume - used)
        return Supply(product: p, daysLeft: Int(remaining / max(perDay, 0.01)), percentLeft: remaining / volume)
    }

    /// Products running low, soonest first. Nothing counts while a package is on its way.
    var reorderList: [Supply] {
        guard packageState == .active else { return [] }
        var seen = Set<String>()
        return (morning + evening).map(\.product).filter { seen.insert($0.id).inserted }
            .compactMap { supply(for: $0) }.filter(\.shouldReorder).sorted { $0.daysLeft < $1.daysLeft }
    }

    var nextToRunOut: Supply? {
        guard packageState == .active else { return nil }
        var seen = Set<String>()
        return (morning + evening).map(\.product).filter { seen.insert($0.id).inserted }
            .compactMap { supply(for: $0) }.min { $0.daysLeft < $1.daysLeft }
    }

    private func updateTodayLog() {
        let key = DayKey.key()
        var log = dayLog[key] ?? DayLog()
        log.morning = !morning.isEmpty && morning.allSatisfy { doneSteps.contains($0.id) }
        log.evening = !evening.isEmpty && evening.allSatisfy { doneSteps.contains($0.id) }
        dayLog[key] = log
        // Points once per routine per day, so unticking and ticking again earns nothing.
        for (done, part) in [(log.morning, "am"), (log.evening, "pm")] where done {
            if pointsAwarded.insert("\(key)-\(part)").inserted { points += Rewards.pointsPerRoutine }
        }
        if log.isFull { checkPerfectWeek() }
    }

    private func checkPerfectWeek() {
        let week = (0..<7).map { DayKey.key(daysBefore: $0) }
        guard week.allSatisfy({ dayLog[$0]?.isFull == true }) else { return }
        if let last = perfectWeeks.last, let date = DayKey.date(last), DayKey.daysBetween(date, .now) < 7 { return }
        perfectWeeks.append(DayKey.key())
        points += Rewards.pointsPerfectWeek
        celebratePerfectWeek = true
    }

    /// Days in a row with at least one routine done. Today counts once something is ticked.
    var streak: Int {
        var day = dayLog[DayKey.key()]?.isAny == true ? 0 : 1
        var count = 0
        while dayLog[DayKey.key(daysBefore: day)]?.isAny == true {
            count += 1
            day += 1
        }
        return count
    }

    /// The last seven days, oldest first.
    var lastWeek: [WeekDay] {
        (0..<7).reversed().map { d in
            let key = DayKey.key(daysBefore: d)
            return WeekDay(key: key, log: dayLog[key])
        }
    }

    var daysSinceActive: Int { DayKey.daysBetween(lastActiveAt, .now) }

    // MARK: Readiness for the next stage

    var readiness: Readiness {
        let past = max(0, dayInStage - 1)
        var shares = (1...max(1, past)).prefix(past).map { dayLog[DayKey.key(daysBefore: $0)]?.share ?? 0 }
        if let today = dayLog[DayKey.key()], today.isAny { shares.append(today.share) }
        let adherence = shares.isEmpty ? 1 : shares.reduce(0, +) / Double(shares.count)
        let stageStart = Calendar.current.date(byAdding: .day, value: -past, to: Calendar.current.startOfDay(for: .now)) ?? .now
        let strong = irritations.filter { $0.level >= 2 && $0.date >= stageStart }.last
        return Readiness(dayInStage: dayInStage, plannedDays: currentStage.plannedDays, adherence: adherence,
                         daysSinceStrongReaction: strong.map { DayKey.daysBetween($0.date, .now) })
    }

    func extendStage(days: Int = 7) {
        stages[currentStageIndex].extraDays = (stages[currentStageIndex].extraDays ?? 0) + days
        save()
    }

    func reportIrritation(level: Int) {
        irritations.append(IrritationReport(date: .now, level: level))
        // A strong reaction steps every active down a level; a moderate one restarts the calm weeks.
        for family in Array(ladders.keys) {
            if level >= 2 {
                ladders[family]?.record(ToleranceCheck(date: .now, redness: 2, peeling: 0, stinging: 0))
            } else if level == 1 {
                ladders[family]?.calmWeeks = 0
            }
        }
        markActive()
        save()
    }

    func recordCheckIn(_ checkIn: StageCheckIn) {
        checkIns.removeAll { $0.stageID == checkIn.stageID }
        checkIns.append(checkIn)
        save()
    }

    /// Between stages: the answers update the skin profile, and the next stage can change focus.
    func applyRefit(_ checkIn: StageCheckIn, feel: String, reaction: String, nextFocus: ConcernGroup?, lifeChange: String) {
        recordCheckIn(checkIn)
        if !feel.isEmpty { quiz.feelAfterCleansing = feel }
        if !reaction.isEmpty { quiz.reactionToActives = reaction }
        switch lifeChange {
        case "בהריון", "מניקה", "מנסה להיכנס להריון": quiz.pregnancy = lifeChange
        case "כבר לא בהריון ולא מניקה": quiz.pregnancy = "לא"
        default: break
        }
        let i = currentStageIndex + 1
        if let focus = nextFocus, !doneFocus.contains(focus), stages.indices.contains(i), stages[i].focus != focus, stages[i].name != "תחזוקה" {
            if let j = stages.indices.first(where: { $0 > i && stages[$0].focus == focus && stages[$0].name != "תחזוקה" }) {
                // The chosen area was planned later: bring it forward, keep each slot's benefit.
                let a = stages[i], b = stages[j]
                stages[i] = Stage(id: a.id, name: b.name, weeks: b.weeks, goal: b.goal, status: a.status, reward: a.reward, price: b.price, focus: b.focus)
                stages[j] = Stage(id: b.id, name: a.name, weeks: a.weeks, goal: a.goal, status: b.status, reward: b.reward, price: a.price, focus: a.focus)
            } else {
                let a = stages[i]
                stages[i] = Stage(id: a.id, name: Program.name(focus), weeks: max(4, a.weeks), goal: Program.goal(focus),
                                  status: a.status, reward: a.reward, price: a.price, focus: focus)
            }
            // Keep the ranking in step, so later stages and reasons follow the new priority.
            quiz.ranking.removeAll { $0 == focus }
            let done = stages.prefix(i).compactMap(\.focus)
            let insertAt = quiz.ranking.firstIndex { !done.contains($0) } ?? quiz.ranking.count
            quiz.ranking.insert(focus, at: insertAt)
        }
        markProfileUpdated(by: "שאלון התאמה")
        syncLadders()
        save()
    }

    func markProfileUpdated(by source: String) {
        profileUpdatedAt = .now
        profileUpdatedBy = source
        save()
    }

    /// The routine a stage was (or is being) done with; nil for stages not reached yet.
    func routine(for stage: Stage) -> StageRoutine? {
        if stage.id == currentStage.id { return StageRoutine(morning: morning, evening: evening) }
        return stageRoutines[stage.id]
    }

    /// The week of the current stage, never past its last week (an extension adds weeks).
    var currentWeek: Int { min(dayInStage / 7 + 1, max(1, (currentStage.plannedDays + 6) / 7)) }

    /// Areas the stages so far (including the current one) already worked on.
    var doneFocus: Set<ConcernGroup> { Set(stages.prefix(currentStageIndex + 1).compactMap(\.focus)) }

    var currentCheckIn: StageCheckIn? { checkIns.first { $0.stageID == currentStage.id } }

    // MARK: Face scans

    /// The first scan, from the scan flow: the baseline later scans compare against.
    func recordFirstScan(_ analysis: FaceAnalysis) {
        scans.removeAll { $0.stageID == nil }
        scans.append(ScanRecord(analysis, stageID: nil))
        save()
    }

    /// The scan at the end of this stage, if one was taken.
    var stageScan: ScanRecord? { scans.last { $0.stageID == currentStage.id } }

    /// The scan before this stage's one, to compare against.
    var previousScan: ScanRecord? {
        guard let current = stageScan, let i = scans.lastIndex(of: current) else { return scans.last }
        return scans[..<i].last
    }

    /// Sign by sign, from the previous scan to this stage's.
    var scanChanges: [ScanChange] {
        guard let before = previousScan, let after = stageScan else { return [] }
        return ScanChange.between(before, after)
    }

    /// Between stages: a new scan updates the skin profile before the next stage is built.
    /// Without a photo (the simulator) a demo follow-up stands in.
    func recordStageScan(_ analysis: FaceAnalysis?) {
        let stageID = currentStage.id
        let previous = scans.last { $0.stageID != stageID }
        let record: ScanRecord
        if let analysis {
            record = ScanRecord(analysis, stageID: stageID)
            quiz.apply(analysis)
        } else {
            record = (previous ?? Mock.demoScans[0]).demoFollowUp(stageID: stageID)
            for sign in ScanRecord.signs {
                guard let value = record.metrics[sign.id] else { continue }
                // Update what was already marked; add a new concern only when it is clearly visible.
                let s = ScanRecord.severity(value)
                if quiz.severity[sign.concernID] != nil || s >= 2 { quiz.severity[sign.concernID] = s > 0 ? s : nil }
            }
        }
        scans.removeAll { $0.stageID == stageID }
        scans.append(record)
        markProfileUpdated(by: "סריקת פנים")
    }

    /// The area the latest scan shows most, when it is clearly visible.
    var scanSuggestedFocus: ConcernGroup? {
        guard let scan = stageScan else { return nil }
        let done = doneFocus
        let top = ScanRecord.signs
            .filter { !done.contains($0.group) }
            .compactMap { sign in scan.metrics[sign.id].map { (group: sign.group, value: $0) } }
            .max { $0.value < $1.value }
        guard let top, top.value >= 0.4 else { return nil }
        return top.group
    }

    // MARK: Dose ladders

    /// The laddered actives in today's routine, with where the person is on each.
    var activeLadders: [LadderItem] {
        var seen = Set<ActiveFamily>()
        return (morning + evening).compactMap { step in
            guard let found = ActiveFamily.of(step.product), seen.insert(found.family).inserted else { return nil }
            let cap = max(1, found.family.cap(quiz))
            let progress = ladders[found.family] ?? ActiveProgress(level: min(found.level, cap), since: purchasedAt ?? .now)
            return LadderItem(family: found.family, progress: progress, cap: cap, product: step.product)
        }
    }

    /// Starts a ladder for every new active in the routine, and keeps every level within the safe cap.
    func syncLadders() {
        for item in activeLadders {
            var progress = item.progress
            progress.level = min(progress.level, item.cap)
            ladders[item.family] = progress
        }
        save()
    }

    func recordTolerance(_ check: ToleranceCheck, for family: ActiveFamily) {
        var progress = ladders[family] ?? ActiveProgress(level: 1, since: .now)
        progress.record(check)
        ladders[family] = progress
        markActive()
        scheduleLadderReminder()
        save()
    }

    /// The one ladder to push on Home right now, if any: a level waiting beats a check due.
    var levelUpNudge: LevelUpNudge? {
        guard packageState == .active, !ActiveFamily.barrierCompromised(quiz) else { return nil }
        var checkDue: LevelUpNudge?
        for item in activeLadders {
            guard let progress = ladders[item.family], progress.level < item.cap else { continue }
            if let until = levelUpSnoozed[item.family], until > .now { continue }
            let postponed = levelUpPostponed[item.family] ?? 0
            if levelUpBlocker(item.family) == nil {
                return LevelUpNudge(family: item.family, progress: progress, cap: item.cap, ready: true, postponed: postponed)
            }
            if progress.checkDue && checkDue == nil {
                checkDue = LevelUpNudge(family: item.family, progress: progress, cap: item.cap, ready: false, postponed: postponed)
            }
        }
        return checkDue
    }

    /// "Not now": a waiting level comes back in a week, a due check in two days.
    func snoozeLevelUp(_ nudge: LevelUpNudge) {
        let days = nudge.ready ? 7 : 2
        levelUpSnoozed[nudge.family] = Calendar.current.date(byAdding: .day, value: days, to: .now)
        if nudge.ready { levelUpPostponed[nudge.family, default: 0] += 1 }
        scheduleLadderReminder()
        save()
    }

    /// Re-arms the ladder notification: three days after a level became available, otherwise the next weekly check.
    func scheduleLadderReminder() {
        let evening = Calendar.current.date(bySettingHour: reminders.eveningHour, minute: reminders.eveningMinute, second: 0, of: .now) ?? .now
        func at(daysFromNow days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: evening) ?? evening }
        var next: (title: String, body: String, at: Date)?
        for item in activeLadders {
            guard let progress = ladders[item.family], progress.level < item.cap else { continue }
            if levelUpBlocker(item.family) == nil {
                let snoozed = levelUpSnoozed[item.family].map { max(0, DayKey.daysBetween(.now, $0)) } ?? 3
                next = ("הרמה הבאה מחכה לך", "העור רגוע כבר כמה שבועות. הגיע הזמן לעלות לרמה \(progress.level + 1) ב\(item.family.title).",
                        at(daysFromNow: max(1, snoozed)))
                break
            }
            let due = max(1, 7 - DayKey.daysBetween(progress.lastCheck ?? progress.since, .now))
            let candidate = ("בדיקה שבועית: \(item.family.short)", "20 שניות. כל שבוע רגוע מקרב אותך לרמה הבאה.", at(daysFromNow: due))
            if next == nil || candidate.2 < next!.at { next = candidate }
        }
        ReminderScheduler.scheduleLadder(next, allowed: reminders.allowed)
    }

    /// What still stands between the person and the next level, or nil when they may go up (spec 5.8):
    /// enough calm weeks (3 for a frequency step, 4 for a strength step), no strong reaction and at most
    /// two mild ones in 14 days, 80% adherence, under the safe cap, and a barrier that isn't compromised.
    func levelUpBlocker(_ family: ActiveFamily) -> String? {
        guard let progress = ladders[family] else { return "עוד לא התחלנו את הסולם הזה" }
        if ActiveFamily.barrierCompromised(quiz) { return "מחסום העור פגוע, אז כל הסולמות מושהים עד שהוא מתאושש." }
        if progress.level >= family.cap(quiz) { return "הגעת לרמה הכי מתאימה לך. ממשיכים כאן." }
        let needed = family.calmWeeksNeeded(from: progress.level)
        if progress.calmWeeks < needed {
            let left = needed - progress.calmWeeks
            return "עוד \(left) \(left == 1 ? "שבוע רגוע" : "שבועות רגועים") לרמה הבאה (צריך \(needed) ברצף)"
        }
        let twoWeeksAgo = Calendar.current.date(byAdding: .day, value: -14, to: .now) ?? .now
        let recent = irritations.filter { $0.date >= twoWeeksAgo }
        if recent.contains(where: { $0.level >= 2 }) { return "הייתה תגובה חזקה בשבועיים האחרונים. מחכים שהעור יירגע." }
        if recent.count > 2 { return "היו כמה תגובות קלות לאחרונה. נשארים ברמה הזו עוד קצת." }
        if !readiness.kept { return "צריך התמדה של 80% לפחות (כרגע \(readiness.adherencePercent)%)." }
        return nil
    }

    /// The person chose to go up a level. A stronger product is offered, never shipped on its own.
    func levelUp(_ family: ActiveFamily) {
        guard var progress = ladders[family], levelUpBlocker(family) == nil else { return }
        progress.level += 1
        progress.since = .now
        progress.calmWeeks = 0
        ladders[family] = progress
        levelUpSnoozed[family] = nil
        levelUpPostponed[family] = nil
        points += Rewards.pointsLevelUp
        markActive()
        scheduleLadderReminder()
        save()
    }

    var ladderLevels: [ActiveFamily: Int] { ladders.mapValues(\.level) }

    // MARK: Benefits

    /// The benefit unlocked by the stage the person is in (it opens when the package arrives).
    var currentBenefit: RewardKind? {
        if packageState == .active { return currentStage.reward }
        return currentStageIndex > 0 ? stages[currentStageIndex - 1].reward : nil
    }

    func discount(on amount: Int) -> Int {
        amount * (currentBenefit?.discountPercent ?? 0) / 100
    }

    // MARK: Reminders

    func enableReminders() async {
        let allowed = await ReminderScheduler.requestPermission()
        reminders.asked = true
        reminders.allowed = allowed
        ReminderScheduler.schedule(reminders, stageName: currentStage.name)
        save()
    }

    func updateReminders(_ settings: ReminderSettings) {
        reminders = settings
        ReminderScheduler.schedule(reminders, stageName: currentStage.name)
        save()
    }

    // MARK: Building on the previous stage

    /// The next stage's routine, built on what the person uses now: the base stays, the treatment changes.
    func nextRoutine(avoid: Set<String> = []) -> Recommender.Routine? {
        guard let next = nextStage else { return nil }
        return Recommender.routine(for: quiz, focus: next.focus, base: Recommender.base(from: morning + evening),
                                   avoid: disliked.union(avoid), levels: ladderLevels)
    }

    func addToCart(_ product: Product, quantity: Int = 1) {
        if let i = cart.firstIndex(where: { $0.product.id == product.id }) {
            cart[i].quantity += quantity
        } else {
            cart.append(CartLine(product: product, quantity: quantity))
        }
        save()
    }

    func removeFromCart(_ line: CartLine) {
        cart.removeAll { $0.id == line.id }
        save()
    }

    /// Stage package paid for: the counter does NOT start until the user marks it arrived.
    /// The new routine keeps the products that carry over and adds the new ones.
    func purchaseNextStage(routine: Recommender.Routine? = nil, paid: Int? = nil, disliked newlyDisliked: Set<String> = []) {
        guard currentStageIndex + 1 < stages.count else { return }
        disliked.formUnion(newlyDisliked)
        stageRoutines[currentStage.id] = StageRoutine(morning: morning, evening: evening)
        if let routine {
            morning = routine.morning
            evening = routine.evening
            pendingPackage = Set(routine.uniqueProducts.filter { !routine.carried.contains($0.id) || routine.isRefill($0) }.map(\.id))
        }
        if let paid { stages[currentStageIndex + 1].price = paid }
        let stars: Int = switch currentCheckIn?.change {
        case .muchBetter: 5
        case .better: 4
        case .same: 3
        case .worse: 2
        case nil: 4
        }
        stages[currentStageIndex].status = .done(stars: stars)
        currentStageIndex += 1
        stages[currentStageIndex].status = .current
        packageState = .awaitingDelivery
        dayInStage = 0
        returnOwnProductsToShelf()
        points += stages[currentStageIndex].price
        purchasedAt = .now
        save()
    }

    /// A new program bought from the scan: stage 1 of the person's own plan, waiting for delivery.
    func startProgram(_ program: [Stage], morning: [RoutineStep], evening: [RoutineStep], paid: Int) {
        stages = program
        currentStageIndex = 0
        packageState = .awaitingDelivery
        dayInStage = 0
        doneSteps = []
        self.morning = morning
        self.evening = evening
        hasScanned = true
        purchasedAt = .now
        pendingPackage = Set((morning + evening).map(\.product.id))
        ladders = [:]
        stageRoutines = [:]
        returnOwnProductsToShelf()
        syncLadders()
        save()
    }

    /// "My package arrived": day 1 of the new stage starts now.
    func markPackageArrived() {
        packageState = .active
        dayInStage = 1
        doneSteps = []
        points += 150
        let f = DateFormatter()
        f.dateFormat = "d.M"
        packageArrivedOn = f.string(from: .now)
        // New bottles start now; products kept from the last stage keep their own count.
        for step in morning + evening where pendingPackage.contains(step.product.id) || supplyStart[step.product.id] == nil {
            supplyStart[step.product.id] = .now
        }
        pendingPackage = []
        syncLadders()
        ReminderScheduler.schedule(reminders, stageName: currentStage.name)
        save()
    }

    /// Demo helper: jump to the last day of the stage to see the completion flow.
    func jumpToStageEnd() {
        dayInStage = currentStage.plannedDays
        for (key, log) in Mock.demoLog(days: dayInStage - 1) where dayLog[key] == nil { dayLog[key] = log }
        save()
    }

    func checkout() {
        points += cartTotal - discount(on: cartTotal)
        cart = []
        markActive()
        save()
    }
}
