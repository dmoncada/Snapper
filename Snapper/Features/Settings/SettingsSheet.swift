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
  private var openFirstResult = true

  //  @AppStorage(.storageKeys.autoLinkNearbyStore)
  //  private var autoLinkNearbyStore = true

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

  private var appVersion: String? {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
  }

  var body: some View {
    Form {
      ThemeSection(forceDivider: true) {
        Section(.Settings.sectionsThemeTitle) {
          navigationLink(resource(for: preference)) {
            SchemeSelectionView(selection: $preference)
              .navigationTitle(.Settings.sectionsThemeTitle)
              .navigationBarTitleDisplayMode(.inline)
              .containerBackground(.clear, for: .navigation)
              .withNavigationBarAppearance()
          }
        }
      }

      ThemeSection(forceDivider: true) {
        Section(.Settings.sectionsActivityTitle) {
          Toggle(isOn: $openFirstResult) {
            VStack(alignment: .leading) {
              Text(.Settings.sectionsActivityBarcodeLabel)
              Text(.Settings.sectionsActivityBarcodeCaption)
                .font(Typography.Content.caption)
                .foregroundStyle(.secondary)
            }
          }
          //          Toggle(isOn: $autoLinkNearbyStore) {
          //            VStack(alignment: .leading) {
          //              Text(.Settings.sectionsActivityAutolinkLabel)
          //              Text(.Settings.sectionsActivityAutolinkCaption)
          //                .font(Typography.Content.caption)
          //                .foregroundStyle(.secondary)
          //            }
          //          }
        }
        .toggleStyle(.checkmark(appearance: .highlighted))
        .imageScale(.small)
      }

      ThemeSection(forceDivider: true) {
        Section(.Settings.sectionsHelpTitle) {
          navigationLink(.Settings.sectionsHelpAbout) {
            Text("About")
          }

          if let feedbackUrl {
            link(.Settings.sectionsHelpFeedback, destination: feedbackUrl)
          }

          if let websiteUrl {
            link(.Settings.sectionsHelpPrivacy, destination: websiteUrl)
            link(.Settings.sectionsHelpTerms, destination: websiteUrl)
          }

          if let settingsUrl {
            link(.Settings.sectionsHelpLanguage, destination: settingsUrl)
          }
        }
      }

      VStack(alignment: .leading, spacing: 10) {
        if let version = appVersion {
          Text(.Settings.footerVersion(version: version))
        }
        Text(.Settings.footerLove)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .font(Typography.Section.footer)
      .foregroundStyle(.secondary)
    }
    .formStyle(.custom)
  }

  private func resource(for preference: ColorSchemePreference) -> LocalizedStringResource {
    preference == .system
      ? .Settings.sectionsThemeSystemAlt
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
    // .scrollBounceBehavior(.basedOnSize, axes: .vertical)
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
