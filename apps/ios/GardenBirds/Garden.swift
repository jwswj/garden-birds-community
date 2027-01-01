import SwiftUI

@MainActor
final class Garden: ObservableObject {
    struct Snapshot: Codable, Hashable {
        let day: String
        let birds: [Bird]
        let updated: Date
    }

    @Published private(set) var pages: [Date]
    @Published private var snapshots: [Date: Snapshot] = [:]
    var snapshot: Snapshot? { snapshots[date] }
    func snapshot(for page: Date) -> Snapshot? { snapshots[page] }
    @Published private(set) var offline = false
    @Published private(set) var refreshing = false
    @Published var selected: Bird?
    @Published private(set) var date: Date
    private var today: Date
    var day: String { GardenDay.key(date) }
    var isToday: Bool { date == today }

    private var request: UUID?

    init(now: Date = Date()) {
        let start = GardenDay.calendar.startOfDay(for: now)
        today = start
        date = start
        pages = (-6...0).map { GardenDay.offset(start, days: $0) }
    }

    func move(by days: Int) {
        show(min(today, GardenDay.offset(date, days: days)))
    }

    func returnToToday() { show(today) }

    func show(_ newDate: Date) {
        guard newDate <= today, date != newDate else { return }
        if let first = pages.first, newDate <= first {
            pages.insert(contentsOf: (-7 ... -1).map { GardenDay.offset(first, days: $0) }, at: 0)
        }
        request = nil
        selected = nil
        refreshing = false
        offline = false
        date = newDate
    }

    func refresh() async {
        let now = GardenDay.calendar.startOfDay(for: Date())
        if now != today {
            today = now
            pages = (-6...0).map { GardenDay.offset(now, days: $0) }
            show(now)
        }
        let requestedDay = day
        let token = UUID()
        request = token
        refreshing = true
        defer { if request == token { refreshing = false } }
        do {
            let birds = try await BirdNET.home.birds(day: requestedDay)
            guard !Task.isCancelled, request == token, day == requestedDay else { return }
            let latest = Snapshot(day: requestedDay, birds: birds, updated: Date())
            snapshots[date] = latest
            offline = false
        } catch {
            if !Task.isCancelled, request == token { offline = true }
        }
    }

    // Retain only the current spread and today's last successful reading.
    private func prepareNeighbours() async {
        let centre = date
        let adjacent = [-1, 1].map { GardenDay.offset(centre, days: $0) }.filter { $0 <= today }
        snapshots = snapshots.filter { $0.key == centre || $0.key == today || adjacent.contains($0.key) }
        for page in adjacent where snapshots[page] == nil {
            let key = GardenDay.key(page)
            guard !Task.isCancelled, date == centre else { return }
            if let birds = try? await BirdNET.home.birds(day: key), !Task.isCancelled, date == centre {
                snapshots[page] = Snapshot(day: key, birds: birds, updated: Date())
            }
        }
    }

    func watch() async {
        while !Task.isCancelled {
            await refresh()
            if !Task.isCancelled && !offline { await prepareNeighbours() }
            if !GardenDay.calendar.isDate(today, inSameDayAs: Date()) { continue }
            do { try await Task.sleep(for: .seconds(GardenDay.nextRefresh(from: Date()))) }
            catch { break }
        }
    }
}

struct BirdPhoto: View {
    let bird: Bird
    let refreshed: Date?
    @State private var photo: UIImage?
    @State private var missing = false

    var body: some View {
        ZStack {
            Color.mint.opacity(0.14)
            if let photo {
                GeometryReader { proxy in
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                }
            } else if missing {
                Image(systemName: "bird.fill").resizable().scaledToFit()
                    .padding(40).foregroundStyle(Color.teal.opacity(0.45))
            } else {
                ProgressView().tint(.lagoon)
            }
        }
        .accessibilityHidden(true)
        .task(id: refreshed) {
            guard photo == nil else { return }
            do {
                let result = try await BirdNET.home.photo(bird)
                try Task.checkCancellation()
                photo = UIImage(data: result.image)
                missing = photo == nil
            } catch {
                if !Task.isCancelled { missing = true }
            }
        }
    }
}
