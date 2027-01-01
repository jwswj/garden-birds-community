import Foundation

// Only scientific names and public taxon IDs leave the home network.
actor PhotoLookup {
    static let shared = PhotoLookup()

    struct Match: Codable {
        let url: URL
        let credit: Credit
    }

    private struct Result: Decodable {
        let results: [Species]
        struct Species: Decodable {
            let id: Int?
            let name: String
            let defaultPhoto: Photo?
            let taxonPhotos: [TaxonPhoto]?
        }
        struct TaxonPhoto: Decodable { let photo: Photo? }
        struct Photo: Decodable {
            let mediumUrl: URL?
            let largeUrl: URL?
            let licenseCode: String?
            let attributionName: String?

            func match(large: Bool) -> Match? {
                guard let url = (large ? largeUrl : nil) ?? mediumUrl, url.scheme == "https",
                      url.host == "inaturalist-open-data.s3.amazonaws.com",
                      let author = attributionName, !author.isEmpty, let license = licenseCode,
                      ["cc0", "cc-by", "cc-by-sa", "cc-by-nc", "cc-by-nc-sa"].contains(license)
                else { return nil }
                let label = license.uppercased().replacingOccurrences(of: "CC-", with: "CC ")
                return Match(url: url, credit: Credit(authorName: author, licenseName: label, sourceProvider: "iNaturalist"))
            }
        }
    }

    private struct Entry: Codable {
        let id: Int?
        let photos: [Match]
        let date: Date
    }

    private static func species(_ data: Data, name: String) throws -> Result.Species? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Result.self, from: data).results.first { $0.name == name }
    }

    static func match(_ data: Data, name: String) throws -> Match? {
        try species(data, name: name)?.defaultPhoto?.match(large: false)
    }

    static func galleryMatches(_ data: Data, name: String) throws -> [Match] {
        let photos = try species(data, name: name)?.taxonPhotos ?? []
        var seen = Set<URL>()
        return photos.compactMap { $0.photo?.match(large: true) }.filter { seen.insert($0.url).inserted }
    }

    private var entries: [String: Entry] = [:]

    private func cached(_ key: String) -> Entry? {
        guard let saved = entries[key],
              Date().timeIntervalSince(saved.date) < 86400 else { return nil }
        return saved
    }

    private func fetch(_ url: URL, session: URLSession) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("GardenBirds/1.0 (community bird viewer)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    private func lookup(_ name: String, session: URLSession) async throws -> Entry {
        guard name.range(of: "^[A-Z][a-z]+ [a-z]+$", options: .regularExpression) != nil
        else { throw URLError(.badURL) }
        let key = "taxon.\(name)"
        if let entry = cached(key) { return entry }
        let url = URL(string: "https://api.inaturalist.org/v1/taxa")!.appending(queryItems: [
            URLQueryItem(name: "q", value: name), URLQueryItem(name: "rank", value: "species"),
            URLQueryItem(name: "per_page", value: "3")
        ])
        let data = try await fetch(url, session: session)
        let species = try Self.species(data, name: name)
        let photo = species?.defaultPhoto?.match(large: false)
        let entry = Entry(id: species?.id, photos: [photo].compactMap { $0 }, date: Date())
        entries[key] = entry
        return entry
    }

    func find(_ name: String, session: URLSession) async throws -> Match {
        guard let match = try await lookup(name, session: session).photos.first
        else { throw URLError(.fileDoesNotExist) }
        return match
    }

    func gallery(_ name: String, session: URLSession) async throws -> [Match] {
        let key = "gallery.\(name)"
        if let entry = cached(key) { return entry.photos }
        let result = try await lookup(name, session: session)
        guard let id = result.id else { return result.photos }
        let url = URL(string: "https://api.inaturalist.org/v1/taxa/\(id)")!
        let data = try await fetch(url, session: session)
        let photos = try Self.galleryMatches(data, name: name)
        let entry = Entry(id: id, photos: photos, date: Date())
        entries[key] = entry
        return entry.photos
    }
}
