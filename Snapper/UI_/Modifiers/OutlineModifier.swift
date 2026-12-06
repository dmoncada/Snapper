import SwiftUI

struct OutlineModifier<
  Shape: InsettableShape,
  LineStyle: ShapeStyle,
>: ViewModifier {
  let shape: Shape
  let lineWidth: CGFloat
  let lineStyle: LineStyle

  func body(content: Content) -> some View {
    content
      .clipShape(shape)
      .overlay {
        shape
          .strokeBorder(
            lineStyle,
            lineWidth: lineWidth,
          )
      }
  }
}

extension View {
  func outline<
    Shape: InsettableShape,
    LineStyle: ShapeStyle,
  >(
    _ shape: Shape,
    lineWidth: CGFloat = LineWidth.md,
    lineStyle: LineStyle = .themeSeparator,
  ) -> some View {
    modifier(
      OutlineModifier(
        shape: shape,
        lineWidth: lineWidth,
        lineStyle: lineStyle,
      )
    )
  }
}

#if DEBUG
#Preview {
  VStack {
    Text("Angled")
      .padding()
      .outline(.rect)

    Text("Rounded")
      .padding()
      .outline(.rect(cornerRadius: 12))

    Text("Custom")
      .padding()
      .outline(
        .rect(cornerRadius: 20),
        lineWidth: 2,
        lineStyle: .red,
      )
  }
  .padding()
}
#endif
