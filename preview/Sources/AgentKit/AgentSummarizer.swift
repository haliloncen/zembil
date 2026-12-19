import Foundation

/// Turns ledgers and running processes into the dashboard's numbers. Pure.
public enum AgentSummarizer {
    /// Each agent alone first (its own tab), then their sum (the summary): the merged numbers are made from the agents'
    /// own, so the two can never disagree. Every ledger is read once either way.
    static func snapshot(_ ledgers: [FileLedger], running: [RunningProcess], now: Date, calendar: Calendar = .current,
                         prices: PriceTable = .standard, progress: ScanProgress = ScanProgress(isFinished: true),
                         days count: Int = AgentSnapshot.windowDays) -> AgentSnapshot {
        let ledgersByKind = Dictionary(grouping: ledgers, by: \.agent)
        let runningByKind = Dictionary(grouping: running, by: \.kind)
        var tools: [AgentKind: AgentSnapshot] = [:]
        for kind in AgentKind.allCases {
            let own = ledgersByKind[kind] ?? [], processes = runningByKind[kind] ?? []
            guard !own.isEmpty || !processes.isEmpty else { continue }
            let tool = single(own, running: processes, now: now, calendar: calendar, prices: prices, progress: progress, days: count)
            // An agent that is installed but never ran stays out.
            if !tool.agents.isEmpty { tools[kind] = tool }
        }
        return merge(tools, now: now, calendar: calendar, prices: prices, progress: progress, days: count)
    }

