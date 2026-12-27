import Foundation
import Testing

@testable import ShadowSourceRules

@Suite("Source rules")
struct SourceRulesTests {
  private static func repository(_ files: [String: String]) throws -> URL {
    let root = FileManager.default.temporaryDirectory.appending(path: "source-rules-\(UUID().uuidString)", directoryHint: .isDirectory)
    for (path, text) in files {
      let url = root.appending(path: path)
      try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      try text.write(to: url, atomically: true, encoding: .utf8)
    }
    return root
  }

  @Test("should name a breach by its path in the repository and its line")
  func shouldNameABreach() throws {
    let root = try Self.repository([
      "Apps/Sample/Sources/View.swift": "// Color.red\nText(name)\n  .foregroundStyle(.red)\n", "Apps/Sample/Sources/Derived/Made.swift": "Color.red\n",
    ])
    defer { try? FileManager.default.removeItem(at: root) }

    let sources = try SourceRules.sources(in: root, under: "Apps/Sample/Sources")

    #expect(SourceRules.offenders(of: SourceRules.literalColour, in: sources) == ["Apps/Sample/Sources/View.swift:3"])
  }

  @Test("should refuse a folder that holds no Swift source")
  func shouldRefuseAnEmptyFolder() throws {
    let root = try Self.repository(["Apps/Sample/README.md": "none"])
    defer { try? FileManager.default.removeItem(at: root) }

    #expect(throws: SourceRuleError.noSources("Apps/Sample")) { try SourceRules.sources(in: root, under: "Apps/Sample") }
  }
}
