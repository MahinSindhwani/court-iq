import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  /// A new random document id in the collection, without writing anything.
  String newId(String collectionPath) =>
      _db.collection(collectionPath).doc().id;

  Future<Map<String, dynamic>?> getDocument(String path) async {
    final snapshot = await _db.doc(path).get();
    return snapshot.exists ? _toMap(snapshot) : null;
  }

  Stream<Map<String, dynamic>?> watchDocument(String path) => _db
      .doc(path)
      .snapshots()
      .map((snapshot) => snapshot.exists ? _toMap(snapshot) : null);

  Stream<List<Map<String, dynamic>>> watchCollection(String path) => _db
      .collection(path)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_toMap).toList());

  /// Every collection named [collection] anywhere in the database, filtered
  /// by one field.
  Stream<List<Map<String, dynamic>>> watchCollectionGroup(
    String collection,
    String field,
    Object value,
  ) => _db
      .collectionGroup(collection)
      .where(field, isEqualTo: value)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_toMap).toList());

  /// Fields named in [serverTime] get the server's time.
  Future<void> setDocument(
    String path,
    Map<String, dynamic> data, {
    List<String> serverTime = const [],
  }) => _db.doc(path).set(_withServerTime(data, serverTime));

  /// Writes every document together: all of them or none. Fields named in
  /// [serverTime] get the server's time.
  Future<void> setBatch(
    Map<String, Map<String, dynamic>> docs, {
    List<String> serverTime = const [],
  }) {
    final batch = _db.batch();
    docs.forEach((path, data) {
      batch.set(_db.doc(path), _withServerTime(data, serverTime));
    });
    return batch.commit();
  }

  Map<String, dynamic> _withServerTime(
    Map<String, dynamic> data,
    List<String> serverTime,
  ) => {
    ...data,
    for (final field in serverTime)
      if (data.containsKey(field)) field: FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> _toMap(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data()!;
    return {
      for (final entry in data.entries)
        entry.key: entry.value is Timestamp
            ? (entry.value as Timestamp).toDate()
            : entry.value,
      'id': snapshot.id,
      'path': snapshot.reference.path,
    };
  }
}

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);
