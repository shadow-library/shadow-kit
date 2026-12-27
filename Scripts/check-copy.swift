import Foundation

struct Entry {
  let catalog: String
  let value: String
  let isShell: Bool
}

let britishSpellings =
  #"\b(?:cancell(?:ed|ing)|categoris(?:e|ed|es|ing)|uncategorised|organis(?:e|ed|es|ing|ation)|summaris(?:e|ed|es|ing)|finalis(?:e|ed|es|ing)|"#
  + #"recognis(?:e|ed|es|ing)|authoris(?:e|ed|es|ing|ation)|synchronis(?:e|ed|es|ing|ation)|customis(?:e|ed|es|ing|ation)|analys(?:e|ed|ing)|"#
  + #"catalogue[sd]?|colour(?:s|ed|ful)?|favourites?|behaviours?|licences?|centre[sd]?|towards|travell(?:ed|ing|er)|labell(?:ed|ing)|"#
  + #"modell(?:ed|ing)|neighbours?|honours?|judgement|whilst|amongst|grey)\b"#

/// The shell's catalogs always come along, so an app's labels are held to the shell's spelling from any repository.
let shell = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Sources/ShadowAppShell/Resources").standardizedFileURL
let catalogRoots = ["Apps", "Packages"]

func values(in node: Any) -> [String] {
  guard let object = node as? [String: Any] else { return [] }
  return object.flatMap { key, child -> [String] in
    if key == "stringUnit", let value = (child as? [String: Any])?["value"] as? String { return [value] }
    return values(in: child)
  }
}

func catalogs(under directory: URL) -> [URL] {
  let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
  return (enumerator?.allObjects as? [URL] ?? []).filter { $0.pathExtension == "xcstrings" }.map(\.standardizedFileURL).sorted { $0.path < $1.path }
}

func entries(of catalog: URL, under root: URL) throws -> [Entry] {
  let data = try Data(contentsOf: catalog)
  let name = catalog.path.hasPrefix(root.path + "/") ? String(catalog.path.dropFirst(root.path.count + 1)) : catalog.lastPathComponent
  let isShell = catalog.path.hasPrefix(shell.path + "/")
  let strings = (try JSONSerialization.jsonObject(with: data) as? [String: Any])?["strings"] as? [String: Any] ?? [:]
  return strings.flatMap { key, entry -> [Entry] in
    let localized = values(in: entry)
    return (localized.isEmpty ? [key] : localized).map { Entry(catalog: name, value: $0, isShell: isShell) }
  }
}

func problems(in all: [Entry]) -> [String] {
  var found: [String] = []
  for entry in all {
    let report = { (rule: String) in found.append("\(entry.catalog): \(rule): \(entry.value)") }
    if entry.value.contains("'") { report("straight apostrophe, use ’") }
    if entry.value.range(of: britishSpellings, options: [.regularExpression, .caseInsensitive]) != nil { report("British spelling, use American") }
    if entry.isShell, entry.value.range(of: #"\bvaults?\b"#, options: [.regularExpression, .caseInsensitive]) != nil {
      report("the shell never names the vault word, use %@")
    }
  }
  let capitalised = all.filter { $0.value.first?.isUppercase == true }
  for (_, group) in Dictionary(grouping: capitalised, by: { $0.value.lowercased() }) {
    let spellings = Set(group.map(\.value)).sorted()
    guard spellings.count > 1 else { continue }
    let places = Set(group.map { "\($0.catalog) “\($0.value)”" }).sorted().joined(separator: ", ")
    found.append("labels differing only in capitalisation: \(places)")
  }
  return found.sorted()
}

let root = URL(filePath: FileManager.default.currentDirectoryPath).standardizedFileURL
do {
  let paths = catalogs(under: shell) + catalogRoots.flatMap { catalogs(under: root.appending(path: $0)) }
  guard !paths.isEmpty else {
    FileHandle.standardError.write(Data("check-copy: no string catalogs in \(shell.path)\n".utf8))
    exit(1)
  }
  let found = problems(in: try paths.flatMap { try entries(of: $0, under: root) })
  guard found.isEmpty else {
    FileHandle.standardError.write(Data((found.map { "error: \($0)" } + [""]).joined(separator: "\n").utf8))
    exit(1)
  }
  print("copy: \(paths.count) catalogs checked")
} catch {
  FileHandle.standardError.write(Data("check-copy: \(error)\n".utf8))
  exit(1)
}
