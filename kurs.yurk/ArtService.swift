import Foundation

struct ArtService {
    private let base = "https://collectionapi.metmuseum.org/public/collection"

    func searchIDs(query: String, highlightsOnly: Bool = false) async throws -> [Int] {
        var comps = URLComponents(string: "\(base)/v1.1/search")!
        var items = [URLQueryItem(name: "hasImages", value: "true")]
        if highlightsOnly { items.append(URLQueryItem(name: "isHighlight", value: "true")) }
        if !query.isEmpty { items.append(URLQueryItem(name: "q", value: query)) }
        comps.queryItems = items
        var request = URLRequest(url: comps.url!)
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(SearchResponse.self, from: data).objectIDs ?? []
    }

    func fetchDetail(id: Int) async throws -> ArtworkDetail {
        let url = URL(string: "\(base)/v1/objects/\(id)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(ArtworkDetail.self, from: data)
    }

    private func fetchArtwork(id: Int) async throws -> Artwork {
        let url = URL(string: "\(base)/v1/objects/\(id)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(Artwork.self, from: data)
    }

    private func loadArtworks(ids: [Int]) async throws -> [Artwork] {
        try await withThrowingTaskGroup(of: (Int, Artwork?).self) { group in
            for (index, id) in ids.enumerated() {
                group.addTask { (index, try? await fetchArtwork(id: id)) }
            }
            var result: [(Int, Artwork)] = []
            for try await (index, art) in group {
                if let art, !art.primaryImageSmall.isEmpty { result.append((index, art)) }
            }
            return result.sorted { $0.0 < $1.0 }.map { $0.1 }
        }
    }

    func search(query: String, limit: Int) async throws -> [Artwork] {
        let ids = Array(try await searchIDs(query: query).prefix(limit))
        return try await loadArtworks(ids: ids)
    }

    func popular(limit: Int) async throws -> [Artwork] {
        let ids = Array(try await searchIDs(query: "", highlightsOnly: true).shuffled().prefix(limit))
        return try await loadArtworks(ids: ids)
    }
}
