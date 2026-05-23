import Foundation

struct HomeSection: Decodable, Equatable, Identifiable {
    let id: String
    let name: String?
    let type: String?
    let collection: Collection?
    let items: [ContentItem]

    var displayTitle: String? {
        collection?.title ?? name
    }

    var aspectRatio: AspectRatio {
        collection?.imageAspectRatio ?? .portrait
    }

    var viewAll: SubsequentJourney? {
        collection?.subsequentJourney
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, type, collection, items
    }

    init(id: String, name: String?, type: String?, collection: Collection?, items: [ContentItem]) {
        self.id = id
        self.name = name
        self.type = type
        self.collection = collection
        self.items = items
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decodeIfPresent(String.self, forKey: .name)
        self.type = try container.decodeIfPresent(String.self, forKey: .type)
        self.collection = try container.decodeIfPresent(Collection.self, forKey: .collection)

        if container.contains(.items) {
            var raw = try container.nestedUnkeyedContainer(forKey: .items)
            var decoded: [ContentItem] = []
            decoded.reserveCapacity(raw.count ?? 0)
            while !raw.isAtEnd {
                if let item = try? raw.decode(ContentItem.self) {
                    decoded.append(item)
                } else {
                    _ = try? raw.decode(AnyDecodable.self)
                }
            }
            self.items = decoded
        } else {
            self.items = []
        }
    }
}

extension HomeSection {
    struct Collection: Decodable, Equatable {
        let id: String?
        let title: String?
        let imageAspectRatio: AspectRatio?
        let subsequentJourney: SubsequentJourney?
    }

    struct SubsequentJourney: Decodable, Equatable {
        let label: String?
        let destinationUrl: String?
    }
}

enum AspectRatio: String, Decodable, Equatable {
    case portrait = "2x3"
    case landscape = "16x9"

    var ratio: CGFloat {
        switch self {
        case .portrait: return 2.0 / 3.0
        case .landscape: return 16.0 / 9.0
        }
    }
}

private struct AnyDecodable: Decodable {}
