import SwiftUI

extension Image {
  func asThumbnail(size: CGFloat = 64) -> some View {
    self
      .resizable()
      .scaledToFill()
      .frame(width: size, height: size)
  }
}

extension View {
  func asThumbnail(size: CGFloat = 64) -> some View {
    self
      .scaledToFill()
      .frame(width: size, height: size)
  }

  func asThumbnail<S: InsettableShape>(
    size: CGFloat = 64,
    outline: S,
    lineWidth: CGFloat = LineWidth.sm,
    lineStyle: some ShapeStyle = .themeSeparator,
  ) -> some View {
    self
      .asThumbnail(size: size)
      .modifier(
        OutlineModifier(
          shape: outline,
          lineWidth: lineWidth,
          lineStyle: lineStyle,
        )
      )
  }
}

#if DEBUG
private struct RemoteImage<
  Content: View,
  Placeholder: View,
>: View {
  let url: URL?

  @ViewBuilder let content: (Image) -> Content
  @ViewBuilder let placeholder: () -> Placeholder

  init(
    url: URL?,
    @ViewBuilder content: @escaping (Image) -> Content,
    @ViewBuilder placeholder: @escaping () -> Placeholder = {
      ProgressView()
    },
  ) {
    self.url = url
    self.content = content
    self.placeholder = placeholder
  }

  var body: some View {
    AsyncImage(url: url) { phase in
      switch phase {
      case .success(let image):
        content(image)

      case .empty, .failure:
        placeholder()

      @unknown default:
        placeholder()
      }
    }
  }
}

private struct TestThumbnailModifier: View {
  private let urls = [
    "https://picsum.photos/id/1011/200",
    "https://picsum.photos/id/1012/200",
    "https://picsum.photos/id/1025/200",
    "https://picsum.photos/id/1015/200",
    "https://picsum.photos/id/1005/200",
    "https://picsum.photos/id/1001/200",
  ]
  .compactMap(URL.init(string:))

  var body: some View {
    VStack {
      Section("No Outline") {
        HStack {
          RemoteImage(url: urls[0]) { image in
            image.asThumbnail()
          }

          RemoteImage(url: urls[1]) { image in
            image.asThumbnail(size: 80).clipShape(.rect(cornerRadius: 8))
          }
        }
      }

      Section("With Outline") {
        HStack {
          RemoteImage(url: urls[2]) { image in
            image.asThumbnail(outline: .rect)
          }

          RemoteImage(url: urls[3]) { image in
            image.asThumbnail(size: 80, outline: .rect(cornerRadius: 8))
          }
        }
      }

      Section("Fully Rounded") {
        HStack {
          RemoteImage(url: urls[4]) { image in
            image.asThumbnail(outline: .circle)
          }

          RemoteImage(url: urls[5]) { image in
            image.asThumbnail(size: 80, outline: .circle)
          }
        }
      }
    }
    .padding()
  }
}

#Preview {
  TestThumbnailModifier()
}
#endif
