import XCTest
@testable import CandyspaceTechTest

final class HomeFeedDecodingTests: XCTestCase {

    func test_decodingRealAPIFixture_succeeds() throws {
        let data = try loadFixture(named: "homefeed")
        let feed = try JSONDecoder().decode(HomeFeed.self, from: data)

        XCTAssertFalse(feed.sections.isEmpty)
        XCTAssertEqual(feed.page.name, "AVOD Homepage")
    }

    func test_unknownItemTypesAreSkipped_andKnownItemsRemain() throws {
        let data = try loadFixture(named: "homefeed")
        let feed = try JSONDecoder().decode(HomeFeed.self, from: data)

        for section in feed.sections {
            for item in section.items {
                XCTAssertTrue([ContentItem.Kind.brand, .episode, .series, .film, .page].contains(item.kind))
            }
        }
    }

    func test_aspectRatioDefaultsToPortrait_whenMissing() throws {
        let json = """
        {
          "record": {
            "page": { "id": "p", "name": "P" },
            "sections": [
              {
                "id": "s1",
                "collection": { "id": "c1", "title": "T", "imageAspectRatio": null },
                "items": [
                  { "id": "i1", "type": "brand", "title": "Hello", "imageUrl": "https://example.com/x.jpg" }
                ]
              }
            ]
          }
        }
        """.data(using: .utf8)!
        let feed = try JSONDecoder().decode(HomeFeed.self, from: json)
        XCTAssertEqual(feed.sections.first?.aspectRatio, .portrait)
    }

    func test_emptyImageUrlBecomesNil() throws {
        let json = """
        {
          "record": {
            "page": { "id": "p", "name": "P" },
            "sections": [{
              "id": "s",
              "collection": { "id": "c", "title": "T", "imageAspectRatio": "2x3" },
              "items": [{ "id": "i", "type": "episode", "title": "Ep", "imageUrl": "" }]
            }]
          }
        }
        """.data(using: .utf8)!
        let feed = try JSONDecoder().decode(HomeFeed.self, from: json)
        let item = try XCTUnwrap(feed.sections.first?.items.first)
        XCTAssertNil(item.imageUrl)
        XCTAssertNil(item.posterURL)
    }

    func test_episodeLabel_combinesSeriesAndEpisode() {
        let item = ContentItem(id: "x", kind: .episode, title: "Ep", episodeNumber: 5, seriesNumber: 2)
        XCTAssertEqual(item.episodeLabel, "S2:E5")
    }

    func test_brandFallback_providesTitleAndImage() {
        let brand = ContentItem.Brand(title: "Brand", imageUrl: URL(string: "https://e.com/b.jpg"))
        let item = ContentItem(id: "x", kind: .episode, title: nil, imageUrl: nil, brand: brand)
        XCTAssertEqual(item.primaryTitle, "Brand")
        XCTAssertEqual(item.posterURL?.absoluteString, "https://e.com/b.jpg")
    }

    private func loadFixture(named name: String) throws -> Data {
        let bundle = Bundle(for: type(of: self))
        guard let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures")
            ?? bundle.url(forResource: name, withExtension: "json") else {
            throw NSError(domain: "Fixture", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing fixture \(name).json"])
        }
        return try Data(contentsOf: url)
    }
}
