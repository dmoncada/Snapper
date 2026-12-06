import Foundation
import MapKit
import SwiftUI

struct RecordStoreToggle: View {
  @Environment(\.locale) private var locale

  let title: String

  var distance: Measurement<UnitLength>?
  var isUnavailable = false

  @Binding var isOn: Bool

  var body: some View {
    Toggle(isOn: $isOn) {
      Label {
        HStack(spacing: Spacing.xs) {
          Text(title)

          if let distance {
            Text(verbatim: "∙")
            Text(
              distance.formatted(
                .measurement(width: .narrow, usage: .road)
                  .locale(locale)
              )
            )
            .font(.zillaSlab(.caption).weight(.ultraLight))
          }

          if isUnavailable {
            Image(systemName: "exclamationmark.circle")
              .foregroundStyle(.secondary)
          }
        }
      } icon: {
        Image(systemName: "storefront")
      }
    }
    .toggleStyle(
      .titleAndIconBadge(
        labelStyle: .expand,
        appearance: isOn
          ? .highlighted
          : .default,
      )
    )
    .controlSize(.small)
    .imageScale(.small)
  }
}

#if DEBUG
#Preview {
  @Previewable @State var items = [
    (title: "Location 1", distance: 25.0, value: false),
    (title: "Location 2", distance: 50.0, value: false),
  ]

  ForEach(items.enumerated(), id: \.element.title) { index, item in
    RecordStoreToggle(
      title: item.title,
      distance: .meters(item.distance),
      isOn: Binding(
        get: { items[index].value },
        set: { items[index].value = $0 },
      ),
    )
  }
}
#endif
