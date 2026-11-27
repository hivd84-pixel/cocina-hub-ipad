import Foundation

/// Lightweight RFC-5545 .ics parser supporting Google Calendar & Apple iCloud feeds (including basic RRULE expansion).
final class ICSCalendarService {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    func fetchEvents(for accounts: [CalendarAccount], windowDays: Int = 10) async -> [FamilyCalendarEvent] {
        let activeAccounts = accounts.filter { $0.isEnabled && !$0.icsURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !activeAccounts.isEmpty else { return [] }

        let cal = Calendar.current
        let windowStart = cal.startOfDay(for: Date())
        let windowEnd = cal.date(byAdding: .day, value: windowDays, to: windowStart) ?? Date().addingTimeInterval(Double(windowDays) * 86400)

        var allEvents: [FamilyCalendarEvent] = []
        await withTaskGroup(of: [FamilyCalendarEvent].self) { group in
            for account in activeAccounts {
                group.addTask {
                    await self.fetchAccountEvents(account: account, windowStart: windowStart, windowEnd: windowEnd)
                }
            }
            for await events in group {
                allEvents.append(contentsOf: events)
            }
        }

        return allEvents.sorted { lhs, rhs in
            if lhs.startDate != rhs.startDate {
                return lhs.startDate < rhs.startDate
            }
            return lhs.title < rhs.title
        }
    }

