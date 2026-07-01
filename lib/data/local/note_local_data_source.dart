import 'package:hive/hive.dart';
import 'package:notes_app_offline/models/note.dart';

class NoteLocalDataSource {
  NoteLocalDataSource(this._box);

  static const boxName = 'notes';

  final Box<Note> _box;

  List<Note> getAllNotes() {
    return _box.values.where((note) => !note.isDeleted).toList()
      ..sort((a, b) => b.localUpdatedAt.compareTo(a.localUpdatedAt));
  }

  List<Note> getAllNotesIncludingDeleted() {
    return _box.values.toList();
  }

  Note? getNote(String id) => _box.get(id);

  Future<void> saveNote(Note note) async {
    await _box.put(note.id, note);
  }

  Future<void> deleteNote(String id) async {
    await _box.delete(id);
  }

  Stream<List<Note>> watchNotes() async* {
    yield getAllNotes();
    await for (final _ in _box.watch()) {
      yield getAllNotes();
    }
  }
}
