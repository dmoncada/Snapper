import Foundation
import SwiftData

@Model
final class Summary: Identifiable {
  @Attribute(.unique)
  var id: UUID
  var url: URL
  var title: String
  var extract: String
  var fetchedAt: Date

  init(
    url: URL,
    title: String,
    extract: String,
    fetchedAt: Date = .now,
  ) {
    self.id = UUID()
    self.url = url
    self.title = title
    self.extract = extract
    self.fetchedAt = fetchedAt
  }
}
