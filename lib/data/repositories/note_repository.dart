import 'package:notes_app_offline/data/local/note_local_data_source.dart';
import 'package:notes_app_offline/data/remote/note_api_service.dart';
import 'package:notes_app_offline/models/note.dart';
import 'package:notes_app_offline/models/sync_status.dart';
import 'package:notes_app_offline/services/sync_service.dart';
import 'package:uuid/uuid.dart';

class NoteRepository {
  NoteRepository({
    required NoteLocalDataSource localDataSource,
    required NoteApiService apiService,
    required SyncService syncService,
    Uuid? uuid,
  })  : _local = localDataSource,
        _api = apiService,
        _sync = syncService,
        _uuid = uuid ?? const Uuid();

  final NoteLocalDataSource _local;
  final NoteApiService _api;
  final SyncService _sync;
  final Uuid _uuid;

  Stream<List<Note>> watchNotes() => _local.watchNotes();

  List<Note> getNotes() => _local.getAllNotes();

  Note? getNote(String id) => _local.getNote(id);

  Future<Note> createNote({required String title, required String body}) async {
    final note = Note.create(
      id: _uuid.v4(),
      title: title.trim(),
      body: body.trim(),
    );
    await _local.saveNote(note);
    await _sync.syncIfOnline();
    return note;
  }

  Future<Note> updateNote({
    required String id,
    required String title,
    required String body,
  }) async {
    final existing = _local.getNote(id);
    if (existing == null) {
      throw StateError('Note not found');
    }

    final updated = existing.copyWith(
      title: title.trim(),
      body: body.trim(),
      localUpdatedAt: DateTime.now(),
      syncStatus: existing.hasConflict
          ? SyncStatus.conflict
          : SyncStatus.pendingSync,
    );
    await _local.saveNote(updated);
    await _sync.syncIfOnline();
    return updated;
  }

  Future<void> deleteNote(String id) async {
    final existing = _local.getNote(id);
    if (existing == null) return;

    if (existing.remoteId == null) {
      await _local.deleteNote(id);
    } else {
      final deleted = existing.copyWith(
        isDeleted: true,
        localUpdatedAt: DateTime.now(),
        syncStatus: SyncStatus.pendingSync,
      );
      await _local.saveNote(deleted);
    }
    await _sync.syncIfOnline();
  }

  Future<void> resolveConflictKeepLocal(String id) async {
    final note = _local.getNote(id);
    if (note == null || !note.hasConflict) return;

    final resolved = note.copyWith(
      syncStatus: SyncStatus.pendingSync,
      clearConflict: true,
      localUpdatedAt: DateTime.now(),
    );
    await _local.saveNote(resolved);
    await _sync.forcePushNote(id);
  }

  Future<void> resolveConflictKeepRemote(String id) async {
    final note = _local.getNote(id);
    if (note == null || !note.hasConflict) return;

    final resolved = note.copyWith(
      title: note.conflictRemoteTitle ?? note.title,
      body: note.conflictRemoteBody ?? note.body,
      remoteUpdatedAt: note.conflictRemoteUpdatedAt,
      localUpdatedAt: note.conflictRemoteUpdatedAt ?? DateTime.now(),
      syncStatus: SyncStatus.synced,
      clearConflict: true,
    );
    await _local.saveNote(resolved);
  }

  Future<void> resolveConflictWithMerged({
    required String id,
    required String title,
    required String body,
  }) async {
    final note = _local.getNote(id);
    if (note == null || !note.hasConflict) return;

    final resolved = note.copyWith(
      title: title.trim(),
      body: body.trim(),
      localUpdatedAt: DateTime.now(),
      syncStatus: SyncStatus.pendingSync,
      clearConflict: true,
    );
    await _local.saveNote(resolved);
    await _sync.syncIfOnline();
  }

  Future<void> sync() => _sync.sync();

  NoteApiService get apiService => _api;
  NoteLocalDataSource get localDataSource => _local;
}
