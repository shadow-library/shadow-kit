import Foundation

public enum SourceRuleError: Error, Equatable {
  case noSources(String)
}

public struct RuleSource: Sendable {
  public let path: String
  /// Comment lines and previews are blanked, so line numbers still match the file.
  public let code: String

  public init(path: String, text: String) {
    self.path = path
    code = SourceRules.withoutExemptUses(SourceRules.withoutCommentsAndPreviews(text), in: path)
  }
}

/// The design rules every app and shared module is held to, read from source text because the compiler cannot express them.
public enum SourceRules {
  public static var glass: Regex<Substring> { #/\.glassEffect\(|GlassEffectContainer|\.glassEffectID\(|\.buttonStyle\(\.glass/# }
  public static var material: Regex<Substring> { #/\.(?:ultraThin|thin|regular|thick|ultraThick)Material\b|NSVisualEffectView|UIVisualEffectView|UIBlurEffect/# }
  public static var literalColour: Regex<Substring> {
    #/\bColor\(\s*(?:\.sRGB|\.displayP3|red:|white:|hue:)|\b(?:UI|NS)Color\(\s*(?:red:|white:|hue:|srgbRed:)|(?:\bColor|(?:foregroundStyle|foregroundColor|tint|fill|background|stroke|strokeBorder|border)\(\s*|\bcolor:\s*|\?\s*|\?\s*[\w.]+\s*:\s*)\.(?:red|blue|green|black|white|gray|orange|yellow|pink|purple|teal|indigo|mint|cyan|brown)\b|#colorLiteral/#
  }
  public static var systemAlert: Regex<Substring> { #/\b(?:alert|confirmationDialog)\([^{]*?isPresented:/# }
  public static var publicIdentifier: Regex<Substring> {
    #/\\\([^()]*(?:uuidString|lowercasedString|\.id|\.id\.description|[a-z]ID|[a-z]Id)\s*,\s*privacy:\s*\.public\s*\)/#
  }

  private static let exemptUses = [
    (file: "ShadowDesignSystem/Components/Navigation/ShadowToolbarItems.swift", use: ".buttonStyle(.glassProminent)"),
    (file: "ShadowAppShell/Sync/Keys/KeyCodeImage.swift", use: "CIImage(color: .white)"),
    (file: "ShadowDesignSystem/Components/Presentation/ShadowCommandPalette.swift", use: "colors: [.black, hasMoreBelow ? .clear : .black]"),
  ]
  private static let skipped: Set<String> = [".build", ".derived", "Derived", ".git"]

  /// Every Swift file under `folder`, which is relative to `repository`; a folder with none throws, so a renamed folder cannot pass unchecked.
  public static func sources(in repository: URL, under folder: String) throws -> [RuleSource] {
    // The enumerator may answer with a link such as `/var` resolved, so both sides are compared resolved.
    let base = repository.appending(path: folder).resolvingSymlinksInPath()
    let depth = base.pathComponents.count
    guard let enumerator = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil) else { throw SourceRuleError.noSources(folder) }
    var found: [RuleSource] = []
    while let url = enumerator.nextObject() as? URL {
      if skipped.contains(url.lastPathComponent) {
        enumerator.skipDescendants()
        continue
      }
      guard url.pathExtension == "swift" else { continue }
      let path = folder + "/" + url.resolvingSymlinksInPath().pathComponents.dropFirst(depth).joined(separator: "/")
      found.append(RuleSource(path: path, text: try String(contentsOf: url, encoding: .utf8)))
    }
    guard !found.isEmpty else { throw SourceRuleError.noSources(folder) }
    return found
  }

  public static func offenders(of pattern: Regex<Substring>, in sources: [RuleSource]) -> [String] {
    sources.flatMap { source in
      source.code.split(separator: "\n", omittingEmptySubsequences: false).enumerated().filter { $0.element.contains(pattern) }.map { "\(source.path):\($0.offset + 1)" }
    }
  }

  /// Matched over the whole file, since a call's arguments may span lines.
  public static func filesUsingSystemAlerts(in sources: [RuleSource]) -> [String] {
    sources.filter { !$0.path.hasSuffix("Presentation/ShadowAlert.swift") && $0.code.contains(systemAlert) }.map(\.path)
  }

  static func withoutExemptUses(_ code: String, in path: String) -> String {
    exemptUses.filter { path.hasSuffix($0.file) }.reduce(code) { $0.replacing($1.use, with: "") }
  }

  static func withoutCommentsAndPreviews(_ text: String) -> String {
    var kept: [Substring] = []
    var previewDepth: Int?
    for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
      let trimmed = line.drop { $0 == " " }
      if trimmed.hasPrefix("//") {
        kept.append("")
        continue
      }
      if previewDepth == nil && trimmed.hasPrefix("#Preview") { previewDepth = 0 }
      guard let depth = previewDepth else {
        kept.append(line)
        continue
      }
      let next = depth + line.count { $0 == "{" } - line.count { $0 == "}" }
      previewDepth = next <= 0 && line.contains("}") ? nil : next
      kept.append("")
    }
    return kept.joined(separator: "\n")
  }
}
