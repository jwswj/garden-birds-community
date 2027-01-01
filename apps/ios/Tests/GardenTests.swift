import XCTest
@testable import GardenBirds

final class GardenTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UserDefaults.standard.set("Australia/Sydney", forKey: "gardenZone")
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "gardenZone")
        super.tearDown()
    }

    private let bird = Bird(scientificName: "Bird one", commonName: "Robin", count: 20)
    private let day = "2026-12-15"

    func testRanking() {
        let tied = Bird(scientificName: "Bird two", commonName: "Magpie", count: 20)
        let most = Bird(scientificName: "Bird three", commonName: "Whistler", count: 51)
        let empty = Bird(scientificName: "Bird four", commonName: "Wren", count: 0)
        XCTAssertEqual(Bird.ranked([bird, empty, tied, most, bird]), [most, tied, bird])
    }

    @MainActor
    func testHistoryRespectsCalendarAndStopsAtToday() throws {
        let now = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-10-04T15:10:00Z"))
        let garden = Garden(now: now)
        XCTAssertEqual(garden.day, "2026-10-05")
        garden.move(by: -1)
        XCTAssertEqual(garden.day, "2026-10-04")
        garden.move(by: -1)
        XCTAssertEqual(garden.day, "2026-10-03")
        garden.move(by: 1)
        XCTAssertFalse(garden.isToday)
        garden.returnToToday()
        garden.move(by: 1)
        XCTAssertEqual(garden.day, "2026-10-05")
    }

    func testGardenMidnight() throws {
        let utc = ISO8601DateFormatter()
        for input in ["2026-12-15T12:59:59Z", "2026-06-15T13:59:59Z"] {
            let date = try XCTUnwrap(utc.date(from: input))
            XCTAssertTrue(GardenDay.key(date).hasSuffix("-15"))
            XCTAssertTrue(GardenDay.key(date.addingTimeInterval(1)).hasSuffix("-16"))
            XCTAssertEqual(GardenDay.nextRefresh(from: date), 1.1, accuracy: 0.001)
            XCTAssertEqual(GardenDay.nextRefresh(from: date.addingTimeInterval(2)), 120)
        }
    }

    func testOnlyTodaysDistinctPlayableClipsForThisBird() {
        func clip(_ id: Int, _ time: String, date: String? = nil, species: String? = nil,
                  verified: String? = nil, audio: Bool? = nil) -> Recording {
            Recording(id: id, date: date ?? day, time: time, scientificName: species ?? bird.id,
                      verified: verified, clipName: "sample.opus", hasAudio: audio)
        }
        let choices = Recording.choices([
            clip(1, "07:04:05"), clip(2, "08:04:05", date: "2026-12-14"),
            clip(3, "07:34:05", audio: false), clip(4, "07:44:05", verified: "false_positive"),
            clip(5, "07:54:05", species: "Bird two"), clip(6, "12:04:33"), clip(7, "12:04:48"),
            clip(8, "00:01:00"), clip(9, "13:45:34")
        ], bird: bird, day: day)
        XCTAssertEqual(choices.map(\.id), [9, 7, 1, 8])
        XCTAssertEqual(choices.map(\.clockTime), ["1:45 pm", "12:04 pm", "7:04 am", "12:01 am"])
    }

    func testFallbackRequiresExactSpeciesAndCreditedOpenPhoto() throws {
        let json = """
        {"results":[{"name":"Bird one","default_photo":{"license_code":"cc-by-sa",
        "medium_url":"https://inaturalist-open-data.s3.amazonaws.com/photos/5/medium.jpg",
        "attribution_name":"Sample"}}]}
        """
        XCTAssertEqual(try PhotoLookup.match(Data(json.utf8), name: bird.id)?.credit.label, "Sample · CC BY-SA · iNaturalist")
        XCTAssertNil(try PhotoLookup.match(Data(json.utf8), name: "Bird two"))
        let restricted = json.replacingOccurrences(of: "cc-by-sa", with: "all-rights-reserved")
        XCTAssertNil(try PhotoLookup.match(Data(restricted.utf8), name: bird.id))
    }
}

