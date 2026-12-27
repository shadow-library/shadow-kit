import ShadowCore
import ShadowDesignSystem
import SwiftUI

extension EnvironmentValues {
  @Entry fileprivate var isInSettingsWindow = false
}

extension View {
  /// For each pane of a Mac's Settings window, whose pages then bring a Back button of their own.
  public func settingsWindowPane() -> some View { environment(\.isInSettingsWindow, true) }

  /// For a page that a settings pane pushes.
  public func settingsWindowPage() -> some View { modifier(SettingsWindowPage()) }
}

/// macOS 27 puts a stack's Back button among the tabs of a Settings window, without a name, and pressing it does nothing.
private struct SettingsWindowPage: ViewModifier {
  @Environment(\.isInSettingsWindow) private var isInSettingsWindow
  @Environment(\.dismiss) private var dismiss

  func body(content: Content) -> some View {
    #if os(macOS)
      if isInSettingsWindow {
        content
          .navigationBarBackButtonHidden()
          .safeAreaInset(edge: .top, spacing: 0) { back }
      } else {
        content
      }
    #else
      content
    #endif
  }

  private var back: some View {
    Button {
      dismiss()
    } label: {
      Label {
        Text("Back", tableName: "SyncSettings", bundle: .module)
      } icon: {
        Image(systemName: "chevron.backward")
      }
    }
    .buttonStyle(.shadowPlain)
    .keyboardShortcut("[", modifiers: .command)
    .shellID(.settingsBack)
    .padding(.horizontal, Spacing.space4)
    .padding(.vertical, Spacing.space2)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(ShadowColor.surfaceApp)
  }
}
