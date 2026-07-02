import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:notes_app_offline/data/local/hive_adapters.dart';
import 'package:notes_app_offline/data/local/note_local_data_source.dart';
import 'package:notes_app_offline/data/remote/note_api_service.dart';
import 'package:notes_app_offline/data/repositories/note_repository.dart';
import 'package:notes_app_offline/models/note.dart';
import 'package:notes_app_offline/services/connectivity_service.dart';
import 'package:notes_app_offline/services/sync_service.dart';

/// Override at run time with:
///   flutter run --dart-define=API_BASE_URL=http://<your-pc-lan-ip>:3000
/// Required for physical devices, since `10.0.2.2`/`localhost` only work on
/// the Android emulator / web running on the same machine as the server.
const _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

String get defaultApiBaseUrl {
  if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
  if (kIsWeb) return 'http://localhost:3000';
  if (Platform.isAndroid) return 'http://10.0.2.2:3000';
  return 'http://localhost:3000';
}

final apiBaseUrlProvider = Provider<String>((ref) => defaultApiBaseUrl);

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

final noteApiServiceProvider = Provider<NoteApiService>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return NoteApiService(baseUrl: baseUrl);
});

final noteLocalDataSourceProvider = Provider<NoteLocalDataSource>((ref) {
  final box = Hive.box<Note>(NoteLocalDataSource.boxName);
  return NoteLocalDataSource(box);
});

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    localDataSource: ref.watch(noteLocalDataSourceProvider),
    apiService: ref.watch(noteApiServiceProvider),
    connectivityService: ref.watch(connectivityServiceProvider),
  );
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository(
    localDataSource: ref.watch(noteLocalDataSourceProvider),
    apiService: ref.watch(noteApiServiceProvider),
    syncService: ref.watch(syncServiceProvider),
  );
});

final notesStreamProvider = StreamProvider<List<Note>>((ref) {
  return ref.watch(noteRepositoryProvider).watchNotes();
});

final isOnlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).onConnectivityChanged;
});

final isSyncingProvider = StateProvider<bool>((ref) => false);

Future<void> initializeHive() async {
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(NoteAdapter());
  }
  if (!Hive.isBoxOpen(NoteLocalDataSource.boxName)) {
    await Hive.openBox<Note>(NoteLocalDataSource.boxName);
  }
}
