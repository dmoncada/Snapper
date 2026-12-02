import Foundation

nonisolated struct WikipediaExtractDto: Codable, Hashable, Sendable {
  let url: URL
  let title: String
  let extract: String
  let extractMarkdown: String
}
