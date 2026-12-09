import SwiftUI

enum ColorSchemePreference: String, CaseIterable, Identifiable {
  case system
  case light
  case dark

  var id: String {
    rawValue
  }

  var resource: LocalizedStringResource {
    switch self {
    case .system: .Settings.sectionsThemeSystem
    case .light: .Settings.sectionsThemeLight
    case .dark: .Settings.sectionsThemeDark
    }
  }

  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}
