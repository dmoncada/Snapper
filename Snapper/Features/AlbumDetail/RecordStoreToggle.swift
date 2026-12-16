import SwiftUI

struct RecordStoreToggle: View {
  @Environment(\.locale) private var locale

  @ScaledMetric(relativeTo: .body) private var scaledWidth = 180

  let title: LocalizedStringResource

  var distance: Measurement<UnitLength>?

  @Binding var isOn: Bool

  var body: some View {
    Toggle(isOn: $isOn) {
      Label {
        HStack(spacing: Spacing.xs) {
          Text(title)
            .frame(maxWidth: scaledWidth)

          if let distance {
            Group {
              Text(verbatim: "∙")
              Text(
                distance.formatted(
                  .measurement(width: .narrow, usage: .road)
                    .locale(locale)
                )
              )
            }
            .fontWeight(.ultraLight)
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
      title: .string(item.title),
      distance: .meters(item.distance),
      isOn: Binding(
        get: { items[index].value },
        set: { items[index].value = $0 },
      ),
    )
  }
}
#endif
