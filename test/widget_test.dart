import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app_offline/models/note.dart';
import 'package:notes_app_offline/models/sync_status.dart';

void main() {
  test('Note.create sets pending sync status', () {
    final note = Note.create(
      id: 'test-id',
      title: 'Title',
      body: 'Body',
    );

    expect(note.syncStatus, SyncStatus.pendingSync);
    expect(note.remoteId, isNull);
    expect(note.title, 'Title');
    expect(note.body, 'Body');
  });

  test('Note round-trips through map', () {
    final original = Note(
      id: '1',
      remoteId: 'remote-1',
      title: 'Hello',
      body: 'World',
      localUpdatedAt: DateTime(2026, 1, 1, 12),
      remoteUpdatedAt: DateTime(2026, 1, 1, 11),
      syncStatus: SyncStatus.conflict,
      conflictRemoteTitle: 'Remote',
      conflictRemoteBody: 'Remote body',
      conflictRemoteUpdatedAt: DateTime(2026, 1, 1, 13),
    );

    final restored = Note.fromMap(original.toMap());

    expect(restored.id, original.id);
    expect(restored.remoteId, original.remoteId);
    expect(restored.syncStatus, SyncStatus.conflict);
    expect(restored.conflictRemoteTitle, 'Remote');
  });
}
