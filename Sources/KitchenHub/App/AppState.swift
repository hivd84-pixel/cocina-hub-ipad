import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#endif

@MainActor
final class AppState: ObservableObject {
    // MARK: - Navigation & Overlays
    @Published var selectedSection: HubSection = .today
    @Published var calendarViewMode: CalendarViewMode = .threeDays
    @Published var showConverterSheet: Bool = false
    @Published var showSettingsSheet: Bool = false
    @Published var showWeatherSheet: Bool = false
    @Published var showQuickNoteSheet: Bool = false
    @Published var isAmbientModeActive: Bool = false

    // MARK: - Family Identity
    @Published var familyName: String = "Familia Díaz" {
        didSet { saveSettings() }
    }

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
    @Published var calendarStatuses: [UUID: String] = [:]
    @Published var calendarLoading: Bool = false

    // MARK: - Shopping List (DOC SUPER Bidirectional Sync)
    @Published var shoppingApiUrl: String = "https://superopti-ar.vercel.app" {
        didSet { saveSettings() }
    }
    @Published var cart: [ShoppingCartItem] = []
    @Published var checkedItemIds: Set<String> = []
    @Published var frequentItems: [ShoppingFrequentItem] = []
    @Published var shoppingSyncing: Bool = false
    @Published var shoppingLastSynced: Date? = nil
    @Published var shoppingSyncError: String? = nil
    @Published var catalogResults: [UnifiedProduct] = []
    @Published var isSearchingCatalog: Bool = false
    @Published var activeCatalogQuery: String = ""
    @Published var catalogSearchError: String? = nil
    private var lastLocalShoppingWrite: Date = .distantPast
    private var catalogSearchTask: Task<Void, Never>?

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

    // MARK: - Sticky Notes (Family Notepad)
    @Published var stickyNotes: [StickyNote] = [] {
        didSet { saveStickyNotes() }
    }

    // MARK: - Household Routines (Hearth / Sense inspired)
    @Published var routines: [HouseholdRoutine] = [] {
        didSet { saveRoutines() }
    }

    // MARK: - Night Mode & Inactivity Care (3-level system)
    @Published var autoReturnHomeEnabled: Bool = true {
        didSet { saveSettings() }
    }
    @Published var autoReturnMinutes: Int = 3 {
        didSet { saveSettings() }
    }
    @Published var daytimeIdleMode: DaytimeIdleMode = .dimDashboard {
        didSet { saveSettings(); evaluateInactivity() }
    }
    @Published var daytimeIdleMinutes: Int = 15 {
        didSet { saveSettings() }
    }
    @Published var isDaytimeDimmed: Bool = false
    private var lastInteractionDate: Date = Date()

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

    // MARK: - Greeting Helper
    var greetingText: String {
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 12 { return "Buen día," }
        if hour < 20 { return "Buenas tardes," }
        return "Buenas noches,"
    }