    /// The first `count` days of the window, today last.
    static func dayStarts(now: Date, calendar: Calendar, days count: Int) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0 ..< count).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    }

    /// The agents' own snapshots added up: tokens, days, sessions, time and cost summed; models, running sessions and the
    /// longest sessions put together; projects of the same folder merged. Public for pictures made of made-up agents.
    public static func merge(_ tools: [AgentKind: AgentSnapshot], now: Date, calendar: Calendar = .current, prices: PriceTable = .standard,
                      progress: ScanProgress = ScanProgress(isFinished: true), days count: Int = AgentSnapshot.windowDays) -> AgentSnapshot {
        var s = AgentSnapshot(date: now)
        s.progress = progress
        s.days = dayStarts(now: now, calendar: calendar, days: count).map { DayUsage(start: $0, tokens: TokenCounts()) }
        s.costToday = CostEstimate(tableDate: prices.date)
        s.costWindow = CostEstimate(tableDate: prices.date)
        s.costAllTime = CostEstimate(tableDate: prices.date)
        var projects: [String: ProjectUsage] = [:]
        for kind in AgentKind.allCases {
            guard let tool = tools[kind] else { continue }
            for (i, day) in tool.days.enumerated() where s.days.indices.contains(i) {
                s.days[i].tokens += day.tokens
                for (agent, n) in day.byAgent { s.days[i].byAgent[agent, default: 0] += n }
            }
            s.today += tool.today
            s.window += tool.window
            s.allTime += tool.allTime
            s.models += tool.models
            for project in tool.projects {
                guard var known = projects[project.name] else { projects[project.name] = project; continue }
                known.tokens += project.tokens
                known.sessions += project.sessions
                known.last = max(known.last, project.last)
                known.agents = Array(Set(known.agents + project.agents)).sorted()
                projects[project.name] = known
            }
            s.sessionsTotal += tool.sessionsTotal
            s.sessionsToday += tool.sessionsToday
            s.sessionsWindow += tool.sessionsWindow
            s.activeToday += tool.activeToday
            s.activeWindow += tool.activeWindow
            s.activeAllTime += tool.activeAllTime
            s.running += tool.running
            s.longest += tool.longest
            s.costToday.dollars += tool.costToday.dollars
            s.costToday.unpricedTokens += tool.costToday.unpricedTokens
            s.costWindow.dollars += tool.costWindow.dollars
            s.costWindow.unpricedTokens += tool.costWindow.unpricedTokens
            s.costAllTime.dollars += tool.costAllTime.dollars
            s.costAllTime.unpricedTokens += tool.costAllTime.unpricedTokens
            s.agents += tool.agents
        }
        s.models.sort(by: byTokens)
        s.projects = projects.values.sorted(by: byTokens)
        s.running.sort { $0.since != $1.since ? $0.since > $1.since : $0.pid < $1.pid }
        s.longest = Array(s.longest.sorted(by: byActivity).prefix(5))
        s.tools = tools
        return s
    }

    private static func byTokens(_ a: ModelUsage, _ b: ModelUsage) -> Bool {
        a.tokens.total != b.tokens.total ? a.tokens.total > b.tokens.total : a.id < b.id
    }

    private static func byTokens(_ a: ProjectUsage, _ b: ProjectUsage) -> Bool {
        a.tokens.total != b.tokens.total ? a.tokens.total > b.tokens.total : a.last != b.last ? a.last > b.last : a.name < b.name
    }

    private static func byActivity(_ a: SessionDigest, _ b: SessionDigest) -> Bool {
        a.activeSeconds != b.activeSeconds ? a.activeSeconds > b.activeSeconds : a.id < b.id
    }

    /// The numbers of the ledgers and processes given (in practice, one agent's).
    static func single(_ ledgers: [FileLedger], running: [RunningProcess], now: Date, calendar: Calendar = .current,
                       prices: PriceTable = .standard, progress: ScanProgress = ScanProgress(isFinished: true),
                       days count: Int = AgentSnapshot.windowDays) -> AgentSnapshot {
        var snapshot = AgentSnapshot(date: now)
        snapshot.progress = progress
        let starts = dayStarts(now: now, calendar: calendar, days: count)
        guard let windowStart = starts.first, let today = starts.last else { return snapshot }
        let startSeconds = starts.map(\.timeIntervalSince1970)

        /// Which day of the window an hour falls in; nil before the window.
        var dayOfHour: [Int32: Int?] = [:]
        func day(_ hour: Int32) -> Int? {
            if let known = dayOfHour[hour] { return known }
            let t = Double(hour) * 3600
            var found: Int?
            if t >= startSeconds[0] {
                var lo = 0, hi = startSeconds.count - 1
                while lo < hi {
                    let mid = (lo + hi + 1) / 2
                    if startSeconds[mid] <= t { lo = mid } else { hi = mid - 1 }
                }
                found = lo
            }
            dayOfHour[hour] = found
            return found
        }

        struct SessionSum {
            var kind: AgentKind
            var mark: SessionMark
            var total = TokenCounts(), window = TokenCounts(), today = TokenCounts()
            var models: [String: Int64] = [:]
            var hours = Set<Int32>(), windowHours = Set<Int32>(), todayHours = Set<Int32>()
        }
        var sessions: [String: SessionSum] = [:]
        for ledger in ledgers {
            for (id, mark) in ledger.sessions {
                let key = ledger.agent.rawValue + "/" + id
                if var sum = sessions[key] {
                    sum.mark.extend(mark.first, project: mark.project)
                    sum.mark.extend(mark.last, project: nil)
                    sessions[key] = sum
                } else {
                    sessions[key] = SessionSum(kind: ledger.agent, mark: mark)
                }
            }
        }

        var dayTokens = [TokenCounts](repeating: TokenCounts(), count: starts.count)
        var dayAgents = [[AgentKind: Int64]](repeating: [:], count: starts.count)
        var models: [String: (AgentKind, String, TokenCounts, TokenCounts)] = [:] // window, today
        var windowByAgent: [AgentKind: Int64] = [:]
        /// All time, by model: the same pass over the buckets that the window takes, no file read again.
        struct ModelKey: Hashable { var agent: AgentKind, model: String }
        var allTimeByModel: [ModelKey: TokenCounts] = [:]
        for ledger in ledgers {
            for (key, tokens) in ledger.buckets {
                let sessionKey = ledger.agent.rawValue + "/" + key.session
                sessions[sessionKey]?.total += tokens
                sessions[sessionKey]?.hours.insert(key.hour)
                allTimeByModel[ModelKey(agent: ledger.agent, model: key.model), default: TokenCounts()] += tokens
                guard let d = day(key.hour) else { continue }
                sessions[sessionKey]?.window += tokens
                sessions[sessionKey]?.windowHours.insert(key.hour)
                sessions[sessionKey]?.models[key.model, default: 0] += tokens.total
                dayTokens[d] += tokens
                dayAgents[d][ledger.agent, default: 0] += tokens.total
                windowByAgent[ledger.agent, default: 0] += tokens.total
                let modelKey = ledger.agent.rawValue + "/" + key.model
                var entry = models[modelKey] ?? (ledger.agent, key.model, TokenCounts(), TokenCounts())
                entry.2 += tokens
                if d == starts.count - 1 {
                    entry.3 += tokens
                    sessions[sessionKey]?.today += tokens
                    sessions[sessionKey]?.todayHours.insert(key.hour)
                }
                models[modelKey] = entry
            }
        }

        snapshot.days = zip(starts, zip(dayTokens, dayAgents)).map { DayUsage(start: $0, tokens: $1.0, byAgent: $1.1) }
        snapshot.today = dayTokens.last ?? TokenCounts()
        snapshot.window = dayTokens.reduce(TokenCounts(), +)
        snapshot.allTime = allTimeByModel.values.reduce(TokenCounts(), +)

        var costToday = CostEstimate(tableDate: prices.date), costWindow = CostEstimate(tableDate: prices.date)
        snapshot.models = models.values.map { agent, model, window, today in
            let cost = prices.cost(window, model: model)
            if let cost { costWindow.dollars += cost } else { costWindow.unpricedTokens += window.total }
            if let todayCost = prices.cost(today, model: model) { costToday.dollars += todayCost } else { costToday.unpricedTokens += today.total }
            return ModelUsage(model: model, agent: agent, tokens: window, cost: cost)
        }
        .filter { $0.tokens.total > 0 }
        .sorted(by: byTokens)
        snapshot.costToday = costToday
        snapshot.costWindow = costWindow
        var costAllTime = CostEstimate(tableDate: prices.date)
        for (key, tokens) in allTimeByModel {
            if let cost = prices.cost(tokens, model: key.model) { costAllTime.dollars += cost } else { costAllTime.unpricedTokens += tokens.total }
        }
        snapshot.costAllTime = costAllTime

        // Projects: by the session's folder, its name only.
        var projects: [String: ProjectUsage] = [:]
        for sum in sessions.values where sum.mark.last >= windowStart.timeIntervalSince1970 {
            guard let path = sum.mark.project, !path.isEmpty else { continue }
            let name = CleanText.folderName(path)
            var project = projects[name] ?? ProjectUsage(name: name, tokens: TokenCounts(), sessions: 0, last: .distantPast, agents: [])
            project.tokens += sum.window
            project.sessions += 1
            project.last = max(project.last, Date(timeIntervalSince1970: sum.mark.last))
            if !project.agents.contains(sum.kind) { project.agents = (project.agents + [sum.kind]).sorted() }
            projects[name] = project
        }
        snapshot.projects = projects.values.sorted(by: byTokens)

        /// Hours with answers in the period, never more than the session's span there; the span alone without counts.
        func active(_ sum: SessionSum, from start: Double, hours: Set<Int32>) -> TimeInterval {
            guard sum.mark.last >= start else { return 0 }
            let span = max(0, sum.mark.last - max(sum.mark.first, start))
            return sum.hours.isEmpty ? span : min(span, Double(hours.count) * 3600)
        }
        let todaySeconds = today.timeIntervalSince1970, windowSeconds = windowStart.timeIntervalSince1970
        snapshot.sessionsTotal = sessions.count
        snapshot.sessionsToday = sessions.values.filter { $0.mark.last >= todaySeconds }.count
        snapshot.sessionsWindow = sessions.values.filter { $0.mark.last >= windowSeconds }.count
        snapshot.activeToday = sessions.values.reduce(0) { $0 + active($1, from: todaySeconds, hours: $1.todayHours) }
        snapshot.activeWindow = sessions.values.reduce(0) { $0 + active($1, from: windowSeconds, hours: $1.windowHours) }
        snapshot.activeAllTime = sessions.values.reduce(0) { $0 + active($1, from: -.greatestFiniteMagnitude, hours: $1.hours) }
        snapshot.longest = sessions.compactMap { key, sum -> SessionDigest? in
            guard sum.mark.last >= windowSeconds, sum.mark.last > sum.mark.first else { return nil }
            // A session resumed over days is not days of work: hours with answers count, never more than the span.
            let span = sum.mark.last - sum.mark.first
            let active = sum.hours.isEmpty ? span : min(span, Double(sum.hours.count) * 3600)
            return SessionDigest(kind: sum.kind, session: String(key.split(separator: "/", maxSplits: 1).last ?? ""), project: sum.mark.project.map(CleanText.folderName),
                                 start: Date(timeIntervalSince1970: sum.mark.first), end: Date(timeIntervalSince1970: sum.mark.last), activeSeconds: active, tokens: sum.window)
        }
        .sorted(by: byActivity)
        .prefix(5).map { $0 }

        // A running process belongs to the latest session of its kind in its folder.
        snapshot.running = running.map { process in
            let match = process.cwd.flatMap { cwd in
                sessions.values.filter { $0.kind == process.kind && $0.mark.project == cwd }.max { $0.mark.last < $1.mark.last }
            }
            return RunningSession(kind: process.kind, pid: process.pid, folder: process.cwd.map(CleanText.folderName) ?? "", since: process.started,
                                  tokensToday: match.map { $0.today.total }, model: match?.models.max { $0.value < $1.value }?.key)
        }
        .sorted { $0.since != $1.since ? $0.since > $1.since : $0.pid < $1.pid }

        var present = Set(ledgers.map(\.agent))
        running.forEach { present.insert($0.kind) }
        // An agent that is installed but never ran stays out of the header.
        snapshot.agents = AgentKind.allCases.filter(present.contains).map { kind in
            AgentPresence(kind: kind, sessions: sessions.values.filter { $0.kind == kind }.count, windowTokens: windowByAgent[kind] ?? 0,
                          running: running.filter { $0.kind == kind }.count, hasTokens: kind != .cursor)
        }
        .filter { $0.sessions > 0 || $0.running > 0 }
        return snapshot
    }
}
