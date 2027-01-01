import Foundation

struct Bird: Codable, Identifiable, Hashable {
    let scientificName: String
    let commonName: String
    let count: Int
    var hourlyCounts: [Int]? = nil
    var id: String { scientificName }
    var name: String { commonName.isEmpty ? scientificName : commonName }

    enum CodingKeys: String, CodingKey {
        case scientificName = "scientific_name", commonName = "common_name", count, hourlyCounts = "hourly_counts"
    }

    static func ranked(_ birds: [Bird]) -> [Bird] {
        var seen = Set<String>()
        return birds.filter { $0.count > 0 && !$0.id.isEmpty }
            .sorted { $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count }
            .filter { seen.insert($0.id).inserted }
    }
}

struct Recording: Decodable, Identifiable, Equatable {
    let id: Int
    let date: String
    let time: String
    let scientificName: String
    let verified: String?
    let clipName: String?
    let hasAudio: Bool?
    var confidence: Double? = nil

    var clockTime: String {
        let parts = time.split(separator: ":")
        guard parts.count > 1, let hour = Int(parts[0]) else { return time }
        return "\(hour % 12 == 0 ? 12 : hour % 12):\(parts[1]) \(hour < 12 ? "am" : "pm")"
    }

    static func choices(_ records: [Recording], bird: Bird, day: String, forQuiz: Bool = false) -> [Recording] {
        var minutes = Set<String>()
        var ids = Set<Int>()
        let matches = records.filter {
            $0.date == day && $0.scientificName == bird.id && $0.verified != "false_positive"
                && ($0.hasAudio ?? !($0.clipName ?? "").isEmpty) && ids.insert($0.id).inserted
        }.filter { clip in
            !forQuiz || clip.verified == "correct" || (clip.confidence ?? 0) >= 0.9
        }.sorted { a, b in
            if forQuiz {
                let left = a.verified == "correct" ? 2 : (a.confidence ?? 0)
                let right = b.verified == "correct" ? 2 : (b.confidence ?? 0)
                if left != right { return left > right }
            }
            return a.time > b.time
        }
        // A single call can reach several garden microphones at once.
        let distinct = matches.filter { minutes.insert(String($0.time.prefix(5))).inserted }
        return Array(distinct.prefix(5))
    }
}

struct Credit: Codable {
    let authorName: String?
    let licenseName: String?
    let sourceProvider: String?
    var label: String {
        [authorName, licenseName, sourceProvider].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

enum GardenDay {
    static var zone: TimeZone {
        TimeZone(identifier: UserDefaults.standard.string(forKey: "gardenZone") ?? "") ?? .current
    }

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    static func offset(_ date: Date, days: Int) -> Date {
        calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: date))!
    }

    static func shortLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_AU")
        formatter.timeZone = zone
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }

    static func key(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func nextRefresh(from date: Date) -> TimeInterval {
        let midnight = calendar.dateInterval(of: .day, for: date)!.end
        return min(120, midnight.timeIntervalSince(date) + 0.1)
    }
}

private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct BirdNET: Codable {
    static var home: BirdNET { ConnectionStore.shared.current ?? .preview }
    let base: URL
    let key: String
    let onlinePhotos: Bool
    static let preview = BirdNET(base: URL(string: "https://example.invalid/api/v2")!, key: "", onlinePhotos: false)
    var isPreview: Bool { key.isEmpty }

    func check() async throws {
        struct Version: Decodable { let gardenBirds: Int }
        let data = try await get("health")
        guard try JSONDecoder().decode(Version.self, from: data).gardenBirds == 1 else {
            throw URLError(.badServerResponse)
        }
        _ = try await birds(day: GardenDay.key(Date()))
    }

    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.httpMaximumConnectionsPerHost = 5
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config, delegate: NoRedirects(), delegateQueue: nil)
    }()

    private func request(_ url: URL) async throws -> (Data, HTTPURLResponse) {
        guard !isPreview, url.host == base.host, url.scheme == base.scheme, url.port == base.port else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }

    private func get(_ path: String, _ query: [String: String] = [:]) async throws -> Data {
        let url = base.appending(path: path).appending(queryItems: query.map { URLQueryItem(name: $0.key, value: $0.value) })
        let (data, http) = try await request(url)
        guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    func birds(day: String) async throws -> [Bird] {
        if isPreview {
            return [
                Bird(scientificName: "Malurus cyaneus", commonName: "Superb Fairywren", count: 12),
                Bird(scientificName: "Eopsaltria australis", commonName: "Eastern Yellow Robin", count: 8),
                Bird(scientificName: "Gymnorhina tibicen", commonName: "Australian Magpie", count: 5),
                Bird(scientificName: "Dacelo novaeguineae", commonName: "Laughing Kookaburra", count: 3)
            ]
        }
        let data = try await get("analytics/species/daily", ["date": day])
        return Bird.ranked(try JSONDecoder().decode([Bird]?.self, from: data) ?? [])
    }

    func recordings(for bird: Bird, day: String, forQuiz: Bool = false) async throws -> [Recording] {
        if isPreview { return [] }
        struct Page: Decodable { let data: [Recording]? }
        let data = try await get("detections", [
            "queryType": "species", "species": bird.id, "date": day, "numResults": "50"
        ])
        let page = try JSONDecoder().decode(Page.self, from: data)
        return Recording.choices(page.data ?? [], bird: bird, day: day, forQuiz: forQuiz)
    }

    func audio(_ recording: Recording) async throws -> Data {
        try await get("audio/\(recording.id)")
    }

    func photo(_ bird: Bird) async throws -> (image: Data, credit: Credit?) {
        let url = base.appending(path: "media/image").appending(component: bird.id)
        let (data, response) = try await request(url)
        switch response.statusCode {
        case 200: return (data, nil)
        case 404 where onlinePhotos:
            let match = try await PhotoLookup.shared.find(bird.id, session: Self.session)
            return (try await image(match), match.credit)
        default: throw URLError(.badServerResponse)
        }
    }

    func gallery(_ bird: Bird, excludingDefault: Bool) async throws -> [PhotoLookup.Match] {
        guard onlinePhotos else { return [] }
        let photos = try await PhotoLookup.shared.gallery(bird.id, session: Self.session)
        // BirdNET uses the iNaturalist default image when its own photo is missing.
        guard excludingDefault, let first = try? await PhotoLookup.shared.find(bird.id, session: Self.session)
        else { return photos }
        return photos.filter { $0.url.deletingLastPathComponent() != first.url.deletingLastPathComponent() }
    }

    func image(_ match: PhotoLookup.Match) async throws -> Data {
        guard onlinePhotos, match.url.scheme == "https", match.url.host == "inaturalist-open-data.s3.amazonaws.com"
        else { throw URLError(.badURL) }
        let (bytes, response) = try await Self.session.data(from: match.url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return bytes
    }

    func credit(_ bird: Bird) async throws -> Credit {
        let data = try await get("media/species-image/info", ["name": bird.id])
        return try JSONDecoder().decode(Credit.self, from: data)
    }
}
