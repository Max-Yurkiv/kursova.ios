import SwiftUI

struct ContentView: View {
    @StateObject private var vm = ArtViewModel()
    @AppStorage("theme") private var theme = AppTheme.system.rawValue
    @AppStorage("font") private var font = AppFont.standard.rawValue
    @AppStorage("textSize") private var textSize = TextSize.medium.rawValue

    var body: some View {
        TabView {
            SearchView()
                .tabItem { Label("Пошук", systemImage: "magnifyingglass") }
            CollectionView()
                .tabItem { Label("Моя Колекція", systemImage: "heart.fill") }
            SettingsView()
                .tabItem { Label("Налаштування", systemImage: "gearshape") }
        }
        .environmentObject(vm)
        .preferredColorScheme(AppTheme(rawValue: theme)?.scheme)
        .fontDesign(AppFont(rawValue: font)?.design)
        .dynamicTypeSize(TextSize(rawValue: textSize)?.size ?? .large)
        .alert("Увага", isPresented: Binding(
            get: { vm.infoMessage != nil },
            set: { if !$0 { vm.infoMessage = nil } })
        ) { Button("OK", role: .cancel) {} } message: { Text(vm.infoMessage ?? "") }
    }
}

struct SearchView: View {
    @EnvironmentObject var vm: ArtViewModel

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading {
                    ProgressView("Завантаження...")
                } else if let err = vm.errorMessage {
                    Text(err).foregroundColor(.secondary)
                } else {
                    List(vm.artworks) { art in
                        NavigationLink(value: art) {
                            ArtRow(title: art.title, artist: art.artistDisplayName, imageURL: art.primaryImageSmall)
                        }
                    }
                }
            }
            .appTitle(vm.showingPopular ? "Популярні" : "Результати")
            .navigationDestination(for: Artwork.self) { DetailView(id: $0.objectID) }
            .searchable(text: $vm.query, prompt: "Наприклад: sunflowers")
            .onSubmit(of: .search) { Task { await vm.search() } }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if vm.showingPopular {
                        Button { Task { await vm.loadPopular() } } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
            .task { if vm.artworks.isEmpty { await vm.loadPopular() } }
            .onChange(of: vm.query) { newValue in
                if newValue.isEmpty && !vm.showingPopular {
                    Task { await vm.loadPopular() }
                }
            }
        }
    }
}

struct ArtRow: View {
    let title: String
    let artist: String
    let imageURL: String

    var body: some View {
        HStack {
            AsyncImage(url: URL(string: imageURL)) { img in
                img.resizable().scaledToFill()
            } placeholder: { Color.gray.opacity(0.2) }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            VStack(alignment: .leading) {
                Text(title).font(.headline).lineLimit(2)
                Text(artist.isEmpty ? "Невідомий автор" : artist)
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    }
}

struct DetailView: View {
    @EnvironmentObject var vm: ArtViewModel
    @Environment(\.verticalSizeClass) var vSize
    let id: Int
    @State private var detail: ArtworkDetail?

    var body: some View {
        Group {
            if let d = detail {
                if vSize == .compact {
                    HStack(alignment: .top) {
                        image(d).frame(maxWidth: .infinity)
                        ScrollView { info(d).padding() }
                    }
                    .padding(.horizontal)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            image(d)
                            info(d)
                        }
                        .padding()
                    }
                }
            } else {
                ProgressView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { detail = await vm.loadDetail(id: id) }
    }

    @ViewBuilder
    private func image(_ d: ArtworkDetail) -> some View {
        AsyncImage(url: URL(string: d.primaryImage.isEmpty ? d.primaryImageSmall : d.primaryImage)) { img in
            img.resizable().scaledToFit()
        } placeholder: { ProgressView().frame(height: 200) }
    }

    @ViewBuilder
    private func info(_ d: ArtworkDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(d.title).font(.title2).bold().fixedSize(horizontal: false, vertical: true)
            Text("Автор: \(d.artistDisplayName.isEmpty ? "Невідомо" : d.artistDisplayName)")
                .fixedSize(horizontal: false, vertical: true)
            Text("Дата створення: \(d.objectDate.isEmpty ? "Невідомо" : d.objectDate)")
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 30) { favButton(d); galleryButton(d) }
                VStack(spacing: 12) { favButton(d); galleryButton(d) }
            }
        }
    }

    private func favButton(_ d: ArtworkDetail) -> some View {
        Button { vm.toggleFavorite(d) } label: {
            Label(vm.isFavorite(d) ? "Видалити" : "У колекцію",
                  systemImage: vm.isFavorite(d) ? "heart.slash" : "heart")
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
    }

    private func galleryButton(_ d: ArtworkDetail) -> some View {
        Button { Task { await vm.saveToGallery(d) } } label: {
            Label("У галерею", systemImage: "square.and.arrow.down")
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }
}

struct CollectionView: View {
    @EnvironmentObject var vm: ArtViewModel

    var body: some View {
        NavigationStack {
            Group {
                if vm.favorites.isEmpty {
                    Text("Колекція порожня").foregroundColor(.secondary)
                } else {
                    List(vm.favorites) { d in
                        HStack {
                            Button {
                                withAnimation { vm.toggleFavorite(d) }
                            } label: {
                                Image(systemName: "heart.fill").foregroundColor(.red).font(.title3)
                            }
                            .buttonStyle(.borderless)
                            NavigationLink(value: d) {
                                ArtRow(title: d.title, artist: d.artistDisplayName, imageURL: d.primaryImageSmall)
                            }
                        }
                    }
                }
            }
            .appTitle("Моя Колекція")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(vm.favorites.count)/\(ArtViewModel.maxFavorites)")
                        .foregroundColor(.secondary)
                }
            }
            .navigationDestination(for: ArtworkDetail.self) { DetailView(id: $0.objectID) }
        }
    }
}

