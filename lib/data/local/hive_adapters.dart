import 'package:hive/hive.dart';
import 'package:notes_app_offline/models/note.dart';

class NoteAdapter extends TypeAdapter<Note> {
  @override
  final int typeId = 0;

  @override
  Note read(BinaryReader reader) {
    final map = Map<dynamic, dynamic>.from(reader.readMap());
    return Note.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, Note obj) {
    writer.writeMap(obj.toMap());
  }
}
