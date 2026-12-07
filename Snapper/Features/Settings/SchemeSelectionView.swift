import SwiftUI

struct SchemeSelectionView: View {
  @Binding var selection: ColorSchemePreference

  var body: some View {
    Form {
      ThemeSection(forceDivider: true) {
        ForEach(ColorSchemePreference.allCases) { option in
          Button {
            selection = option
          } label: {
            LabeledContent(option.resource) {
              Image(systemName: "checkmark")
                .opacity(selection == option ? 1 : 0)
                .foregroundStyle(.accent)
                .bold()
            }
            .contentShape(.rect)
          }
          .buttonStyle(.plain)
        }
      }
    }
    .formStyle(.custom)
  }
}

#if DEBUG
#Preview {
  @Previewable @State var selection: ColorSchemePreference = .dark

  SchemeSelectionView(selection: $selection)
    .preferredColorScheme(selection.colorScheme)
}
#endif
