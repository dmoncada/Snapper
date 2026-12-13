import SwiftUI

struct ProgressRing: View {
  @State private var fraction = 1.0
  @State private var emptyingId: UUID?

  let isActive: Bool
  let progress: Double
  let animation: Animation?
  var strokeStyle: StrokeStyle?

  private static let defaultStyle = StrokeStyle(
    lineWidth: LineWidth.md,
    lineCap: .round,
  )

  var body: some View {
    let elapsed =
      isActive && emptyingId == nil
      ? progress
      : nil

    Circle()
      .trim(from: 0, to: fraction)
      .stroke(.primary, style: strokeStyle ?? Self.defaultStyle)
      .rotationEffect(.degrees(-90))
      .onChange(of: isActive, initial: true, onActiveChange)
      .onChange(of: elapsed) { onElapsedChange(elapsed) }
  }

  private func onActiveChange() {
    if isActive {
      let id = UUID()
      emptyingId = id

      withAnimation(animation) {
        fraction = 0
      } completion: {
        if emptyingId == id {
          emptyingId = nil
        }
      }
    } else {
      emptyingId = nil

      withAnimation(animation) {
        fraction = 1
      }
    }
  }

  private func onElapsedChange(_ elapsed: Double?) {
    if let elapsed, emptyingId == nil {
      fraction = elapsed
    }
  }
}
