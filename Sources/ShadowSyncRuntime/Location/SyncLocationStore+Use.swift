extension SyncLocationStore {
  /// What the attached location and a move started on this device use; nil when a file of either cannot be opened, the move's cannot be read or a newer version of the app wrote
  /// one, so whoever asks keeps what they might need. A damaged location file turned sync off, so nothing is in use by it.
  public func settingsInUse() -> [SyncProviderSettings]? {
    var used: [SyncProviderSettings] = []
    do {
      switch try load() {
      case .attached(let location): used.append(location.settings)
      case .firstUse, .turnedOff(.disconnected), .turnedOff(.unreadable): break
      case .turnedOff(.newerFormat): return nil
      }
      if let journal = try SyncMoveJournalStore(beside: self).load() { used.append(journal.target.settings) }
    } catch {
      return nil
    }
    return used
  }
}
