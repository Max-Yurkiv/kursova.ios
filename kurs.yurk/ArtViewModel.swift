import SwiftUI
import Combine

@MainActor
final class ArtViewModel: ObservableObject {
    @Published var query = ""
    @Published var artworks: [Artwork] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var favorites: [ArtworkDetail] = []
    @Published var infoMessage: String?
    @Published var showingPopular = false

    static let maxFavorites = 10
    private let service = ArtService()
    private let key = "myCollection"

    init() { loadFavorites() }

    func search() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { await loadPopular(); return }
        isLoading = true
        errorMessage = nil
        showingPopular = false
        do {
            artworks = try await service.search(query: q, limit: limit)
            if artworks.isEmpty { errorMessage = "Нічого не знайдено" }
        } catch {
            errorMessage = "Помилка мережі: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    private var limit: Int {
        let v = UserDefaults.standard.integer(forKey: "resultsLimit")
        return v == 0 ? 20 : v
    }

    func loadPopular() async {
        isLoading = true
        errorMessage = nil
        showingPopular = true
        do {
            artworks = try await service.popular(limit: limit)
        } catch {
            errorMessage = "Помилка мережі: \(error.localizedDescription)"
        }
        isLoading = false
    }

    func clearFavorites() {
        favorites = []
        saveFavorites()
    }

    func loadDetail(id: Int) async -> ArtworkDetail? {
        try? await service.fetchDetail(id: id)
    }

    // MARK: Моя Колекція (UserDefaults)
    func isFavorite(_ d: ArtworkDetail) -> Bool {
        favorites.contains { $0.objectID == d.objectID }
    }

    func toggleFavorite(_ d: ArtworkDetail) {
        if let i = favorites.firstIndex(where: { $0.objectID == d.objectID }) {
            favorites.remove(at: i)
        } else if favorites.count >= Self.maxFavorites {
            infoMessage = "Максимум \(Self.maxFavorites) творів у колекції"
            return
        } else {
            favorites.append(d)
        }
        saveFavorites()
    }

    private func saveFavorites() {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func loadFavorites() {
        if let data = UserDefaults.standard.data(forKey: key),
           let items = try? JSONDecoder().decode([ArtworkDetail].self, from: data) {
            favorites = items
        }
    }

    // MARK: Збереження у Фотогалерею
    func saveToGallery(_ d: ArtworkDetail) async {
        let urlString = d.primaryImage.isEmpty ? d.primaryImageSmall : d.primaryImage
        guard let url = URL(string: urlString) else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let image = UIImage(data: data) else { return }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            infoMessage = "Збережено у Фотогалерею"
        } catch {
            infoMessage = "Не вдалося зберегти зображення"
        }
    }
}
