// Firestore REST writes as the logged-in Firebase CLI user (IAM owner):
// no service-account key on disk, security rules stay locked for clients.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Only the staging project may receive TEMP data (no production project
/// exists yet; OWNER_INPUTS decision 10).
const stagingProjectId = 'menova-80602';

/// What the seed scripts need from Firestore: the documents the admin panel
/// has taken over, and writing documents. The scripts depend on this, not
/// on the REST API, so what they write can be checked without a network.
abstract interface class SeedStore {
  /// Ids of documents in [collection] edited from the admin panel (they
  /// carry `lastAuditId`): from then on the admin owns their content.
  Future<Set<String>> adminEditedIds(String collection);

  /// Writes every document of [docs] (path -> fields), replacing it.
  Future<void> writeAll(Map<String, Map<String, Object?>> docs);
}

/// [SeedStore] over the Firestore REST API, as the logged-in Firebase CLI
/// user. A failed request is reported and ends the script.
class FirestoreRestStore implements SeedStore {
  FirestoreRestStore({
    required this.projectId,
    required String token,
    http.Client? client,
  }) : _token = token,
       _client = client ?? http.Client();

  /// The staging project, as the logged-in Firebase CLI user.
  static Future<FirestoreRestStore> staging() async =>
      FirestoreRestStore(projectId: stagingProjectId, token: await _cliToken());

  final String projectId;
  final String _token;
  final http.Client _client;

  /// batchWrite accepts up to 500 writes per call.
  static const _maxWritesPerCall = 500;

  String get _root => 'projects/$projectId/databases/(default)/documents';

  @override
  Future<void> writeAll(Map<String, Map<String, Object?>> docs) async {
    final entries = docs.entries.toList();
    for (var i = 0; i < entries.length; i += _maxWritesPerCall) {
      await _batchWrite(entries.skip(i).take(_maxWritesPerCall));
    }
    stdout.writeln('${docs.length} documents written to $projectId');
  }

  Future<void> _batchWrite(
    Iterable<MapEntry<String, Map<String, Object?>>> chunk,
  ) async {
    final res = await _client.post(
      Uri.parse('https://firestore.googleapis.com/v1/$_root:batchWrite'),
      headers: {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'writes': [
          for (final e in chunk)
            {
              'update': {
                'name': '$_root/${e.key}',
                'fields': {
                  for (final f in e.value.entries)
                    f.key: firestoreValue(f.value),
                },
              },
            },
        ],
      }),
    );
    _exitUnlessOk(res);
    final statuses = (jsonDecode(res.body)['status'] as List?) ?? const [];
    final failed = statuses.where((s) => (s as Map)['code'] != null).length;
    if (failed > 0) {
      stderr.writeln('$failed writes failed: ${res.body}');
      exit(1);
    }
  }

  @override
  Future<Set<String>> adminEditedIds(String collection) async {
    final ids = <String>{};
    String? page;
    do {
      final uri = Uri.parse(
        'https://firestore.googleapis.com/v1/$_root/$collection?pageSize=300'
        '&mask.fieldPaths=lastAuditId${page == null ? '' : '&pageToken=$page'}',
      );
      final res = await _client.get(
        uri,
        headers: {'Authorization': 'Bearer $_token'},
      );
      _exitUnlessOk(res);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      for (final d in (body['documents'] as List?) ?? const []) {
        final doc = d as Map<String, dynamic>;
        if ((doc['fields'] as Map?)?.containsKey('lastAuditId') ?? false) {
          ids.add((doc['name'] as String).split('/').last);
        }
      }
      page = body['nextPageToken'] as String?;
    } while (page != null);
    return ids;
  }

  static void _exitUnlessOk(http.Response res) {
    if (res.statusCode == 200) return;
    stderr.writeln('Firestore error ${res.statusCode}: ${res.body}');
    exit(1);
  }

  /// Access token of the logged-in Firebase CLI user. Exits on failure.
  static Future<String> _cliToken() async {
    final token = await Process.run('node', ['firebase_token.js']);
    if (token.exitCode != 0) {
      stderr.writeln('Could not get token: ${token.stderr}');
      exit(1);
    }
    return '${token.stdout}'.trim();
  }
}

/// Encodes a JSON value as a Firestore REST `Value`.
Map<String, Object?> firestoreValue(Object? v) => switch (v) {
  null => {'nullValue': null},
  bool b => {'booleanValue': b},
  int n => {'integerValue': '$n'},
  double d => {'doubleValue': d},
  String s => {'stringValue': s},
  List l => {
    'arrayValue': {'values': l.map(firestoreValue).toList()},
  },
  Map m => {
    'mapValue': {
      'fields': {
        for (final e in m.entries) '${e.key}': firestoreValue(e.value),
      },
    },
  },
  _ => throw ArgumentError('Unsupported value: $v'),
};

/// Drops from [docs] every document of [collections] the admin panel has
/// taken over, telling which were kept; [docs] is changed in place.
Future<void> keepAdminEdits(
  SeedStore store,
  Map<String, Map<String, Object?>> docs,
  List<String> collections,
) async {
  for (final collection in collections) {
    final edited = await store.adminEditedIds(collection);
    final skipped = [
      for (final id in edited)
        if (docs.remove('$collection/$id') != null) id,
    ];
    if (skipped.isNotEmpty) {
      stdout.writeln(
        'kept ${skipped.length} admin-edited $collection: '
        '${skipped.join(', ')} (pass --force to overwrite)',
      );
    }
  }
}
