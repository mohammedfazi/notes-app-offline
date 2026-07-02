import 'package:notes_app_offline/data/local/note_local_data_source.dart';
import 'package:notes_app_offline/data/remote/note_api_service.dart';
import 'package:notes_app_offline/models/note.dart';
import 'package:notes_app_offline/models/sync_status.dart';
import 'package:notes_app_offline/services/connectivity_service.dart';

class SyncService {
  SyncService({
    required NoteLocalDataSource localDataSource,
    required NoteApiService apiService,
    required ConnectivityService connectivityService,
  })  : _local = localDataSource,
        _api = apiService,
        _connectivity = connectivityService;

  final NoteLocalDataSource _local;
  final NoteApiService _api;
  final ConnectivityService _connectivity;

  bool _isSyncing = false;

  bool get isSyncing => _isSyncing;

  Future<void> startListening() async {
    _connectivity.onConnectivityChanged.listen((isOnline) async {
      if (isOnline) {
        await sync();
      }
    });
    if (await _connectivity.isOnline()) {
      await sync();
    }
  }

  Future<void> syncIfOnline() async {
    if (!await _connectivity.isOnline()) return;
    // Opportunistic sync triggered after a local save. Never let a network
    // failure here bubble up into the save flow; the note stays pending and
    // will be retried on the next sync.
    try {
      await sync();
    } catch (_) {
      // Ignored: the note remains pending and will retry later.
    }
  }

  Future<void> sync() async {
    if (_isSyncing) return;

    _isSyncing = true;
    Object? firstError;
    try {
      // Push local changes FIRST so pending notes are uploaded even if the
      // remote pull fails (e.g. a transient error right after reconnecting).
      try {
        await _pushLocalChanges();
      } catch (e) {
        firstError ??= e;
      }
      try {
        await _pullRemoteChanges();
      } catch (e) {
        firstError ??= e;
      }
    } finally {
      _isSyncing = false;
    }

    // Surface the first error so a manual "Sync now" can report failure,
    // while still having attempted both phases.
    if (firstError != null) {
      throw firstError;
    }
  }

  Future<void> _pullRemoteChanges() async {
    final remoteNotes = await _api.fetchNotes();
    final localNotes = _local.getAllNotesIncludingDeleted();
    final localByRemoteId = {
      for (final note in localNotes)
        if (note.remoteId != null) note.remoteId!: note,
    };

    for (final remote in remoteNotes) {
      final local = localByRemoteId[remote.id];
      if (local == null) {
        await _local.saveNote(_api.toLocalNote(remote));
        continue;
      }

      if (local.hasConflict || local.syncStatus == SyncStatus.pendingSync) {
        continue;
      }

      if (local.remoteUpdatedAt == null ||
          remote.updatedAt.isAfter(local.remoteUpdatedAt!)) {
        final updated = local.copyWith(
          title: remote.title,
          body: remote.body,
          remoteUpdatedAt: remote.updatedAt,
          localUpdatedAt: remote.updatedAt,
          syncStatus: SyncStatus.synced,
        );
        await _local.saveNote(updated);
      }
    }
  }

  Future<void> _pushLocalChanges() async {
    final notes = _local.getAllNotesIncludingDeleted();

    Object? firstError;
    for (final note in notes) {
      if (note.hasConflict) continue;

      if (note.isDeleted) {
        if (note.remoteId != null && note.syncStatus == SyncStatus.pendingSync) {
          try {
            await _api.deleteNote(note.remoteId!);
            await _local.deleteNote(note.id);
          } catch (e) {
            firstError ??= e;
          }
        }
        continue;
      }

      if (note.syncStatus != SyncStatus.pendingSync) continue;

      // Isolate each note so one failure keeps the note pending for retry
      // without blocking the remaining pending notes.
      try {
        if (note.remoteId == null) {
          await _createOnServer(note);
        } else {
          await _updateOnServer(note);
        }
      } catch (e) {
        firstError ??= e;
      }
    }

    if (firstError != null) {
      throw firstError;
    }
  }

  Future<void> _createOnServer(Note note) async {
    final remote = await _api.createNote(
      title: note.title,
      body: note.body,
      updatedAt: note.localUpdatedAt,
    );
    final synced = note.copyWith(
      remoteId: remote.id,
      remoteUpdatedAt: remote.updatedAt,
      syncStatus: SyncStatus.synced,
    );
    await _local.saveNote(synced);
  }

  Future<void> _updateOnServer(Note note, {bool force = false}) async {
    final remoteNotes = await _api.fetchNotes();
    RemoteNote? remote;
    for (final item in remoteNotes) {
      if (item.id == note.remoteId) {
        remote = item;
        break;
      }
    }

    if (remote == null) {
      await _createOnServer(note.copyWith(clearRemoteId: true));
      return;
    }

    final serverChangedSinceLastSync = !force &&
        note.remoteUpdatedAt != null &&
        remote.updatedAt.isAfter(note.remoteUpdatedAt!);

    if (serverChangedSinceLastSync) {
      final conflicted = note.copyWith(
        syncStatus: SyncStatus.conflict,
        conflictRemoteTitle: remote.title,
        conflictRemoteBody: remote.body,
        conflictRemoteUpdatedAt: remote.updatedAt,
      );
      await _local.saveNote(conflicted);
      return;
    }

    final updated = await _api.updateNote(
      remoteId: note.remoteId!,
      title: note.title,
      body: note.body,
      updatedAt: note.localUpdatedAt,
    );
    final synced = note.copyWith(
      remoteUpdatedAt: updated.updatedAt,
      syncStatus: SyncStatus.synced,
      clearConflict: true,
    );
    await _local.saveNote(synced);
  }

  Future<void> forcePushNote(String id) async {
    if (!await _connectivity.isOnline()) return;

    final note = _local.getNote(id);
    if (note == null || note.isDeleted) return;

    if (note.remoteId == null) {
      await _createOnServer(note);
      return;
    }

    await _updateOnServer(note, force: true);
  }
}
