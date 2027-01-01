import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FirestoreService {
  FirestoreService() {
    // Phones save data on the device by default; the web has to ask for it.
    if (kIsWeb) {
      _db.settings = const Settings(
        persistenceEnabled: true,
        webPersistentTabManager: WebPersistentMultipleTabManager(),
      );
    }
  }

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

  /// The documents in a collection whose [field] equals [value].
  Stream<List<Map<String, dynamic>>> watchQuery(
    String path,
    String field,
    Object value,
  ) => _db
      .collection(path)
      .where(field, isEqualTo: value)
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

  Future<List<Map<String, dynamic>>> getCollection(String path) async {
    final snapshot = await _db.collection(path).get();
    return snapshot.docs.map(_toMap).toList();
  }

  /// Changes only the given fields. [addToList] and [removeFromList] add or
  /// remove one value in a list field without overwriting what others added
  /// at the same moment. Fields named in [serverTime] get the server's time.
  Future<void> updateDocument(
    String path,
    Map<String, dynamic> data, {
    Map<String, Object> addToList = const {},
    Map<String, Object> removeFromList = const {},
    List<String> serverTime = const [],
  }) => _db.doc(path).update({
    ..._withServerTime(data, serverTime),
    for (final entry in addToList.entries)
      entry.key: FieldValue.arrayUnion([entry.value]),
    for (final entry in removeFromList.entries)
      entry.key: FieldValue.arrayRemove([entry.value]),
  });

  Future<void> deleteDocument(String path) => _db.doc(path).delete();

  /// Applies every change together: all of them or none. Fields named in
  /// [serverTime] get the server's time.
  Future<void> writeBatch({
    Map<String, Map<String, dynamic>> set = const {},
    Map<String, Map<String, dynamic>> update = const {},
    List<String> delete = const [],
    List<String> serverTime = const [],
  }) {
    final batch = _db.batch();
    set.forEach((path, data) {
      batch.set(_db.doc(path), _withServerTime(data, serverTime));
    });
    update.forEach(
      (path, data) =>
          batch.update(_db.doc(path), _withServerTime(data, serverTime)),
    );
    for (final path in delete) {
      batch.delete(_db.doc(path));
    }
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
