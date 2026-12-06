import SwiftUI
import UIKit

extension View {
  func withSheetBackgroundMaterial(
    _ style: UIBlurEffect.Style = .systemUltraThinMaterial
  ) -> some View {
    frame(
      maxWidth: .infinity,
      maxHeight: .infinity,
    )
    .background {
      SheetBackgroundMaterialModifier(style: style)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }
}

private struct SheetBackgroundMaterialModifier: UIViewControllerRepresentable {
  let style: UIBlurEffect.Style

  func makeUIViewController(context: Context) -> Controller {
    Controller()
  }

  func updateUIViewController(_ controller: Controller, context: Context) {
    controller.style = style
  }

  final class Controller: UIViewController {
    private let materialView = UIVisualEffectView()

    var style: UIBlurEffect.Style? {
      didSet {
        if style != oldValue {
          applyBackgroundEffect()
        }
      }
    }

    override func loadView() {
      view = materialView
    }

    override func viewIsAppearing(_ animated: Bool) {
      super.viewIsAppearing(animated)
      applyBackgroundEffect()
    }

    private func applyBackgroundEffect() {
      guard let style else { return }

      var ancestor = parent

      while let controller = ancestor {
        if let sheet = controller.presentationController as? UISheetPresentationController {
          let blur = UIBlurEffect(style: style)
          let effect: UIVisualEffect

          if sheet.detents.count == 1, sheet.detents.first?.identifier == .large {
            // UIKit shows the large detent's backdrop before its content finishes sliding in.
            // Keep the blur in the moving content and make the native surface transparent.
            effect = UIColorEffect(color: .clear)
            sheet.presentedViewController.viewIfLoaded?.backgroundColor = .clear
            sheet.backgroundEffect = effect
            materialView.effect = blur
          } else {
            // Partial and resizable sheets use the native detent background animation.
            effect = blur
            materialView.effect = nil
          }

          for detent in sheet.detents {
            detent.backgroundEffect = effect
          }

          break
        }

        ancestor = controller.parent
      }
    }
  }
}

#if DEBUG
private struct TestSheetBackgroundMaterialModifier: View {
  @State private var showMedium = false
  @State private var showLarge = false

  var body: some View {
    VStack {
      Button {
        showMedium.toggle()
      } label: {
        Text("Show medium")
          .padding()
      }

      Button {
        showLarge.toggle()
      } label: {
        Text("Show large")
          .padding()
      }
    }
    .buttonStyle(.borderedProminent)
    .sheet(isPresented: $showMedium) {
      NavigationStack {
        Text("Medium")
          .containerBackground(.clear, for: .navigation)
      }
      .presentationDetents([.medium, .large])
      .withSheetBackgroundMaterial()
    }
    .sheet(isPresented: $showLarge) {
      Text("Large")
        .presentationDetents([.large])
        .withSheetBackgroundMaterial()
    }
  }
}

#Preview {
  TestSheetBackgroundMaterialModifier()
}
#endif
