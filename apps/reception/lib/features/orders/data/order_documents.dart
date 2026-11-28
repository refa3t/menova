import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// The server's creation time of an order document (`serverCreatedAt`), or
/// null while the timestamp is pending or missing.
DateTime? serverCreatedAtOf(Map<String, dynamic> data) =>
    switch (data['serverCreatedAt']) {
      final Timestamp t => t.toDate(),
      _ => null,
    };
