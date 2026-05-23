import Foundation

struct ContentItem: Decodable, Equatable, Identifiable {
    enum Kind: String, Decodable {
        case brand, episode, series, film, page
    }

    let id: String
    let kind: Kind
    let title: String?
    let subtitle: String?
    let strapline: String?
    let synopsis: String?
    let imageUrl: URL?
    let badges: [String]
    let episodeNumber: Int?
    let seriesNumber: Int?
    let brand: Brand?

    struct Brand: Decodable, Equatable {
        let title: String?
        let imageUrl: URL?

        private enum CodingKeys: String, CodingKey { case title, imageUrl }

        init(title: String?, imageUrl: URL?) {
            self.title = title
            self.imageUrl = imageUrl
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.title = try c.decodeIfPresent(String.self, forKey: .title)
            if let raw = try c.decodeIfPresent(String.self, forKey: .imageUrl), !raw.isEmpty {
                self.imageUrl = URL(string: raw)
            } else {
                self.imageUrl = nil
            }
        }
    }

    var primaryTitle: String? {
        if let title, !title.isEmpty { return title }
        return brand?.title
    }

    var posterURL: URL? {
        imageUrl ?? brand?.imageUrl
    }

    var episodeLabel: String? {
        switch (seriesNumber, episodeNumber) {
        case let (s?, e?): return "S\(s):E\(e)"
        case (nil, let e?): return "E\(e)"
        case (let s?, nil): return "S\(s)"
        default: return nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, type, title, subtitle, strapline, synopsis
        case imageUrl, badges, episodeNumber, seriesNumber, brand
    }

    init(id: String, kind: Kind, title: String?, subtitle: String? = nil, strapline: String? = nil, synopsis: String? = nil, imageUrl: URL? = nil, badges: [String] = [], episodeNumber: Int? = nil, seriesNumber: Int? = nil, brand: Brand? = nil) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.strapline = strapline
        self.synopsis = synopsis
        self.imageUrl = imageUrl
        self.badges = badges
        self.episodeNumber = episodeNumber
        self.seriesNumber = seriesNumber
        self.brand = brand
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.kind = try container.decode(Kind.self, forKey: .type)
        self.title = try container.decodeIfPresent(String.self, forKey: .title)
        self.subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle)
        self.strapline = try container.decodeIfPresent(String.self, forKey: .strapline)
        self.synopsis = try container.decodeIfPresent(String.self, forKey: .synopsis)
        self.imageUrl = Self.decodeURL(container, key: .imageUrl)
        self.badges = (try? container.decode([String].self, forKey: .badges)) ?? []
        self.episodeNumber = try container.decodeIfPresent(Int.self, forKey: .episodeNumber)
        self.seriesNumber = try container.decodeIfPresent(Int.self, forKey: .seriesNumber)
        self.brand = try container.decodeIfPresent(Brand.self, forKey: .brand)
    }

    private static func decodeURL(_ container: KeyedDecodingContainer<CodingKeys>, key: CodingKeys) -> URL? {
        guard let raw = try? container.decodeIfPresent(String.self, forKey: key),
              !raw.isEmpty else { return nil }
        return URL(string: raw)
    }
}
