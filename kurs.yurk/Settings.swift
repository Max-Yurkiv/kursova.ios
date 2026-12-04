import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "Системна"
        case .light: return "Світла"
        case .dark: return "Темна"
        }
    }
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AppFont: String, CaseIterable, Identifiable {
    case standard, serif, rounded, monospaced
    var id: String { rawValue }
    var title: String {
        switch self {
        case .standard: return "Стандартний"
        case .serif: return "З засічками"
        case .rounded: return "Заокруглений"
        case .monospaced: return "Моноширинний"
        }
    }
    var design: Font.Design {
        switch self {
        case .standard: return .default
        case .serif: return .serif
        case .rounded: return .rounded
        case .monospaced: return .monospaced
        }
    }
}

enum TextSize: String, CaseIterable, Identifiable {
    case small, medium, large
    var id: String { rawValue }
    var title: String {
        switch self {
        case .small: return "Малий"
        case .medium: return "Звичайний"
        case .large: return "Великий"
        }
    }
    var size: DynamicTypeSize {
        switch self {
        case .small: return .small
        case .medium: return .large
        case .large: return .xxxLarge
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var vm: ArtViewModel
    @AppStorage("theme") private var theme = AppTheme.system.rawValue
    @AppStorage("font") private var font = AppFont.standard.rawValue
    @AppStorage("textSize") private var textSize = TextSize.medium.rawValue
    @AppStorage("resultsLimit") private var resultsLimit = 20
    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Вигляд") {
                    Picker("Тема", selection: $theme) {
                        ForEach(AppTheme.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Шрифт", selection: $font) {
                        ForEach(AppFont.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    Picker("Розмір тексту", selection: $textSize) {
                        ForEach(TextSize.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Пошук") {
                    Stepper("Результатів: \(resultsLimit)", value: $resultsLimit, in: 10...50, step: 10)
                }
                Section("Колекція") {
                    Button("Очистити колекцію", role: .destructive) { confirmClear = true }
                        .disabled(vm.favorites.isEmpty)
                }
                Section("Про застосунок") {
                    LabeledContent("Джерело", value: "The Met Collection API")
                    LabeledContent("Версія", value: "1.0")
                }
            }
            .appTitle("Налаштування")
            .confirmationDialog("Видалити всі твори з колекції?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Видалити", role: .destructive) { vm.clearFavorites() }
            }
        }
    }
}

struct AppTitle: ViewModifier {
    let title: String
    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(.title2.bold())
                }
            }
    }
}

extension View {
    func appTitle(_ title: String) -> some View {
        modifier(AppTitle(title: title))
    }
}
