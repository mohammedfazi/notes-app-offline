import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:notes_app_offline/models/note.dart';

class RemoteNote {
  RemoteNote({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;

  factory RemoteNote.fromJson(Map<String, dynamic> json) {
    return RemoteNote(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class NoteApiService {
  NoteApiService({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Uri get _notesUri => Uri.parse('$baseUrl/notes');

  Future<List<RemoteNote>> fetchNotes() async {
    final response = await _client.get(_notesUri);
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch notes: ${response.statusCode}');
    }
    final list = jsonDecode(response.body) as List<dynamic>;
    return list
        .map((item) => RemoteNote.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<RemoteNote> createNote({
    required String title,
    required String body,
    required DateTime updatedAt,
  }) async {
    final response = await _client.post(
      _notesUri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': title,
        'body': body,
        'updatedAt': updatedAt.toIso8601String(),
      }),
    );
    if (response.statusCode != 201) {
      throw Exception('Failed to create note: ${response.statusCode}');
    }
    return RemoteNote.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<RemoteNote> updateNote({
    required String remoteId,
    required String title,
    required String body,
    required DateTime updatedAt,
  }) async {
    final response = await _client.put(
      Uri.parse('$_notesUri/$remoteId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': remoteId,
        'title': title,
        'body': body,
        'updatedAt': updatedAt.toIso8601String(),
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update note: ${response.statusCode}');
    }
    return RemoteNote.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> deleteNote(String remoteId) async {
    final response = await _client.delete(Uri.parse('$_notesUri/$remoteId'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete note: ${response.statusCode}');
    }
  }

  Note toLocalNote(RemoteNote remote) {
    return Note.fromRemote(
      remoteId: remote.id,
      title: remote.title,
      body: remote.body,
      updatedAt: remote.updatedAt,
    );
  }
}
