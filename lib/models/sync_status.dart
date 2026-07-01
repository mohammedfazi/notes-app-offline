enum SyncStatus {
  synced,
  pendingSync,
  conflict,
}

extension SyncStatusX on SyncStatus {
  String get label {
    switch (this) {
      case SyncStatus.synced:
        return 'Synced';
      case SyncStatus.pendingSync:
        return 'Pending Sync';
      case SyncStatus.conflict:
        return 'Conflict';
    }
  }
}
