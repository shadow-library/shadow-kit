import Foundation
import ShadowSourceRules
import Testing

@Suite("Log privacy", TestTimeLimit.quick)
struct LogPrivacyTests {
  private static let repository = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardizedFileURL

  @Test("should log no record, call, attempt, blob or key id as public text")
  func shouldLogNoIdentifierAsPublicText() throws {
    #expect(SourceRules.offenders(of: SourceRules.publicIdentifier, in: try SourceRules.sources(in: Self.repository, under: "Sources")) == [])
  }

  @Test("should find an identifier logged as public text")
  func shouldFindAnIdentifierLoggedAsPublicText() {
    #expect("call=\\(call.id.uuidString, privacy: .public)".contains(SourceRules.publicIdentifier))
    #expect("blob=\\(row.id.description, privacy: .public)".contains(SourceRules.publicIdentifier))
    #expect("key=\\(keyID, privacy: .public)".contains(SourceRules.publicIdentifier))
    #expect(!"call=\\(call.id.uuidString, privacy: .private(mask: .hash))".contains(SourceRules.publicIdentifier))
    #expect(!"code=\\(error.code, privacy: .public)".contains(SourceRules.publicIdentifier))
  }
}
