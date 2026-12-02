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
    var daypart: Daypart = .morning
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

    // Successes
    var successes: [SuccessEntry] = []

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
    }

    // MARK: Saving

    func save() {
        StateStore.save(SavedState(
            stages: stages, currentStageIndex: currentStageIndex, dayInStage: dayInStage,
            packageState: packageState, packageArrivedOn: packageArrivedOn, purchasedAt: purchasedAt,
            morning: morning, evening: evening, doneSteps: doneSteps, points: points, cart: cart,
            hasConsented: hasConsented, hasScanned: hasScanned, quizIndex: quizIndex, quiz: quiz.snapshot))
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

    func steps(for part: Daypart) -> [RoutineStep] {
        part == .morning ? morning : evening
    }

    func doneCount(for part: Daypart) -> Int {
        steps(for: part).filter { doneSteps.contains($0.id) }.count
    }

    // MARK: Actions

    func toggleStep(_ step: RoutineStep) {
        if doneSteps.contains(step.id) { doneSteps.remove(step.id) } else { doneSteps.insert(step.id) }
        save()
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
    func purchaseNextStage() {
        guard currentStageIndex + 1 < stages.count else { return }
        stages[currentStageIndex].status = .done(stars: 5)
        currentStageIndex += 1
        stages[currentStageIndex].status = .current
        packageState = .awaitingDelivery
        dayInStage = 0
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
        save()
    }

    /// Demo helper: jump to the last day of the stage to see the completion flow.
    func jumpToStageEnd() {
        dayInStage = currentStage.plannedDays
    }

    func checkout() {
        points += cartTotal
        cart = []
        save()
    }
}
