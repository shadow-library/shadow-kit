import Foundation
import Testing

@testable import ShadowSourceRules

@Suite("Design system source rules", TestTimeLimit.quick)
struct DesignRuleSourceTests {
  private static let repository = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardizedFileURL
  private static var userFacingText: Regex<(Substring, Substring)> {
    #/\b(?:Text|Label|Button|Toggle|Picker|TextField|Section|accessibilityLabel|accessibilityHint|accessibilityValue|navigationTitle|help)\(\s*"((?:[^"\\]|\\.)*)"/#
  }

  private static func shippedSources() throws -> [RuleSource] {
    try SourceRules.sources(in: repository, under: "Sources/ShadowDesignSystem") + SourceRules.sources(in: repository, under: "Sources/ShadowAppShell")
  }

  private static func words(_ literal: Substring) -> Bool {
    literal.replacing(#/\\u\{[0-9A-Fa-f]+\}/#, with: "").replacing(#/\\\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)/#, with: "").contains { $0.isLetter }
  }

  @Test("should draw glass only through the design system's glass layer")
  func shouldKeepGlassInTheGlassLayer() throws {
    let sources = try Self.shippedSources().filter { !$0.path.contains("ShadowDesignSystem/Glass/") }
    #expect(SourceRules.offenders(of: SourceRules.glass, in: sources) == [])
  }

  @Test("should use system materials only in the design system's glass layer")
  func shouldKeepMaterialsInTheGlassLayer() throws {
    let sources = try Self.shippedSources().filter { !$0.path.contains("ShadowDesignSystem/Glass/") }
    #expect(SourceRules.offenders(of: SourceRules.material, in: sources) == [])
  }

  @Test("should take every colour from a token")
  func shouldUseNoLiteralColour() throws {
    let sources = try Self.shippedSources().filter { !$0.path.contains("ShadowDesignSystem/Tokens/") }
    #expect(SourceRules.offenders(of: SourceRules.literalColour, in: sources) == [])
  }

  @Test("should ask only through the shared alerts, whose buttons read on an alert's glass")
  func shouldAskThroughSharedAlerts() throws {
    #expect(SourceRules.filesUsingSystemAlerts(in: try Self.shippedSources()) == [])
  }

  @Test("should ship no user-facing words in the design system")
  func shouldKeepTheDesignSystemFreeOfStrings() throws {
    let offenders = try SourceRules.sources(in: Self.repository, under: "Sources/ShadowDesignSystem").flatMap { source in
      source.code.matches(of: Self.userFacingText).filter { Self.words($0.output.1) }.map { "\(source.path): \($0.output.1)" }
    }
    #expect(offenders == [])
  }

  @Test("should recognise each kind of breach")
  func shouldRecogniseBreaches() {
    #expect(".glassEffect(.regular)".contains(SourceRules.glass))
    #expect(".background(.ultraThinMaterial)".contains(SourceRules.material))
    #expect(
      ".alert(\n  Text(\"Delete?\"), isPresented: $asks".contains(SourceRules.systemAlert) && ".confirmationDialog(title, isPresented: $asks".contains(SourceRules.systemAlert))
    #expect(!".shadowAlert(title, isPresented: $asks".contains(SourceRules.systemAlert) && !"badge: .alert(3)".contains(SourceRules.systemAlert))
    let colours = [
      "Color(red: 1, green: 0, blue: 0)", ".foregroundStyle(.white)", "Color.red", ".background(.white)", ".stroke(.black)", ".strokeBorder(.red)", ".border(.gray)",
      ".shadow(color: .black, radius: 2)", "flag ? .white : .black", "flag ? ShadowColor.accent : .black",
    ]
    for colour in colours { #expect(colour.contains(SourceRules.literalColour), "\(colour)") }
    for token in ["ShadowColor.textPrimary", ".background(ShadowColor.surfaceApp)", "flag ? .headline : .body", ".background(.clear)"] {
      #expect(!token.contains(SourceRules.literalColour), "\(token)")
    }
    let toolbar = "ShadowDesignSystem/Components/Navigation/ShadowToolbarItems.swift"
    #expect(!SourceRules.withoutExemptUses("button.buttonStyle(.glassProminent)", in: toolbar).contains(SourceRules.glass))
    #expect(SourceRules.withoutExemptUses("content.glassEffect(.regular)", in: toolbar).contains(SourceRules.glass))
    #expect(#"Text("Save")"#.firstMatch(of: Self.userFacingText).map { Self.words($0.output.1) } == true)
    #expect(#"Text("\(position(current)) · \(titles[current])")"#.firstMatch(of: Self.userFacingText).map { Self.words($0.output.1) } == false)
    #expect(SourceRules.withoutCommentsAndPreviews("a\n#Preview {\n  Text(\"x\")\n}\nb") == "a\n\n\n\nb")
  }
}
