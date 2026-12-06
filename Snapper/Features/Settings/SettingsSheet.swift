import SwiftUI

struct SettingsSheet: View {
  var body: some View {
    NavigationStack {
      SettingsView()
        .navigationTitle(.Settings.title)
        .navigationBarTitleDisplayMode(.inline)
        .containerBackground(.clear, for: .navigation)
        .withNavigationBarAppearance()
        .withCloseButton()
    }
  }
}

private struct SettingsView: View {
  @AppStorage(.storageKeys.colorScheme)
  private var preference: ColorSchemePreference = .system

  @AppStorage(.storageKeys.openFirstResult)
  private var openFirstResult = false

  @AppStorage(.storageKeys.autoLinkNearbyStore)
  private var autoLinkNearbyStore = false

  private let websiteUrl = URL(string: "https://musicsnap.dmoncada.net")
  private let settingsUrl = URL(string: UIApplication.openSettingsURLString)

  private var feedbackUrl: URL? {
    var components = URLComponents()
    components.scheme = "mailto"
    components.path = "david@dmoncada.net"
    components.queryItems = [
      URLQueryItem(
        name: "subject",
        value: "Musicsnap Feedback",
      )
    ]
    return components.url
  }

  var body: some View {
    Form {
      ThemeSection(forceDivider: true) {
        Section("Appearance") {
          navigationLink(resource(for: preference)) {
            SchemeSelectionView(selection: $preference)
              .navigationTitle(.Settings.themeTitle)
              .navigationBarTitleDisplayMode(.inline)
              .containerBackground(.clear, for: .navigation)
              .withNavigationBarAppearance()
          }
        }
      }

      ThemeSection(forceDivider: true) {
        Section("Activity") {
          Group {
            Toggle(isOn: $openFirstResult) {
              VStack(alignment: .leading) {
                Text("Open first barcode result")
                Text("Show details right after scanning barcode")
                  .font(.gillSans(.subheadline))
                  .foregroundStyle(.secondary)
              }
            }
            Toggle(isOn: $autoLinkNearbyStore) {
              VStack(alignment: .leading) {
                Text("Auto link to nearby store")
                Text("Associate with the closest record store")
                  .font(.gillSans(.subheadline))
                  .foregroundStyle(.secondary)
              }
            }
          }
          .font(.gillSans(.body))
        }
      }

      ThemeSection(forceDivider: true) {
        Section("Help") {
          navigationLink("About") {
            Text("About")
          }

          if let feedbackUrl {
            link("Feedback", destination: feedbackUrl)
          }

          if let websiteUrl {
            link("Privacy Policy", destination: websiteUrl)
            link("Terms of Service", destination: websiteUrl)
          }

          if let settingsUrl {
            link("Language and Permissions", destination: settingsUrl)
          }
        }
      }

      VStack(alignment: .leading, spacing: 10) {
        Text("Musicsnap for iOS v1.0 (ds2f01bc)")
        Text("Made for the ❤️ of 🎵 in 🇲🇽")
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .font(.zillaSlab(.footnote))
      .foregroundStyle(.secondary)
    }
    .formStyle(.custom)
  }

  private func resource(for preference: ColorSchemePreference) -> LocalizedStringResource {
    preference == .system
      ? .Settings.themeSystemAlt
      : preference.resource
  }

  private func navigationLink(
    _ title: LocalizedStringResource,
    @ViewBuilder destination: () -> some View,
  ) -> some View {
    NavigationLink {
      destination()
    } label: {
      LabeledContent(title) {
        Image(systemName: "chevron.right")
      }
      .font(.gillSans(.body))
    }
  }

  private func link(
    _ title: LocalizedStringResource,
    destination: URL,
  ) -> some View {
    Link(destination: destination) {
      LabeledContent(title) {
        Image(systemName: "arrow.up.right")
      }
      .font(.gillSans(.body))
    }
  }
}

struct CustomFormStyle: FormStyle {
  func makeBody(configuration: Configuration) -> some View {
    ScrollView(.vertical) {
      VStack(alignment: .leading, spacing: Spacing.lg) {
        configuration.content
      }
      .frame(
        maxWidth: .infinity,
        maxHeight: .infinity,
        alignment: .topLeading,
      )
      .padding(Padding.xl)
    }
    .scrollBounceBehavior(.basedOnSize, axes: .vertical)
  }
}

extension FormStyle where Self == CustomFormStyle {
  static var custom: CustomFormStyle {
    .init()
  }
}

#if DEBUG
#Preview {
  @Previewable @AppStorage(.storageKeys.colorScheme)
  var preference: ColorSchemePreference = .system

  @Previewable @Environment(\.colorScheme) var systemScheme

  @Previewable @State var isPresented = true

  Button("Open settings") {
    isPresented = true
  }
  .sheet(isPresented: $isPresented) {
    SettingsSheet()
      .preferredColorScheme(preference.colorScheme ?? systemScheme)
      .withSheetBackgroundMaterial()
  }
  .preferredColorScheme(preference.colorScheme)
  .buttonStyle(.borderedProminent)
}
#endif
