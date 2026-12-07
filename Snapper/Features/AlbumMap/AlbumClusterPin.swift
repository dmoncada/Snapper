import SwiftUI

struct AlbumClusterPin: View {
  let count: Int
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Text(count, format: .number)
        .padding(Padding.xl)
        .font(Typography.Content.body.weight(.medium))
        .foregroundStyle(.themeOffWhite)
        .background(.tint, in: .circle)
    }
    .buttonStyle(.plain)
  }
}

#if DEBUG
#Preview {
  let columns = Array(
    repeating: GridItem(.flexible()),
    count: 3,
  )

  LazyVGrid(columns: columns) {
    ForEach(1 ... 9, id: \.self) { count in
      AlbumClusterPin(count: count) {}
    }

    Color.clear
    AlbumClusterPin(count: 0) {}
    Color.clear
  }
  .frame(maxWidth: 200)
}
#endif
