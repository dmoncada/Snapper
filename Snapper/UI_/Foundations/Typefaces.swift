import SwiftUI

enum CustomFont: String, CaseIterable, Identifiable {
  case apfelGrotezkRegular = "ApfelGrotezk-Regular"

  case zillaSlabRegular = "ZillaSlab-Regular"
  case zillaSlabItalic = "ZillaSlab-Italic"
  case zillaSlabBold = "ZillaSlab-Bold"
  case zillaSlabBoldItalic = "ZillaSlab-BoldItalic"

  var id: String { rawValue }
}

#if canImport(AppKit)
typealias PlatformFont = NSFont
#elseif canImport(UIKit)
typealias PlatformFont = UIFont
#endif

extension PlatformFont.TextStyle {
  init(_ textStyle: Font.TextStyle) {
    switch textStyle {
    case .largeTitle:
      #if os(tvOS)
      self = .title1
      #else
      self = .largeTitle
      #endif
    case .title:
      self = .title1
    case .title2:
      self = .title2
    case .title3:
      self = .title3
    case .headline:
      self = .headline
    case .subheadline:
      self = .subheadline
    case .body:
      self = .body
    case .callout:
      self = .callout
    case .footnote:
      self = .footnote
    case .caption:
      self = .caption1
    case .caption2:
      self = .caption2
    #if os(visionOS)
    case .extraLargeTitle:
      self = .extraLargeTitle
    case .extraLargeTitle2:
      self = .extraLargeTitle2
    #endif
    @unknown default:
      self = .body
    }
  }
}

extension Font {
  static func custom(_ fontName: String, _ textStyle: Font.TextStyle) -> Font {
    .custom(fontName, size: baseSize(for: textStyle), relativeTo: textStyle)
  }

  static func custom(_ font: CustomFont, _ textStyle: Font.TextStyle) -> Font {
    .custom(font.id, size: baseSize(for: textStyle), relativeTo: textStyle)
  }

  static func baseSize(for textStyle: Font.TextStyle) -> CGFloat {
    #if canImport(AppKit)
    NSFontDescriptor
      .preferredFontDescriptor(forTextStyle: .init(textStyle))
      .pointSize

    #else
    UIFontDescriptor
      .preferredFontDescriptor(
        withTextStyle: .init(textStyle),
        compatibleWith: UITraitCollection(preferredContentSizeCategory: .large),
      )
      .pointSize
    #endif
  }
}

extension Font {
  static func apfelGrotezk(_ textStyle: Font.TextStyle) -> Font {
    .custom(.apfelGrotezkRegular, textStyle)
  }

  static func zillaSlab(_ textStyle: Font.TextStyle) -> Font {
    .custom(.zillaSlabRegular, textStyle)
  }
}

#if DEBUG
private func installedFontNames(matching queries: [String]) -> [String] {
  #if canImport(AppKit)
  let installed = NSFontManager.shared.availableFonts
  #elseif canImport(UIKit)
  let installed = PlatformFont.familyNames
    .flatMap(PlatformFont.fontNames(forFamilyName:))
  #endif

  return
    installed
    .filter { font in
      queries.isEmpty || queries.contains { font.localizedStandardContains($0) }
    }
    .sorted()
}

private struct InstalledFontsList: View {
  init(filters: [String] = []) {
    self.filters = filters
  }

  private let filters: [String]

  @State private var searchText = ""

  private var typefaces: [String] {
    installedFontNames(matching: filters)
  }

  private var filtered: [String] {
    if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      return typefaces
    }

    return typefaces.filter {
      $0.localizedStandardContains(searchText)
    }
  }

  var body: some View {
    let typefaces = filtered

    NavigationStack {
      List(typefaces, id: \.self) { name in
        Text(name)
          .font(.custom(name, size: 32, relativeTo: .title))
          .lineLimit(1)
      }
      .navigationTitle("Typefaces")
      .navigationSubtitle("\(typefaces.count) typefaces")
      .searchable(text: $searchText)
    }
  }
}

private struct FontSpecimenView: View {
  private enum Typeface: String, CaseIterable, Identifiable {
    case apfel = "Apfel"
    case zilla = "Zilla Slab"

    var id: String { rawValue }

    var font: CustomFont {
      switch self {
      case .apfel: .apfelGrotezkRegular
      case .dm: .dmSansRegular
      case .zilla: .zillaSlabRegular
      }
    }
  }

  @State private var selection: Typeface = .zilla

  private let specimen = "Whereas recognition of the inherent dignity"

  var body: some View {
    NavigationStack {
      List {
        let font = selection.font

        text(
          .custom(font, .title),
          caption: "\(selection.id)",
        )
        text(
          .custom(font, .title).italic(),
          caption: "\(selection.id) Italic",
        )
        text(
          .custom(font, .title).bold(),
          caption: "\(selection.id) Bold",
        )
        text(
          .custom(font, .title).bold().italic(),
          caption: "\(selection.id) Bold Italic",
        )
      }
      .navigationTitle("Specimens")
      .toolbar {
        ToolbarItem(placement: .automatic) {
          Picker("Typeface", selection: $selection) {
            ForEach(Typeface.allCases) { typeface in
              Text(typeface.rawValue)
                .tag(typeface)
            }
          }
          .pickerStyle(.menu)
        }
      }
    }
  }

  private func text(_ font: Font, caption: String) -> some View {
    VStack(alignment: .leading) {
      Text(specimen)
        .font(font)
        .lineLimit(1)

      Text(caption)
        .font(.caption)
        .foregroundStyle(.blue)
    }
  }
}

#Preview("Installed", traits: .landscapeLeft) {
  InstalledFontsList()
}
#Preview("Custom") {
  InstalledFontsList(filters: CustomFont.allCases.map(\.id))
}
#Preview("Specimens") {
  FontSpecimenView()
}
#endif
