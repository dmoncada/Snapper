import SwiftUI

struct AlbumSingleAnnotation: View {
  let title: String
  let thumbnailUrl: URL?
  let action: () -> Void

  private let size: CGFloat = 52

  var body: some View {
    Button(action: action) {
      Group {
        if let thumbnailUrl {
          CachedImage(url: thumbnailUrl)
            .asThumbnail(size: size)
        } else {
          Image(systemName: "music.note")
            .frame(width: size, height: size)
            .foregroundStyle(.themePrimaryActive)
            .background(.themeSurface1)
        }
      }
      .outline(
        .circle,
        lineWidth: 3,
        lineStyle: .themePrimaryActive,
      )
      .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(Text(title))
  }
}

#if DEBUG
import CoreLocation
import MapKit

#Preview("Album markers on map") {
  let center: CLLocation = .newYork
  let single = center.coordinate.offset(longitude: -0.004)
  let cluster = center.coordinate.offset(longitude: +0.004)

  Map(initialPosition: center.position(across: .meters(1_600))) {
    let url = URL(string: "assets:///Album-12186161")

    Annotation("The Now Now", coordinate: single) {
      AlbumSingleAnnotation(title: "The Now Now", thumbnailUrl: url) {}
    }
    Annotation("6 Albums", coordinate: cluster) {
      AlbumClusterAnnotation(count: 6) {}
    }
  }
  .mapControlVisibility(.hidden)
}
#endif
