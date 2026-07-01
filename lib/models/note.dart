import 'package:notes_app_offline/models/sync_status.dart';

class Note {
  Note({
    required this.id,
    this.remoteId,
    required this.title,
    required this.body,
    required this.localUpdatedAt,
    this.remoteUpdatedAt,
    this.syncStatus = SyncStatus.pendingSync,
    this.isDeleted = false,
    this.conflictRemoteTitle,
    this.conflictRemoteBody,
    this.conflictRemoteUpdatedAt,
  });

  final String id;
  String? remoteId;
  String title;
  String body;
  DateTime localUpdatedAt;
  DateTime? remoteUpdatedAt;
  SyncStatus syncStatus;
  bool isDeleted;
  String? conflictRemoteTitle;
  String? conflictRemoteBody;
  DateTime? conflictRemoteUpdatedAt;

  bool get hasConflict => syncStatus == SyncStatus.conflict;

  Note copyWith({
    String? id,
    String? remoteId,
    String? title,
    String? body,
    DateTime? localUpdatedAt,
    DateTime? remoteUpdatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
    String? conflictRemoteTitle,
    String? conflictRemoteBody,
    DateTime? conflictRemoteUpdatedAt,
    bool clearRemoteId = false,
    bool clearConflict = false,
  }) {
    return Note(
      id: id ?? this.id,
      remoteId: clearRemoteId ? null : (remoteId ?? this.remoteId),
      title: title ?? this.title,
      body: body ?? this.body,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
      remoteUpdatedAt: remoteUpdatedAt ?? this.remoteUpdatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      conflictRemoteTitle:
          clearConflict ? null : (conflictRemoteTitle ?? this.conflictRemoteTitle),
      conflictRemoteBody:
          clearConflict ? null : (conflictRemoteBody ?? this.conflictRemoteBody),
      conflictRemoteUpdatedAt: clearConflict
          ? null
          : (conflictRemoteUpdatedAt ?? this.conflictRemoteUpdatedAt),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'remoteId': remoteId,
      'title': title,
      'body': body,
      'localUpdatedAt': localUpdatedAt.toIso8601String(),
      'remoteUpdatedAt': remoteUpdatedAt?.toIso8601String(),
      'syncStatus': syncStatus.index,
      'isDeleted': isDeleted,
      'conflictRemoteTitle': conflictRemoteTitle,
      'conflictRemoteBody': conflictRemoteBody,
      'conflictRemoteUpdatedAt': conflictRemoteUpdatedAt?.toIso8601String(),
    };
  }

  factory Note.fromMap(Map<dynamic, dynamic> map) {
    return Note(
      id: map['id'] as String,
      remoteId: map['remoteId'] as String?,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      localUpdatedAt: DateTime.parse(map['localUpdatedAt'] as String),
      remoteUpdatedAt: map['remoteUpdatedAt'] != null
          ? DateTime.parse(map['remoteUpdatedAt'] as String)
          : null,
      syncStatus: SyncStatus.values[map['syncStatus'] as int? ?? 1],
      isDeleted: map['isDeleted'] as bool? ?? false,
      conflictRemoteTitle: map['conflictRemoteTitle'] as String?,
      conflictRemoteBody: map['conflictRemoteBody'] as String?,
      conflictRemoteUpdatedAt: map['conflictRemoteUpdatedAt'] != null
          ? DateTime.parse(map['conflictRemoteUpdatedAt'] as String)
          : null,
    );
  }

  factory Note.create({
    required String id,
    required String title,
    required String body,
  }) {
    final now = DateTime.now();
    return Note(
      id: id,
      title: title,
      body: body,
      localUpdatedAt: now,
      syncStatus: SyncStatus.pendingSync,
    );
  }

  factory Note.fromRemote({
    required String remoteId,
    required String title,
    required String body,
    required DateTime updatedAt,
  }) {
    return Note(
      id: remoteId,
      remoteId: remoteId,
      title: title,
      body: body,
      localUpdatedAt: updatedAt,
      remoteUpdatedAt: updatedAt,
      syncStatus: SyncStatus.synced,
    );
  }
}