    private func fetchAccountEvents(account: CalendarAccount, windowStart: Date, windowEnd: Date) async -> [FamilyCalendarEvent] {
        var rawURL = account.icsURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if rawURL.lowercased().hasPrefix("webcal://") {
            rawURL = "https://" + rawURL.dropFirst("webcal://".count)
        }
        guard let url = URL(string: rawURL) else { return [] }

        do {
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                return []
            }
            guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
                return []
            }
            return parseICS(text: text, account: account, windowStart: windowStart, windowEnd: windowEnd)
        } catch {
            return []
        }
    }

    private func parseICS(text: String, account: CalendarAccount, windowStart: Date, windowEnd: Date) -> [FamilyCalendarEvent] {
        // Unfold RFC-5545 folded lines
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let rawLines = normalized.components(separatedBy: "\n")
        var lines: [String] = []
        lines.reserveCapacity(rawLines.count)
        for line in rawLines {
            if (line.hasPrefix(" ") || line.hasPrefix("\t")), !lines.isEmpty {
                lines[lines.count - 1] += String(line.dropFirst())
            } else {
                lines.append(line)
            }
        }

        var results: [FamilyCalendarEvent] = []
        var inEvent = false
        var uid = ""
        var summary = ""
        var location: String?
        var notes: String?
        var dtStartRaw: (params: String, value: String)?
        var dtEndRaw: (params: String, value: String)?
        var rrule: String?
        var status = ""

        for line in lines {
            if line == "BEGIN:VEVENT" {
                inEvent = true
                uid = UUID().uuidString
                summary = ""
                location = nil
                notes = nil
                dtStartRaw = nil
                dtEndRaw = nil
                rrule = nil
                status = ""
                continue
            }
            if line == "END:VEVENT" {
                inEvent = false
                guard status != "CANCELLED", let startInfo = dtStartRaw,
                      let (startDate, isAllDay) = parseICSDate(params: startInfo.params, value: startInfo.value) else {
                    continue
                }
                let endDate: Date
                if let endInfo = dtEndRaw, let parsedEnd = parseICSDate(params: endInfo.params, value: endInfo.value)?.0 {
                    endDate = parsedEnd
                } else {
                    endDate = isAllDay ? startDate.addingTimeInterval(86400) : startDate.addingTimeInterval(3600)
                }

                let cleanTitle = unescapeICS(summary.isEmpty ? "(Sin título)" : summary)
                let cleanLoc = location.map { unescapeICS($0) }
                let cleanNotes = notes.map { unescapeICS($0) }

                if let rule = rrule {
                    let expanded = expandRecurrence(
                        uid: uid,
                        title: cleanTitle,
                        start: startDate,
                        end: endDate,
                        isAllDay: isAllDay,
                        location: cleanLoc,
                        notes: cleanNotes,
                        rrule: rule,
                        account: account,
                        windowStart: windowStart,
                        windowEnd: windowEnd
                    )
                    results.append(contentsOf: expanded)
                } else if endDate >= windowStart && startDate <= windowEnd {
                    results.append(FamilyCalendarEvent(
                        id: "\(account.id.uuidString)-\(uid)-\(Int(startDate.timeIntervalSince1970))",
                        title: cleanTitle,
                        startDate: startDate,
                        endDate: endDate,
                        isAllDay: isAllDay,
                        location: cleanLoc,
                        notes: cleanNotes,
                        personName: account.name,
                        personInitials: account.initials,
                        colorHex: account.colorHex
                    ))
                }
                continue
            }

            guard inEvent, let colonIdx = line.firstIndex(of: ":") else { continue }
            let left = String(line[..<colonIdx])
            let value = String(line[line.index(after: colonIdx)...])
            let parts = left.split(separator: ";", maxSplits: 1)
            let key = String(parts[0]).uppercased()
            let params = parts.count > 1 ? String(parts[1]) : ""

            switch key {
            case "UID": uid = value
            case "SUMMARY": summary = value
            case "LOCATION": location = value.isEmpty ? nil : value
            case "DESCRIPTION": notes = value.isEmpty ? nil : value
            case "DTSTART": dtStartRaw = (params, value)
            case "DTEND": dtEndRaw = (params, value)
            case "RRULE": rrule = value
            case "STATUS": status = value.uppercased()
            default: break
            }
        }

        return results
    }

    private func parseICSDate(params: String, value: String) -> (Date, Bool)? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)

        // All-day date: YYYYMMDD
        if params.uppercased().contains("VALUE=DATE") || trimmed.count == 8 {
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone.current
            df.dateFormat = "yyyyMMdd"
            if let d = df.date(from: String(trimmed.prefix(8))) {
                return (d, true)
            }
        }

        // UTC datetime: YYYYMMDDTHHMMSSZ
        if trimmed.hasSuffix("Z") {
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone(secondsFromGMT: 0)
            df.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
            if let d = df.date(from: trimmed) {
                return (d, false)
            }
        }

        // Local or TZID datetime: YYYYMMDDTHHMMSS
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyyMMdd'T'HHmmss"
        if let tzRange = params.range(of: "TZID=", options: .caseInsensitive) {
            let afterTZ = params[tzRange.upperBound...]
            let tzId = String(afterTZ.split(separator: ";").first ?? "")
            df.timeZone = TimeZone(identifier: tzId) ?? TimeZone.current
        } else {
            df.timeZone = TimeZone.current
        }

        if let d = df.date(from: trimmed) {
            return (d, false)
        }
        return nil
    }

    private func expandRecurrence(
        uid: String,
        title: String,
        start: Date,
        end: Date,
        isAllDay: Bool,
        location: String?,
        notes: String?,
        rrule: String,
        account: CalendarAccount,
        windowStart: Date,
        windowEnd: Date
    ) -> [FamilyCalendarEvent] {
        var ruleMap: [String: String] = [:]
        for pair in rrule.split(separator: ";") {
            let kv = pair.split(separator: "=", maxSplits: 1)
            if kv.count == 2 {
                ruleMap[String(kv[0]).uppercased()] = String(kv[1]).uppercased()
            }
        }

        guard let freq = ruleMap["FREQ"] else { return [] }
        let interval = max(1, Int(ruleMap["INTERVAL"] ?? "1") ?? 1)
        let untilDate: Date? = ruleMap["UNTIL"].flatMap { parseICSDate(params: "", value: $0)?.0 }
        let effectiveEnd = untilDate.map { min($0, windowEnd) } ?? windowEnd
        let duration = max(0, end.timeIntervalSince(start))
        let cal = Calendar.current

        var occurrences: [FamilyCalendarEvent] = []
        var cursor = start
        var safety = 0

        // Fast-forward cursor near windowStart for old recurring series
        if cursor < windowStart {
            switch freq {
            case "DAILY":
                let days = cal.dateComponents([.day], from: cursor, to: windowStart).day ?? 0
                let steps = max(0, (days / interval) - 1)
                cursor = cal.date(byAdding: .day, value: steps * interval, to: cursor) ?? cursor
            case "WEEKLY":
                let weeks = (cal.dateComponents([.day], from: cursor, to: windowStart).day ?? 0) / 7
                let steps = max(0, (weeks / interval) - 1)
                cursor = cal.date(byAdding: .day, value: steps * interval * 7, to: cursor) ?? cursor
            case "MONTHLY":
                let months = cal.dateComponents([.month], from: cursor, to: windowStart).month ?? 0
                let steps = max(0, (months / interval) - 1)
                cursor = cal.date(byAdding: .month, value: steps * interval, to: cursor) ?? cursor
            case "YEARLY":
                let years = cal.dateComponents([.year], from: cursor, to: windowStart).year ?? 0
                let steps = max(0, (years / interval) - 1)
                cursor = cal.date(byAdding: .year, value: steps * interval, to: cursor) ?? cursor
            default:
                break
            }
        }

        let byDaySet: Set<Int>? = ruleMap["BYDAY"].map { raw in
            let map: [String: Int] = ["SU": 1, "MO": 2, "TU": 3, "WE": 4, "TH": 5, "FR": 6, "SA": 7]
            var set = Set<Int>()
            for code in raw.split(separator: ",") {
                let suffix = String(code.suffix(2))
                if let wd = map[suffix] { set.insert(wd) }
            }
            return set
        }

        while cursor <= effectiveEnd && safety < 60 {
            safety += 1
            if freq == "WEEKLY", let allowedDays = byDaySet, !allowedDays.isEmpty {
                // Check each day in cursor's week
                for offset in 0..<7 {
                    if let candidate = cal.date(byAdding: .day, value: offset, to: cursor) {
                        let wd = cal.component(.weekday, from: candidate)
                        if allowedDays.contains(wd) && candidate >= start && candidate <= effectiveEnd {
                            let occEnd = candidate.addingTimeInterval(duration)
                            if occEnd >= windowStart && candidate <= windowEnd {
                                occurrences.append(FamilyCalendarEvent(
                                    id: "\(account.id.uuidString)-\(uid)-\(Int(candidate.timeIntervalSince1970))",
                                    title: title,
                                    startDate: candidate,
                                    endDate: occEnd,
                                    isAllDay: isAllDay,
                                    location: location,
                                    notes: notes,
                                    personName: account.name,
                                    personInitials: account.initials,
                                    colorHex: account.colorHex
                                ))
                            }
                        }
                    }
                }
                cursor = cal.date(byAdding: .day, value: 7 * interval, to: cursor) ?? effectiveEnd.addingTimeInterval(1)
            } else {
                let occEnd = cursor.addingTimeInterval(duration)
                if occEnd >= windowStart && cursor <= windowEnd {
                    occurrences.append(FamilyCalendarEvent(
                        id: "\(account.id.uuidString)-\(uid)-\(Int(cursor.timeIntervalSince1970))",
                        title: title,
                        startDate: cursor,
                        endDate: occEnd,
                        isAllDay: isAllDay,
                        location: location,
                        notes: notes,
                        personName: account.name,
                        personInitials: account.initials,
                        colorHex: account.colorHex
                    ))
                }
                switch freq {
                case "DAILY": cursor = cal.date(byAdding: .day, value: interval, to: cursor) ?? effectiveEnd.addingTimeInterval(1)
                case "WEEKLY": cursor = cal.date(byAdding: .day, value: 7 * interval, to: cursor) ?? effectiveEnd.addingTimeInterval(1)
                case "MONTHLY": cursor = cal.date(byAdding: .month, value: interval, to: cursor) ?? effectiveEnd.addingTimeInterval(1)
                case "YEARLY": cursor = cal.date(byAdding: .year, value: interval, to: cursor) ?? effectiveEnd.addingTimeInterval(1)
                default: return occurrences
                }
            }
        }

        return occurrences
    }

    private func unescapeICS(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\,", with: ",")
            .replacingOccurrences(of: "\\;", with: ";")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }
}
