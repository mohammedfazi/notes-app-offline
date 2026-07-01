import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notes_app_offline/models/note.dart';
import 'package:notes_app_offline/models/sync_status.dart';
import 'package:notes_app_offline/providers/providers.dart';
import 'package:notes_app_offline/widgets/sync_status_chip.dart';

class ConflictResolutionScreen extends ConsumerStatefulWidget {
  const ConflictResolutionScreen({super.key, required this.note});

  final Note note;

  @override
  ConsumerState<ConflictResolutionScreen> createState() =>
      _ConflictResolutionScreenState();
}

class _ConflictResolutionScreenState
    extends ConsumerState<ConflictResolutionScreen> {
  late final TextEditingController _mergedTitleController;
  late final TextEditingController _mergedBodyController;
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    _mergedTitleController = TextEditingController(text: widget.note.title);
    _mergedBodyController = TextEditingController(text: widget.note.body);
  }

  @override
  void dispose() {
    _mergedTitleController.dispose();
    _mergedBodyController.dispose();
    super.dispose();
  }

  Future<void> _resolve(Future<void> Function() action) async {
    setState(() => _isResolving = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Resolution failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isResolving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final theme = Theme.of(context);
    final remoteTitle = note.conflictRemoteTitle ?? '';
    final remoteBody = note.conflictRemoteBody ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resolve Conflict'),
        actions: const [
          SyncStatusChip(status: SyncStatus.conflict),
          SizedBox(width: 12),
        ],
      ),
      body: _isResolving
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'This note was changed on both your device and the server. '
                    'Review the differences and choose how to resolve.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  _VersionCard(
                    title: 'Your version',
                    subtitle: 'Last edited on this device',
                    noteTitle: note.title,
                    noteBody: note.body,
                    accentColor: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  _VersionCard(
                    title: 'Server version',
                    subtitle: 'Last updated on the server',
                    noteTitle: remoteTitle,
                    noteBody: remoteBody,
                    accentColor: theme.colorScheme.tertiary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Merge manually',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _mergedTitleController,
                    decoration: const InputDecoration(
                      labelText: 'Merged title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _mergedBodyController,
                    decoration: const InputDecoration(
                      labelText: 'Merged body',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                    minLines: 4,
                    maxLines: 8,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _resolve(() {
                      return ref.read(noteRepositoryProvider).resolveConflictKeepLocal(
                            note.id,
                          );
                    }),
                    icon: const Icon(Icons.phone_android),
                    label: const Text('Keep my version'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _resolve(() {
                      return ref
                          .read(noteRepositoryProvider)
                          .resolveConflictKeepRemote(note.id);
                    }),
                    icon: const Icon(Icons.cloud),
                    label: const Text('Keep server version'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => _resolve(() {
                      return ref
                          .read(noteRepositoryProvider)
                          .resolveConflictWithMerged(
                            id: note.id,
                            title: _mergedTitleController.text,
                            body: _mergedBodyController.text,
                          );
                    }),
                    icon: const Icon(Icons.merge_type),
                    label: const Text('Save merged version'),
                  ),
                ],
              ),
            ),
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({
    required this.title,
    required this.subtitle,
    required this.noteTitle,
    required this.noteBody,
    required this.accentColor,
  });

  final String title;
  final String subtitle;
  final String noteTitle;
  final String noteBody;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.description_outlined, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                      Text(subtitle, style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              noteTitle.isEmpty ? 'Untitled' : noteTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              noteBody.isEmpty ? '(empty body)' : noteBody,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