extension GardenTests {
    func testGalleryRejectsUnlicensedAndRepeatedImages() throws {
        let valid = """
        {"photo":{"license_code":"cc-by","large_url":"https://inaturalist-open-data.s3.amazonaws.com/photos/2/large.jpg","attribution_name":"A"}}
        """
        let restricted = valid.replacingOccurrences(of: "cc-by", with: "all-rights-reserved")
        let invalidHost = valid.replacingOccurrences(of: "inaturalist-open-data.s3.amazonaws.com", with: "example.com")
        let data = Data("""
        {"results":[{"name":"Bird one","taxon_photos":[\(valid),\(restricted),\(valid),\(invalidHost)]}]}
        """.utf8)
        let matches = try PhotoLookup.galleryMatches(data, name: bird.id)
        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.credit.authorName, "A")
        XCTAssertTrue(try PhotoLookup.galleryMatches(data, name: "Bird two").isEmpty)
    }

    func testNewVisitorUsesLocalHourlyActivity() throws {
        let json = """
        {"scientific_name":"Bird one","common_name":"Robin","count":3,
         "hourly_counts":[0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,2,0,0,0,0,0,0,0,0]}
        """
        var visitor = try JSONDecoder().decode(Bird.self, from: Data(json.utf8))
        XCTAssertTrue(FieldNote.baseNote(for: visitor).overview.contains("3 pm"))
        visitor.hourlyCounts = []
        XCTAssertTrue(FieldNote.baseNote(for: visitor).overview.contains("scientific name"))
    }

    func testThreeWeekRotationAcrossGardenDaylightSaving() throws {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-26T14:30:00Z"))
        let facts = FieldNote.dailyFacts
        XCTAssertEqual(facts.count, 44)
        for (name, entries) in facts {
            XCTAssertEqual(entries.count, FieldNote.species[name] == nil ? 10 : 9, name)
        }
        for name in Array(facts.keys) + ["Unknown visitor"] {
            let visitor = Bird(scientificName: name, commonName: "Test bird", count: 2)
            let notes = (0...21).map { offset in
                FieldNote.note(for: visitor, date: GardenDay.offset(start, days: offset))
            }
            let firstCycle = Set(notes.prefix(21).map(\.overview))
            XCTAssertEqual(firstCycle.count, 21, name)
            XCTAssertTrue(firstCycle.isSuperset(of: facts[name] ?? []), name)
            XCTAssertEqual(notes.first?.overview, notes.last?.overview, name)
            XCTAssertEqual(notes.first?.challenge, notes.last?.challenge, name)
        }
    }

    func testEverySpeciesHasAFullSpokenProfile() {
        XCTAssertEqual(Set(BirdProfile.species.keys), Set(FieldNote.dailyFacts.keys))
        for (name, profile) in BirdProfile.species {
            let bird = Bird(scientificName: name, commonName: "Regional name", count: 1)
            let entry = FieldGuideEntry(bird: bird, date: Date(timeIntervalSinceReferenceDate: 0))
            XCTAssertEqual(entry.overview, profile.appearance, name)
            let parts = [profile.appearance, profile.habitat, profile.food, entry.daily.overview, entry.daily.challenge]
            XCTAssertEqual(Set(parts).count, parts.count, name)
            XCTAssertFalse(parts.contains(where: { $0.isEmpty || $0.contains("{bird}") }), name)
            XCTAssertEqual(entry.narration, parts.joined(separator: " "), name)
        }
    }

    func testUnknownSpeciesGetsLocalDetailsWithoutRepeatingTheIntroduction() {
        var visitor = bird
        visitor.hourlyCounts = (0..<24).map { $0 == 8 ? 20 : 0 }
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let entries = (0..<21).map { FieldGuideEntry(bird: visitor, date: GardenDay.offset(start, days: $0)) }
        XCTAssertEqual(Set(entries.map { $0.daily.overview }).count, 21)
        for entry in entries {
            XCTAssertNil(entry.profile)
            XCTAssertTrue(entry.overview.contains("8 am"))
            XCTAssertNotEqual(entry.overview, entry.daily.overview)
        }
    }

    func testFieldGuide() {
        let robin = Bird(scientificName: "Eopsaltria australis", commonName: "Eastern Yellow Robin", count: 1)
        XCTAssertTrue(FieldNote.baseNote(for: robin).overview.contains("spider"))
        XCTAssertTrue(FieldNote.baseNote(for: bird).overview.contains(bird.name))
        for note in FieldNote.species.values {
            XCTAssertFalse(note.challenge.isEmpty)
            XCTAssertFalse(note.overview.isEmpty)
        }
    }
}
