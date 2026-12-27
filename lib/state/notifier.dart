import 'dart:convert';

import '../api/models.dart';
import '../data/storage.dart';

/// One notification: a title and a line.
class Note {
  const Note(this.title, this.body);
  final String title;
  final String body;

  @override
  bool operator ==(Object other) => other is Note && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(title, body);

  @override
  String toString() => '$title: $body';
}

/// What was seen at a computer last time, to tell what is new: the looks that had finished, the plugins at work, and
/// how many files needed a look.
class Snapshot {
  const Snapshot({required this.looks, required this.working, required this.review});

  final Set<String> looks;
  final Map<String, String> working;
  final int review;

  factory Snapshot.of(RemoteState state) => Snapshot(
        looks: {for (final look in state.looks) if (!look.running) look.key},
        working: {for (final plugin in state.plugins) plugin.key: plugin.title},
        review: needingALook(state.items),
      );

  factory Snapshot.fromJson(Map<String, dynamic> j) => Snapshot(
        looks: {for (final key in (j['looks'] is List ? j['looks'] as List : const [])) '$key'},
        working: {for (final entry in (j['working'] is Map ? j['working'] as Map : const {}).entries) '${entry.key}': '${entry.value}'},
        review: j['review'] is int ? j['review'] as int : 0,
      );

  Map<String, Object> toJson() => {'looks': looks.toList(), 'working': working, 'review': review};
}

/// Files whose status needs a look: a match to check or search again, or a problem to fix.
int needingALook(List<FileItem> items) => items.where((item) => const {'orange', 'red', 'yellow'}.contains(item.level)).length;

/// What is new at [name] since [before]: each look that has finished since, with what it did; each plugin that was at
/// work and is not now; and more files needing a look. Nothing the first time, with nothing to compare.
List<Note> whatsNew(String name, Snapshot? before, RemoteState now) {
  if (before == null) return const [];
  final notes = <Note>[];
  for (final look in now.looks) {
    if (!look.running && !before.looks.contains(look.key) && look.summary.isNotEmpty) notes.add(Note(name, look.summary));
  }
  final working = {for (final plugin in now.plugins) plugin.key};
  for (final entry in before.working.entries) {
    if (!working.contains(entry.key)) notes.add(Note(name, '${entry.value} is done.'));
  }
  final review = needingALook(now.items);
  if (review > before.review) {
    notes.add(Note(name, review == 1 ? '1 file needs a look.' : '$review files need a look.'));
  }
  return notes;
}

/// Keeps each computer's last [Snapshot] on the phone, so what is new is told once, in the app or from the background.
class SnapshotStore {
  SnapshotStore(this._storage);
  final Storage _storage;

  Future<Snapshot?> read(String computer) async {
    final raw = await _storage.read('snapshot:$computer');
    if (raw == null) return null;
    try {
      return Snapshot.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> write(String computer, Snapshot snapshot) => _storage.write('snapshot:$computer', jsonEncode(snapshot.toJson()));

  /// What is new at the computer, keeping [now] as what was seen.
  Future<List<Note>> observe(String computer, String name, RemoteState now) async {
    final notes = whatsNew(name, await read(computer), now);
    await write(computer, Snapshot.of(now));
    return notes;
  }
}
