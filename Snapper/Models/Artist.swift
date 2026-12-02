import Foundation
import SwiftData

@Model
final class Artist {
  @Attribute(.unique)
  var discogsId: Int
  var name: String
  var altName: String?
  var thumbnailUrl: URL?

  var albums: [Album] = []

  @Relationship(deleteRule: .cascade)
  var summary: Summary?

  init(
    discogsId: Int,
    name: String,
    altName: String?,
    thumbnailUrl: URL?,
  ) {
    self.discogsId = discogsId
    self.name = name
    self.altName = altName
    self.thumbnailUrl = thumbnailUrl
  }
}
