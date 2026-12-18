import SwiftUI

enum AppStorageKeys {
  static let firstLaunch = "firstLaunch"
  static let colorScheme = "colorScheme"
  static let openFirstResult = "openFirstResult"
  static let autoLinkNearbyStore = "autoLinkNearbyStore"
  static let sortConfiguration = "sortConfiguration"
  static let mapMode = "mapMode"
}

extension String {
  static var storageKeys: AppStorageKeys.Type {
    AppStorageKeys.self
  }
}
