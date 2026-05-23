import Foundation

struct HomeFeed: Decodable, Equatable {
    let page: PageInfo
    let sections: [HomeSection]

    private enum RootKey: String, CodingKey { case record }
    private enum RecordKey: String, CodingKey { case page, sections }

    init(page: PageInfo, sections: [HomeSection]) {
        self.page = page
        self.sections = sections
    }

    init(from decoder: Decoder) throws {
        let root = try decoder.container(keyedBy: RootKey.self)
        let record = try root.nestedContainer(keyedBy: RecordKey.self, forKey: .record)
        self.page = try record.decode(PageInfo.self, forKey: .page)
        self.sections = try record.decode([HomeSection].self, forKey: .sections)
    }
}

struct PageInfo: Decodable, Equatable {
    let id: String
    let name: String?
}
