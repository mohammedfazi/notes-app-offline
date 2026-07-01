import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notes_app_offline/app.dart';
import 'package:notes_app_offline/providers/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeHive();
  runApp(
    const ProviderScope(
      child: NotesApp(),
    ),
  );
}
