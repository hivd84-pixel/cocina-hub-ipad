import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#endif

@MainActor
final class AppState: ObservableObject {
    // MARK: - Navigation / Sheets
    @Published var selectedRightTab: RightPanelTab = .shopping
    @Published var calendarViewMode: CalendarViewMode = .today
    @Published var showTimersSheet: Bool = false
    @Published var showConverterSheet: Bool = false
    @Published var showSettingsSheet: Bool = false
    @Published var showWeatherSheet: Bool = false

    // MARK: - Clock & Connectivity
    @Published var now: Date = Date()
    @Published var isOnline: Bool = true
    @Published var statusToast: String? = nil

    // MARK: - Weather
    @Published var weather: WeatherSnapshot? = nil
    @Published var weatherLoading: Bool = false
    @Published var manualCity: String = "" {
        didSet { saveSettings() }
    }

    // MARK: - Family Calendar
    @Published var calendarAccounts: [CalendarAccount] = [] {
        didSet { saveCalendarAccounts() }
    }
    @Published var events: [FamilyCalendarEvent] = []
    @Published var calendarLoading: Bool = false
    @Published var showDemoCalendarEvents: Bool = false {
        didSet {
            saveSettings()
            Task { await refreshCalendar() }
        }
    }

    // MARK: - Shopping List (DOC SUPER Sync)
    @Published var shoppingApiUrl: String = "https://superopti-ar.vercel.app" {
        didSet { saveSettings() }
    }
    @Published var cart: [ShoppingCartItem] = []
    @Published var checkedItemIds: Set<String> = []
    @Published var frequentItems: [ShoppingFrequentItem] = []
    @Published var shoppingSyncing: Bool = false
    @Published var shoppingLastSynced: Date? = nil
    @Published var shoppingSyncError: String? = nil
    private var lastLocalShoppingWrite: Date = .distantPast

    // MARK: - Kitchen Timers
    @Published var timers: [KitchenTimer] = []
    let timerPresets: [TimerPreset] = [
        TimerPreset(label: "Té", icon: "cup.and.saucer.fill", minutes: 3),
        TimerPreset(label: "Huevo", icon: "oval.fill", minutes: 6),
        TimerPreset(label: "Pasta", icon: "flame.fill", minutes: 8),
        TimerPreset(label: "Arroz", icon: "takeoutbag.and.cup.and.straw.fill", minutes: 15),
        TimerPreset(label: "Horno", icon: "oven.fill", minutes: 20),
        TimerPreset(label: "Tarta", icon: "birthday.cake.fill", minutes: 35)
    ]

    // MARK: - Weekly Menu
    @Published var weeklyMenu: [WeekdayKey: DayMealPlan] = [:] {
        didSet { saveWeeklyMenu() }
    }

    // MARK: - Sticky Notes (Post-its)
    @Published var stickyNotes: [StickyNote] = [] {
        didSet { saveStickyNotes() }
    }

    // MARK: - Household Routines
    @Published var routines: [HouseholdRoutine] = [] {
        didSet { saveRoutines() }
    }

    // MARK: - Night Mode
    @Published var nightModeEnabled: Bool = true {
        didSet { saveSettings(); evaluateNightMode() }
    }
    @Published var nightStartHour: Int = 23 {
        didSet { saveSettings(); evaluateNightMode() }
    }
    @Published var nightEndHour: Int = 7 {
        didSet { saveSettings(); evaluateNightMode() }
    }
    @Published var isNightModeActive: Bool = false
    @Published var forceNightModePreview: Bool = false {
        didSet { evaluateNightMode() }
    }
    private var nightModeDismissedUntil: Date? = nil
    #if os(iOS)
    private var savedBrightness: CGFloat? = nil
    #endif

    // MARK: - Services
    private let networkMonitor = NetworkMonitor()
    private let weatherService = WeatherService()
    private let calendarService = ICSCalendarService()
    private let shoppingService = ShoppingSyncService()

    private var secondTimer: Timer?
    private var shoppingPollTask: Task<Void, Never>?
    private var calendarPollTask: Task<Void, Never>?
    private var weatherPollTask: Task<Void, Never>?

