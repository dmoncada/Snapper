import SwiftUI
import UIKit

extension View {
  func withNavigationBarAppearance() -> some View {
    background {
      NavigationBarAppearance()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }
}

struct NavigationBarAppearance: UIViewControllerRepresentable {
  @Environment(\.fontResolutionContext) private var fontContext
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  func makeUIViewController(context: Context) -> Controller {
    Controller()
  }

  func updateUIViewController(_ controller: Controller, context: Context) {
    controller.fontContext = fontContext
    controller.dynamicTypeSize = dynamicTypeSize
    controller.applyAppearance()
  }

  final class Controller: UIViewController {
    var fontContext: Font.Context?
    var dynamicTypeSize: DynamicTypeSize = .large

    override func viewIsAppearing(_ animated: Bool) {
      super.viewIsAppearing(animated)
      applyAppearance()
    }

    func applyAppearance() {
      guard
        let fontContext,
        let navigationController
      else { return }

      var ancestor = parent

      while let controller = ancestor {
        if navigationController.viewControllers.contains(where: { $0 === controller }) {
          let item = controller.navigationItem
          let bar = navigationController.navigationBar
          let standard = item.standardAppearance ?? bar.standardAppearance
          let scrollEdge = item.scrollEdgeAppearance ?? bar.scrollEdgeAppearance

          item.standardAppearance = styled(standard, in: fontContext)

          if let scrollEdge {
            item.scrollEdgeAppearance = styled(scrollEdge, in: fontContext)
          }

          break
        }

        ancestor = controller.parent
      }
    }

    private func styled(
      _ appearance: UINavigationBarAppearance,
      in context: Font.Context,
    ) -> UINavigationBarAppearance {
      let appearance = UINavigationBarAppearance(barAppearance: appearance)

      appearance.largeTitleTextAttributes[.font] =
        Font.zillaSlab(.largeTitle).bold().resolve(in: context).ctFont as UIFont

      appearance.largeSubtitleTextAttributes[.font] =
        Font.zillaSlab(.title3).resolve(in: context).ctFont as UIFont

      // The inline bar has to fit both lines alongside its toolbar buttons.
      appearance.titleTextAttributes[.font] = inlineFont(
        .zillaSlabBold,
        for: .headline,
        maximumPointSize: 20,
      )

      appearance.subtitleTextAttributes[.font] = inlineFont(
        .zillaSlabRegular,
        for: .caption,
        maximumPointSize: 16,
      )

      return appearance
    }

    private func inlineFont(
      _ font: CustomFont,
      for style: Font.TextStyle,
      maximumPointSize: CGFloat,
    ) -> UIFont? {
      guard let baseFont = UIFont(name: font.id, size: Font.baseSize(for: style)) else {
        return nil
      }

      let traits = UITraitCollection(
        preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize)
      )

      return UIFontMetrics(forTextStyle: .init(style))
        .scaledFont(
          for: baseFont,
          maximumPointSize: maximumPointSize,
          compatibleWith: traits,
        )
    }
  }
}
