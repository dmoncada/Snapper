import SwiftUI

nonisolated enum Padding {
  static let sm: CGFloat = 4
  static let md: CGFloat = 6
  static let lg: CGFloat = 8
  static let xl: CGFloat = 16
  static let xxl: CGFloat = 24
  static let xxxl: CGFloat = 32
}

nonisolated enum Spacing {
  static let xs: CGFloat = 4
  static let sm: CGFloat = 8
  static let md: CGFloat = 16
  static let lg: CGFloat = 24
  static let xl: CGFloat = 32
}

nonisolated enum Radius {
  static let sm: CGFloat = 4
  static let md: CGFloat = 8
  static let lg: CGFloat = 16
  static var badge: CGFloat { sm }
}

nonisolated enum LineWidth {
  static let sm: CGFloat = 1
  static let md: CGFloat = 2
  static let lg: CGFloat = 4
  static var hairline: CGFloat { sm }
}

enum Typography {
  enum Title {
    static let lg: Font = .zillaSlab(.title).bold()
    static let md: Font = .zillaSlab(.title2).bold()
    static let sm: Font = .zillaSlab(.title3).bold()
    static let xs: Font = .zillaSlab(.headline).bold()
  }

  enum Subtitle {
    static let lg: Font = .apfelGrotezk(.title3).weight(.medium)
    static let md: Font = .apfelGrotezk(.headline).weight(.medium)
    static let sm: Font = .apfelGrotezk(.subheadline).weight(.medium)
    static let xs: Font = .apfelGrotezk(.caption).weight(.medium)
  }

  enum Content {
    static let lg: Font = .apfelGrotezk(.title3)
    static let md: Font = .apfelGrotezk(.body)
    static let sm: Font = .apfelGrotezk(.caption)

    static var body: Font { md }
    static var caption: Font { sm }
  }

  enum Footer {
    static let md: Font = .zillaSlab(.footnote)
  }

  struct HierarchicalPair {
    let level1: Font
    let level2: Font
  }

  enum Album {
    static let largeHeading = HierarchicalPair(
      level1: Title.lg,
      level2: Subtitle.lg,
    )

    static let heading = HierarchicalPair(
      level1: Title.xs,
      level2: Subtitle.sm,
    )
  }

  enum Unavailable {
    static let content = HierarchicalPair(
      level1: Title.md,
      level2: Content.lg,
    )
  }

  enum Section {
    static let header = HierarchicalPair(
      level1: Title.sm,
      level2: Subtitle.xs,
    )

    static let footer = Footer.md
  }

  enum Button {
    static let label = Content.lg
  }

  enum Badge {
    static func `for`(_ size: ControlSize) -> Font {
      .zillaSlab(.fromControlSize(size)).bold()
    }
  }
}