    // MARK: - Init
    init() {
        loadAllPersistedData()
        setupNetworkMonitor()
        startLoops()
    }

    // MARK: - Loops & Lifecycle
    private func setupNetworkMonitor() {
        networkMonitor.onReconnect = { [weak self] in
            Task { @MainActor in
                guard let self = self else { return }
                self.isOnline = true
                self.showToast("Wi-Fi reconectado · Sincronizando...")
                await self.refreshAll()
            }
        }
        Task { @MainActor in
            for await connected in networkMonitor.$isConnected.values {
                self.isOnline = connected
            }
        }
    }

    private func startLoops() {
        // 1-second tick for clock, timers, night mode, and routine resets
        secondTimer?.invalidate()
        secondTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let strongSelf = self else { return }
            Task { @MainActor in
                strongSelf.onSecondTick()
            }
        }

        // Initial load
        Task {
            await refreshAll()
        }

        // Shopping sync every 8 seconds
        shoppingPollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                if Date().timeIntervalSince(lastLocalShoppingWrite) > 4.0 {
                    await refreshShopping(silent: true)
                }
            }
        }

        // Calendar sync every 5 minutes
        calendarPollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 300_000_000_000)
                await refreshCalendar()
            }
        }

        // Weather sync every 20 minutes
        weatherPollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_200_000_000_000)
                await refreshWeather()
            }
        }
    }

    private func onSecondTick() {
        now = Date()
        tickTimers()
        evaluateNightMode()
        checkRoutineResetsIfNeeded()
    }

    func refreshAll() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.refreshWeather() }
            group.addTask { await self.refreshCalendar() }
            group.addTask { await self.refreshShopping(silent: false) }
        }
    }

    // MARK: - Weather Actions
    func refreshWeather() async {
        weatherLoading = true
        defer { weatherLoading = false }
        do {
            let location = try await weatherService.resolveLocation(manualCity: manualCity)
            let snapshot = try await weatherService.fetchWeather(for: location)
            self.weather = snapshot
        } catch {
            // Keep previous snapshot if offline
        }
    }

    // MARK: - Calendar Actions
    func refreshCalendar() async {
        calendarLoading = true
        defer { calendarLoading = false }

        let activeAccounts = calendarAccounts.filter { $0.isEnabled && !$0.icsURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if activeAccounts.isEmpty {
            self.events = showDemoCalendarEvents ? Self.makeDemoEvents() : []
            return
        }

        let fetched = await calendarService.fetchEvents(for: activeAccounts, windowDays: 10)
        self.events = fetched
    }

    var nextUpcomingEvent: FamilyCalendarEvent? {
        let current = now
        // Prioritize event happening right now, otherwise next event starting after now
        if let ongoing = events.first(where: { !$0.isAllDay && $0.startDate <= current && $0.endDate > current }) {
            return ongoing
        }
        return events.first(where: { $0.startDate > current })
    }

    // MARK: - Shopping Actions (DOC SUPER Bidirectional Sync)
    func refreshShopping(silent: Bool = false) async {
        if !silent { shoppingSyncing = true }
        defer { if !silent { shoppingSyncing = false } }

        do {
            let remote = try await shoppingService.fetchState(baseURL: shoppingApiUrl)
            self.cart = remote.cart
            self.checkedItemIds = Set(remote.checkedItemIds)
            if let freqs = remote.frequentItems {
                self.frequentItems = freqs
            }
            self.shoppingLastSynced = Date()
            self.shoppingSyncError = nil
        } catch {
            self.shoppingSyncError = "Sin conexión con DOC SUPER"
        }
    }

    func toggleShoppingItem(_ productId: String) {
        if checkedItemIds.contains(productId) {
            checkedItemIds.remove(productId)
        } else {
            checkedItemIds.insert(productId)
        }
        pushShoppingChanges()
    }

    func updateQuantity(for productId: String, delta: Int) {
        guard let idx = cart.firstIndex(where: { $0.product.id == productId }) else { return }
        let newQty = cart[idx].quantity + delta
        if newQty <= 0 {
            cart.remove(at: idx)
            checkedItemIds.remove(productId)
        } else {
            cart[idx].quantity = newQty
        }
        pushShoppingChanges()
    }

    func removeShoppingItem(_ productId: String) {
        cart.removeAll { $0.product.id == productId }
        checkedItemIds.remove(productId)
        pushShoppingChanges()
    }

    func clearCheckedItems() {
        let checked = checkedItemIds
        guard !checked.isEmpty else { return }
        cart.removeAll { checked.contains($0.product.id) }
        checkedItemIds.removeAll()
        pushShoppingChanges()
        showToast("Ítems comprados limpiados")
    }

    func addFrequentProduct(_ item: ShoppingFrequentItem) {
        if let idx = cart.firstIndex(where: { $0.product.id == item.product.id }) {
            cart[idx].quantity += max(1, item.defaultQuantity)
            checkedItemIds.remove(item.product.id)
        } else {
            cart.insert(ShoppingCartItem(product: item.product, quantity: max(1, item.defaultQuantity)), at: 0)
            checkedItemIds.remove(item.product.id)
        }
        pushShoppingChanges()
        showToast("Agregado: \(item.product.name)")
    }

    func addQuickShoppingItem(name: String, quantity: Int = 1) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        // If it already matches an existing frequent item by name, reuse its full UnifiedProduct (with supermarket offers!)
        if let matchFreq = frequentItems.first(where: { $0.product.name.localizedCaseInsensitiveContains(clean) }) {
            if let idx = cart.firstIndex(where: { $0.product.id == matchFreq.product.id }) {
                cart[idx].quantity += quantity
                checkedItemIds.remove(matchFreq.product.id)
            } else {
                cart.insert(ShoppingCartItem(product: matchFreq.product, quantity: quantity), at: 0)
            }
            pushShoppingChanges()
            showToast("Agregado: \(matchFreq.product.name)")
            return
        }

        // If already in cart by name, increment quantity
        if let idx = cart.firstIndex(where: { $0.product.name.caseInsensitiveCompare(clean) == .orderedSame }) {
            cart[idx].quantity += quantity
            checkedItemIds.remove(cart[idx].product.id)
            pushShoppingChanges()
            showToast("Sumado: \(clean)")
            return
        }

        let product = UnifiedProduct.manual(name: clean)
        cart.insert(ShoppingCartItem(product: product, quantity: quantity), at: 0)
        pushShoppingChanges()
        showToast("Agregado a compras: \(clean)")
    }

    func sendIngredientsToShopping(_ ingredients: [String]) {
        let cleanList = ingredients
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !cleanList.isEmpty else { return }

        for ing in cleanList {
            if let idx = cart.firstIndex(where: { $0.product.name.caseInsensitiveCompare(ing) == .orderedSame }) {
                cart[idx].quantity += 1
                checkedItemIds.remove(cart[idx].product.id)
            } else {
                let product = UnifiedProduct.manual(name: ing, category: "Menú semanal")
                cart.insert(ShoppingCartItem(product: product, quantity: 1), at: 0)
            }
        }
        pushShoppingChanges()
        showToast("\(cleanList.count) ingredientes enviados a Compras")
    }

    private func pushShoppingChanges() {
        lastLocalShoppingWrite = Date()
        let currentCart = cart
        let currentChecked = Array(checkedItemIds)
        let currentFreq = frequentItems.isEmpty ? nil : frequentItems

        Task {
            do {
                let saved = try await shoppingService.pushState(
                    baseURL: shoppingApiUrl,
                    cart: currentCart,
                    checkedItemIds: currentChecked,
                    frequentItems: currentFreq
                )
                self.shoppingLastSynced = Date()
                self.shoppingSyncError = nil
                // Sync server timestamp
                _ = saved
            } catch {
                self.shoppingSyncError = "Error al guardar en DOC SUPER"
            }
        }
    }

    // MARK: - Kitchen Timers
    func startTimer(label: String, totalSeconds: Int) {
        guard totalSeconds > 0 else { return }
        let timer = KitchenTimer(label: label, totalSeconds: totalSeconds, isRunning: true)
        timers.append(timer)
        showToast("Timer iniciado: \(label)")
    }

    func toggleTimer(_ id: UUID) {
        guard let idx = timers.firstIndex(where: { $0.id == id }) else { return }
        if timers[idx].isRinging {
            dismissTimer(id)
            return
        }
        timers[idx].isRunning.toggle()
    }

    func resetTimer(_ id: UUID) {
        guard let idx = timers.firstIndex(where: { $0.id == id }) else { return }
        timers[idx].remainingSeconds = timers[idx].totalSeconds
        timers[idx].isRunning = false
        timers[idx].isRinging = false
        updateAlarmSoundState()
    }

    func dismissTimer(_ id: UUID) {
        timers.removeAll { $0.id == id }
        updateAlarmSoundState()
    }

    func stopAllRingingTimers() {
        for i in timers.indices {
            if timers[i].isRinging {
                timers[i].isRinging = false
                timers[i].isRunning = false
            }
        }
        timers.removeAll { $0.remainingSeconds == 0 }
        TimerSoundService.shared.stopAlarm()
    }

    var hasRingingTimer: Bool {
        timers.contains { $0.isRinging }
    }

    var activeTimersCount: Int {
        timers.filter { $0.isRunning || $0.isRinging }.count
    }

    private func tickTimers() {
        var anyJustFinished = false
        for i in timers.indices {
            if timers[i].isRunning && timers[i].remainingSeconds > 0 {
                timers[i].remainingSeconds -= 1
                if timers[i].remainingSeconds == 0 {
                    timers[i].isRunning = false
                    timers[i].isRinging = true
                    anyJustFinished = true
                }
            }
        }
        if anyJustFinished {
            TimerSoundService.shared.startAlarm()
        }
    }

    private func updateAlarmSoundState() {
        if !hasRingingTimer {
            TimerSoundService.shared.stopAlarm()
        }
    }

    // MARK: - Routines Auto-Reset
    func toggleRoutine(_ id: UUID) {
        guard let idx = routines.firstIndex(where: { $0.id == id }) else { return }
        routines[idx].isCompleted.toggle()
        routines[idx].lastCompletedAt = routines[idx].isCompleted ? Date() : nil
    }

    private func checkRoutineResetsIfNeeded() {
        let cal = Calendar.current
        var changed = false
        for i in routines.indices {
            guard routines[i].isCompleted, let last = routines[i].lastCompletedAt else { continue }
            switch routines[i].frequency {
            case .daily:
                if !cal.isDateInToday(last) {
                    routines[i].isCompleted = false
                    routines[i].lastCompletedAt = nil
                    changed = true
                }
            case .weekly:
                let lastWeek = cal.component(.weekOfYear, from: last)
                let nowWeek = cal.component(.weekOfYear, from: now)
                if lastWeek != nowWeek {
                    routines[i].isCompleted = false
                    routines[i].lastCompletedAt = nil
                    changed = true
                }
            }
        }
        if changed {
            saveRoutines()
        }
    }

    // MARK: - Night Mode
    func wakeFromNightMode() {
        forceNightModePreview = false
        nightModeDismissedUntil = Date().addingTimeInterval(15 * 60)
        setNightModeActive(false)
    }

    private func evaluateNightMode() {
        if forceNightModePreview {
            setNightModeActive(true)
            return
        }
        guard nightModeEnabled else {
            setNightModeActive(false)
            return
        }
        if let until = nightModeDismissedUntil, Date() < until {
            setNightModeActive(false)
            return
        }
        let hour = Calendar.current.component(.hour, from: now)
        let inWindow: Bool
        if nightStartHour > nightEndHour {
            inWindow = (hour >= nightStartHour || hour < nightEndHour)
        } else {
            inWindow = (hour >= nightStartHour && hour < nightEndHour)
        }
        setNightModeActive(inWindow && !hasRingingTimer)
    }

    private func setNightModeActive(_ active: Bool) {
        guard isNightModeActive != active else { return }
        isNightModeActive = active
        #if os(iOS)
        if active {
            if savedBrightness == nil {
                savedBrightness = UIScreen.main.brightness
            }
            UIScreen.main.brightness = 0.05
        } else if let prev = savedBrightness {
            UIScreen.main.brightness = prev
            savedBrightness = nil
        }
        #endif
    }

    // MARK: - Toast Helper
    func showToast(_ message: String) {
        statusToast = message
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if statusToast == message {
                statusToast = nil
            }
        }
    }

    // MARK: - Persistence
    private enum Keys {
        static let calendarAccounts = "kh.calendarAccounts.v1"
        static let shoppingApiUrl = "kh.shoppingApiUrl.v1"
        static let manualCity = "kh.manualCity.v1"
        static let showDemoCal = "kh.showDemoCal.v1"
        static let weeklyMenu = "kh.weeklyMenu.v1"
        static let stickyNotes = "kh.stickyNotes.v1"
        static let routines = "kh.routines.v1"
        static let nightEnabled = "kh.nightEnabled.v1"
        static let nightStart = "kh.nightStart.v1"
        static let nightEnd = "kh.nightEnd.v1"
    }

    private func loadAllPersistedData() {
        let ud = UserDefaults.standard
        if let url = ud.string(forKey: Keys.shoppingApiUrl), !url.isEmpty {
            shoppingApiUrl = url
        }
        manualCity = ud.string(forKey: Keys.manualCity) ?? ""
        if ud.object(forKey: Keys.showDemoCal) != nil {
            showDemoCalendarEvents = ud.bool(forKey: Keys.showDemoCal)
        } else {
            showDemoCalendarEvents = true
        }
        if ud.object(forKey: Keys.nightEnabled) != nil {
            nightModeEnabled = ud.bool(forKey: Keys.nightEnabled)
            nightStartHour = ud.integer(forKey: Keys.nightStart)
            nightEndHour = ud.integer(forKey: Keys.nightEnd)
        }

        if let data = ud.data(forKey: Keys.calendarAccounts),
           let decoded = try? JSONDecoder().decode([CalendarAccount].self, from: data) {
            calendarAccounts = decoded
        }

        if let data = ud.data(forKey: Keys.weeklyMenu),
           let decoded = try? JSONDecoder().decode([WeekdayKey: DayMealPlan].self, from: data) {
            weeklyMenu = decoded
        } else {
            weeklyMenu = Self.defaultWeeklyMenu()
        }

        if let data = ud.data(forKey: Keys.stickyNotes),
           let decoded = try? JSONDecoder().decode([StickyNote].self, from: data) {
            stickyNotes = decoded
        } else {
            stickyNotes = [
                StickyNote(text: "¡Bienvenidos a Cocina Hub! Tocá '+' para dejar recados familiares.", author: "Casa", colorHex: "FEF08A")
            ]
        }

        if let data = ud.data(forKey: Keys.routines),
           let decoded = try? JSONDecoder().decode([HouseholdRoutine].self, from: data) {
            routines = decoded
        } else {
            routines = [
                HouseholdRoutine(title: "Sacar la basura", frequency: .daily),
                HouseholdRoutine(title: "Poner lavavajillas / ordenar mesada", frequency: .daily),
                HouseholdRoutine(title: "Revisar stock de leche y pan", frequency: .daily),
                HouseholdRoutine(title: "Planificar compra semanal en DOC SUPER", frequency: .weekly)
            ]
        }
    }

    private func saveSettings() {
        let ud = UserDefaults.standard
        ud.set(shoppingApiUrl, forKey: Keys.shoppingApiUrl)
        ud.set(manualCity, forKey: Keys.manualCity)
        ud.set(showDemoCalendarEvents, forKey: Keys.showDemoCal)
        ud.set(nightModeEnabled, forKey: Keys.nightEnabled)
        ud.set(nightStartHour, forKey: Keys.nightStart)
        ud.set(nightEndHour, forKey: Keys.nightEnd)
    }

    private func saveCalendarAccounts() {
        if let data = try? JSONEncoder().encode(calendarAccounts) {
            UserDefaults.standard.set(data, forKey: Keys.calendarAccounts)
        }
    }

    private func saveWeeklyMenu() {
        if let data = try? JSONEncoder().encode(weeklyMenu) {
            UserDefaults.standard.set(data, forKey: Keys.weeklyMenu)
        }
    }

    private func saveStickyNotes() {
        if let data = try? JSONEncoder().encode(stickyNotes) {
            UserDefaults.standard.set(data, forKey: Keys.stickyNotes)
        }
    }

    private func saveRoutines() {
        if let data = try? JSONEncoder().encode(routines) {
            UserDefaults.standard.set(data, forKey: Keys.routines)
        }
    }

    // MARK: - Defaults & Demo Events
    private static func defaultWeeklyMenu() -> [WeekdayKey: DayMealPlan] {
        var map: [WeekdayKey: DayMealPlan] = [:]
        for day in WeekdayKey.allCases {
            map[day] = DayMealPlan()
        }
        map[.lunes] = DayMealPlan(
            lunch: "Milanesas con puré",
            lunchIngredients: ["Milanesas", "Papas", "Manteca"],
            dinner: "Tarta de zapallitos",
            dinnerIngredients: ["Tapas de tarta", "Zapallitos", "Huevos", "Queso cremoso"]
        )
        map[.martes] = DayMealPlan(
            lunch: "Fideos con salsa bolognesa",
            lunchIngredients: ["Fideos", "Carne picada", "Puré de tomate"],
            dinner: "Ensalada César con pollo",
            dinnerIngredients: ["Pechuga de pollo", "Lechuga", "Queso rallado"]
        )
        map[.miercoles] = DayMealPlan(
            lunch: "Arroz con pollo",
            lunchIngredients: ["Arroz", "Pollo", "Morrón"],
            dinner: "Empanadas criollas",
            dinnerIngredients: ["Tapas de empanadas", "Carne picada", "Cebolla"]
        )
        return map
    }

    private static func makeDemoEvents() -> [FamilyCalendarEvent] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let nowHour = cal.component(.hour, from: Date())
        let nextH = min(22, max(9, nowHour + 1))

        func date(dayOffset: Int, hour: Int, minute: Int = 0) -> Date {
            var comps = cal.dateComponents([.year, .month, .day], from: cal.date(byAdding: .day, value: dayOffset, to: today)!)
            comps.hour = hour
            comps.minute = minute
            return cal.date(from: comps) ?? Date()
        }

        return [
            FamilyCalendarEvent(
                id: "demo-1",
                title: "Ejemplo: Reunión colegio (cargá tus Google Calendar en Ajustes)",
                startDate: date(dayOffset: 0, hour: nextH, minute: 0),
                endDate: date(dayOffset: 0, hour: nextH + 1, minute: 0),
                isAllDay: false,
                location: "Colegio",
                notes: nil,
                personName: "Mamá",
                personInitials: "MA",
                colorHex: "F472B6"
            ),
            FamilyCalendarEvent(
                id: "demo-2",
                title: "Ejemplo: Turno dentista",
                startDate: date(dayOffset: 0, hour: min(23, nextH + 2), minute: 30),
                endDate: date(dayOffset: 0, hour: min(23, nextH + 3), minute: 15),
                isAllDay: false,
                location: "Consultorio",
                notes: nil,
                personName: "Papá",
                personInitials: "PA",
                colorHex: "38BDF8"
            ),
            FamilyCalendarEvent(
                id: "demo-3",
                title: "Ejemplo: Fútbol / Actividad",
                startDate: date(dayOffset: 1, hour: 18, minute: 0),
                endDate: date(dayOffset: 1, hour: 19, minute: 30),
                isAllDay: false,
                location: "Club",
                notes: nil,
                personName: "Chicos",
                personInitials: "CH",
                colorHex: "34D399"
            ),
            FamilyCalendarEvent(
                id: "demo-4",
                title: "Ejemplo: Almuerzo familiar",
                startDate: date(dayOffset: 2, hour: 13, minute: 0),
                endDate: date(dayOffset: 2, hour: 15, minute: 30),
                isAllDay: false,
                location: "Casa",
                notes: nil,
                personName: "Familia",
                personInitials: "FA",
                colorHex: "FBBF24"
            )
        ]
    }
}