    var todayEventsCount: Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let end = cal.date(byAdding: .day, value: 1, to: start) ?? now
        return events.filter { $0.startDate < end && $0.endDate > start }.count
    }

    var pendingShoppingCount: Int {
        cart.filter { !checkedItemIds.contains($0.product.id) }.count
    }

    var completedStarsCount: Int {
        routines.filter { $0.isCompleted }.reduce(0) { $0 + $1.stars }
    }

    var todayMealSummary: String {
        let plan = weeklyMenu[WeekdayKey.today] ?? DayMealPlan()
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 15, !plan.lunch.isEmpty {
            return plan.lunch
        }
        if !plan.dinner.isEmpty {
            return plan.dinner
        }
        if !plan.lunch.isEmpty {
            return plan.lunch
        }
        return "Menú"
    }

    private var lastMinuteTick: Int = -1

    // MARK: - Loops & Lifecycle
    private func setupNetworkMonitor() {
        networkMonitor.onReconnect = { [weak self] in
            guard let strongSelf = self else { return }
            Task { @MainActor in
                strongSelf.isOnline = true
                strongSelf.showToast("Wi-Fi reconectado · Sincronizando...")
                await strongSelf.refreshAll()
            }
        }
        Task { @MainActor in
            for await connected in networkMonitor.$isConnected.values {
                self.isOnline = connected
            }
        }
    }

    private func startLoops() {
        secondTimer?.invalidate()
        secondTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let strongSelf = self else { return }
            Task { @MainActor in
                strongSelf.onSecondTick()
            }
        }

        Task {
            await refreshAll()
        }

        shoppingPollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                if Date().timeIntervalSince(lastLocalShoppingWrite) > 4.0 {
                    await refreshShopping(silent: true)
                }
            }
        }

        calendarPollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 300_000_000_000)
                await refreshCalendar()
            }
        }

        weatherPollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_200_000_000_000)
                await refreshWeather()
            }
        }
    }

    private func onSecondTick() {
        let current = Date()
        let hasRunningTimer = timers.contains { $0.isRunning }
        if hasRunningTimer {
            tickTimers()
        }

        // Only publish `now` when the minute changes (saves ~90% CPU/heat on iPad 2017 running 24/7!)
        let minute = Calendar.current.component(.minute, from: current)
        if minute != lastMinuteTick {
            lastMinuteTick = minute
            now = current
            evaluateNightMode()
            evaluateInactivity()
            checkRoutineResetsIfNeeded()
        }
    }

    // MARK: - 3-Level Inactivity & Screen Care
    func registerUserInteraction() {
        lastInteractionDate = Date()
        if isDaytimeDimmed {
            setDaytimeDimmed(false)
        }
    }

    private func evaluateInactivity() {
        guard !isNightModeActive, !hasRingingTimer else { return }
        let idleSeconds = now.timeIntervalSince(lastInteractionDate)

        // Level 1: Auto-return to Hoy after N minutes of inactivity
        if autoReturnHomeEnabled && idleSeconds >= Double(autoReturnMinutes * 60) {
            let hasImminentTimer = (selectedSection == .timers) && timers.contains { $0.isRunning && $0.remainingSeconds <= 60 }
            if !hasImminentTimer {
                if showConverterSheet { showConverterSheet = false }
                if showSettingsSheet { showSettingsSheet = false }
                if showWeatherSheet { showWeatherSheet = false }
                if showQuickNoteSheet { showQuickNoteSheet = false }
                if selectedSection != .today {
                    selectedSection = .today
                }
            }
        }

        // Level 2: Daytime screen care after M minutes of inactivity
        if idleSeconds >= Double(daytimeIdleMinutes * 60) {
            switch daytimeIdleMode {
            case .dimDashboard:
                setDaytimeDimmed(true)
            case .ambientFrame:
                if !isAmbientModeActive {
                    isAmbientModeActive = true
                }
            case .none:
                setDaytimeDimmed(false)
            }
        } else {
            setDaytimeDimmed(false)
        }
    }

    private func setDaytimeDimmed(_ dimmed: Bool) {
        guard isDaytimeDimmed != dimmed else { return }
        isDaytimeDimmed = dimmed
        #if os(iOS)
        if dimmed {
            if savedBrightness == nil { savedBrightness = UIScreen.main.brightness }
            UIScreen.main.brightness = min(UIScreen.main.brightness, 0.55)
        } else if !isNightModeActive, let prev = savedBrightness {
            UIScreen.main.brightness = prev
            savedBrightness = nil
        }
        #endif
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
            // Keep cached snapshot if offline
        }
    }

    // MARK: - Calendar Actions
    func refreshCalendar() async {
        calendarLoading = true
        defer { calendarLoading = false }

        let activeAccounts = calendarAccounts.filter { $0.isEnabled && !$0.icsURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if activeAccounts.isEmpty {
            self.events = []
            self.calendarStatuses = [:]
            return
        }

        let output = await calendarService.fetchEvents(for: activeAccounts, windowDays: 14)
        self.events = output.events
        self.calendarStatuses = output.statusByAccount
    }

    var nextUpcomingEvent: FamilyCalendarEvent? {
        let current = now
        if let ongoing = events.first(where: { !$0.isAllDay && $0.startDate <= current && $0.endDate > current }) {
            return ongoing
        }
        return events.first(where: { $0.startDate > current })
    }

    // MARK: - Shopping Actions (DOC SUPER Sync)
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

    func clearCheckedItems() {
        let checked = checkedItemIds
        guard !checked.isEmpty else { return }
        cart.removeAll { checked.contains($0.product.id) }
        checkedItemIds.removeAll()
        pushShoppingChanges()
        showToast("Ítems comprados limpiados")
    }

    func addFrequentProduct(_ item: ShoppingFrequentItem) {
        addCatalogProduct(item.product, defaultQty: max(1, item.defaultQuantity))
    }

    func addCatalogProduct(_ product: UnifiedProduct, defaultQty: Int = 1) {
        if let idx = cart.firstIndex(where: { $0.product.id == product.id }) {
            cart[idx].quantity += defaultQty
            checkedItemIds.remove(product.id)
        } else {
            cart.insert(ShoppingCartItem(product: product, quantity: defaultQty), at: 0)
            checkedItemIds.remove(product.id)
        }
        pushShoppingChanges()
        showToast("Agregado: \(product.name)")
    }

    func quantityInCart(for productId: String) -> Int {
        cart.first(where: { $0.product.id == productId })?.quantity ?? 0
    }

    func searchCatalog(query: String) {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        catalogSearchTask?.cancel()
        guard !clean.isEmpty else {
            catalogResults = []
            activeCatalogQuery = ""
            catalogSearchError = nil
            isSearchingCatalog = false
            return
        }

        activeCatalogQuery = clean
        isSearchingCatalog = true
        catalogSearchError = nil

        catalogSearchTask = Task {
            do {
                let products = try await shoppingService.searchProducts(baseURL: shoppingApiUrl, query: clean)
                guard !Task.isCancelled else { return }
                self.catalogResults = products
                self.isSearchingCatalog = false
            } catch {
                guard !Task.isCancelled else { return }
                self.catalogResults = []
                self.catalogSearchError = "No se pudo consultar el catálogo ahora"
                self.isSearchingCatalog = false
            }
        }
    }

    func addQuickShoppingItem(name: String, quantity: Int = 1) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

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
        showToast("\(cleanList.count) ingredientes enviados a DOC SUPER")
    }

    private func pushShoppingChanges() {
        lastLocalShoppingWrite = Date()
        let currentCart = cart
        let currentChecked = Array(checkedItemIds)
        let currentFreq = frequentItems.isEmpty ? nil : frequentItems

        Task {
            do {
                _ = try await shoppingService.pushState(
                    baseURL: shoppingApiUrl,
                    cart: currentCart,
                    checkedItemIds: currentChecked,
                    frequentItems: currentFreq
                )
                self.shoppingLastSynced = Date()
                self.shoppingSyncError = nil
            } catch {
                self.shoppingSyncError = "Error al guardar en DOC SUPER"
            }
        }
    }

    // MARK: - Kitchen Timers
    func startTimer(label: String, totalSeconds: Int) {
        guard totalSeconds > 0 else { return }
        timers.append(KitchenTimer(label: label, totalSeconds: totalSeconds, isRunning: true))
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
        for i in timers.indices where timers[i].isRinging {
            timers[i].isRinging = false
            timers[i].isRunning = false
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
            case .morning, .evening, .daily:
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
        if changed { saveRoutines() }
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
        let inWindow = nightStartHour > nightEndHour
            ? (hour >= nightStartHour || hour < nightEndHour)
            : (hour >= nightStartHour && hour < nightEndHour)
        setNightModeActive(inWindow && !hasRingingTimer)
    }

    private func setNightModeActive(_ active: Bool) {
        guard isNightModeActive != active else { return }
        isNightModeActive = active
        #if os(iOS)
        if active {
            if savedBrightness == nil { savedBrightness = UIScreen.main.brightness }
            UIScreen.main.brightness = 0.05
        } else if let prev = savedBrightness {
            UIScreen.main.brightness = prev
            savedBrightness = nil
        }
        #endif
    }

    // MARK: - Toast
    func showToast(_ message: String) {
        statusToast = message
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if statusToast == message {
                statusToast = nil
            }
        }
    }

    // MARK: - Persistence (v3 clean slate: zero demo data)
    private enum Keys {
        static let familyName = "kh.familyName.v2"
        static let calendarAccounts = "kh.calendarAccounts.v1"
        static let shoppingApiUrl = "kh.shoppingApiUrl.v1"
        static let manualCity = "kh.manualCity.v1"
        static let weeklyMenu = "kh.weeklyMenu.v3"
        static let stickyNotes = "kh.stickyNotes.v3"
        static let routines = "kh.routines.v3"
        static let nightEnabled = "kh.nightEnabled.v1"
        static let nightStart = "kh.nightStart.v1"
        static let nightEnd = "kh.nightEnd.v1"
        static let autoReturnEnabled = "kh.autoReturnEnabled.v1"
        static let autoReturnMins = "kh.autoReturnMins.v1"
        static let daytimeIdleMode = "kh.daytimeIdleMode.v1"
        static let daytimeIdleMins = "kh.daytimeIdleMins.v1"
    }

    private func loadAllPersistedData() {
        let ud = UserDefaults.standard
        if let name = ud.string(forKey: Keys.familyName), !name.isEmpty {
            familyName = name
        }
        if let url = ud.string(forKey: Keys.shoppingApiUrl), !url.isEmpty {
            shoppingApiUrl = url
        }
        manualCity = ud.string(forKey: Keys.manualCity) ?? ""
        if ud.object(forKey: Keys.nightEnabled) != nil {
            nightModeEnabled = ud.bool(forKey: Keys.nightEnabled)
            nightStartHour = ud.integer(forKey: Keys.nightStart)
            nightEndHour = ud.integer(forKey: Keys.nightEnd)
        }
        if ud.object(forKey: Keys.autoReturnEnabled) != nil {
            autoReturnHomeEnabled = ud.bool(forKey: Keys.autoReturnEnabled)
            autoReturnMinutes = max(1, ud.integer(forKey: Keys.autoReturnMins))
        }
        if let rawIdle = ud.string(forKey: Keys.daytimeIdleMode),
           let mode = DaytimeIdleMode(rawValue: rawIdle) {
            daytimeIdleMode = mode
        }
        if ud.object(forKey: Keys.daytimeIdleMins) != nil {
            daytimeIdleMinutes = max(5, ud.integer(forKey: Keys.daytimeIdleMins))
        }

        if let data = ud.data(forKey: Keys.calendarAccounts),
           let decoded = try? JSONDecoder().decode([CalendarAccount].self, from: data) {
            calendarAccounts = decoded
        }

        if let data = ud.data(forKey: Keys.weeklyMenu),
           let decoded = try? JSONDecoder().decode([WeekdayKey: DayMealPlan].self, from: data) {
            weeklyMenu = decoded
        } else {
            weeklyMenu = Self.emptyWeeklyMenu()
        }

        if let data = ud.data(forKey: Keys.stickyNotes),
           let decoded = try? JSONDecoder().decode([StickyNote].self, from: data) {
            stickyNotes = decoded
        } else {
            stickyNotes = []
        }

        if let data = ud.data(forKey: Keys.routines),
           let decoded = try? JSONDecoder().decode([HouseholdRoutine].self, from: data) {
            routines = decoded
        } else {
            routines = []
        }
    }

    private func saveSettings() {
        let ud = UserDefaults.standard
        ud.set(familyName, forKey: Keys.familyName)
        ud.set(shoppingApiUrl, forKey: Keys.shoppingApiUrl)
        ud.set(manualCity, forKey: Keys.manualCity)
        ud.set(nightModeEnabled, forKey: Keys.nightEnabled)
        ud.set(nightStartHour, forKey: Keys.nightStart)
        ud.set(nightEndHour, forKey: Keys.nightEnd)
        ud.set(autoReturnHomeEnabled, forKey: Keys.autoReturnEnabled)
        ud.set(autoReturnMinutes, forKey: Keys.autoReturnMins)
        ud.set(daytimeIdleMode.rawValue, forKey: Keys.daytimeIdleMode)
        ud.set(daytimeIdleMinutes, forKey: Keys.daytimeIdleMins)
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

    private static func emptyWeeklyMenu() -> [WeekdayKey: DayMealPlan] {
        var map: [WeekdayKey: DayMealPlan] = [:]
        for day in WeekdayKey.allCases { map[day] = DayMealPlan() }
        return map
    }
}
