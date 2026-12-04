import Foundation

struct SearchResponse: Codable {
    let total: Int?
    let objectIDs: [Int]?
}

struct Artwork: Identifiable, Codable, Hashable {
    let objectID: Int
    let title: String
    let artistDisplayName: String
    let primaryImageSmall: String
    var id: Int { objectID }
}

struct ArtworkDetail: Identifiable, Codable, Hashable {
    let objectID: Int
    let title: String
    let artistDisplayName: String
    let objectDate: String
    let primaryImage: String
    let primaryImageSmall: String
    var id: Int { objectID }
}
