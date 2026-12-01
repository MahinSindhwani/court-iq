import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  Future<void> setDocument(String path, Map<String, dynamic> data) =>
      _db.doc(path).set(data);
}

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);
