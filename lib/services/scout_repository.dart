import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/scout_transaction.dart';
import '../utils/scout_helpers.dart';

typedef JsonMap = Map<String, dynamic>;
typedef CategoryList = List<String>;
typedef CategoryMap = Map<String, CategoryList>;
typedef TransactionList = List<ScoutTransaction>;

class ScoutRepository {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  ScoutRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<JsonMap> get _txCollection =>
      _db.collection('transactions');

  DocumentReference<JsonMap> get _categoriesDoc =>
      _db.collection('settings').doc('categories');

  // --- AUTENTICAZIONE ECONOMO ---

  User? get currentUser => _auth.currentUser;

  Stream<User?> watchAuthState() => _auth.authStateChanges();

  Future<void> signInEconomo({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOutEconomo() => _auth.signOut();

  // --- MOVIMENTI (FIRESTORE) ---

  Stream<TransactionList> watchTransactions() {
    return _txCollection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map((doc) => ScoutTransaction.fromFirestore(doc))
          .toList();

      // Ordine secondario per orario di creazione a parità di data
      items.sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        if (byDate != 0) return byDate;
        final aMs = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final bMs = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return bMs.compareTo(aMs);
      });

      return items;
    });
  }

  Future<String> saveTransaction(ScoutTransaction tx) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Accesso Economo richiesto per modificare la cassa.');
    }

    if (tx.id.isEmpty) {
      final docRef = await _txCollection.add(
        tx.toFirestore(isNew: true, authorEmail: user.email),
      );
      return docRef.id;
    } else {
      await _txCollection.doc(tx.id).update(
            tx.toFirestore(isNew: false),
          );
      return tx.id;
    }
  }

  Future<void> deleteTransaction(String id) async {
    if (_auth.currentUser == null) {
      throw StateError('Accesso Economo richiesto per eliminare un movimento.');
    }
    await _txCollection.doc(id).delete();
  }

  // --- CATEGORIE PERSONALIZZATE ---

  Stream<CategoryMap> watchCategories() {
    return _categoriesDoc.snapshots().map((snap) {
      if (!snap.exists) return _defaultCategoriesCopy();
      final data = snap.data() ?? const <String, dynamic>{};
      return {
        'entrata': _parseCategoryList(
          data['entrata'],
          ScoutHelpers.defaultCategories['entrata']!,
        ),
        'uscita': _parseCategoryList(
          data['uscita'],
          ScoutHelpers.defaultCategories['uscita']!,
        ),
      };
    });
  }

  Future<void> addCategory({
    required String type,
    required String name,
    required CategoryMap current,
  }) async {
    if (_auth.currentUser == null) return;
    final clean = name.trim();
    if (clean.isEmpty) return;

    final list = CategoryList.from(current[type] ?? const <String>[]);
    final alreadyExists = list.any((c) => c.toLowerCase() == clean.toLowerCase());
    if (alreadyExists) return;

    final updated = <String, CategoryList>{
      ...current,
      type: [...list, clean],
    };
    await _categoriesDoc.set(updated, SetOptions(merge: true));
  }

  Future<void> deleteCategory({
    required String type,
    required String name,
    required CategoryMap current,
  }) async {
    if (_auth.currentUser == null) return;
    final list = CategoryList.from(current[type] ?? const <String>[])
      ..removeWhere((c) => c == name);

    final updated = <String, CategoryList>{
      ...current,
      type: list,
    };
    await _categoriesDoc.set(updated, SetOptions(merge: true));
  }

  static CategoryMap _defaultCategoriesCopy() => {
        'entrata': CategoryList.from(ScoutHelpers.defaultCategories['entrata']!),
        'uscita': CategoryList.from(ScoutHelpers.defaultCategories['uscita']!),
      };

  static CategoryList _parseCategoryList(dynamic raw, CategoryList fallback) {
    if (raw is List && raw.isNotEmpty) {
      return raw.map((e) => e.toString()).toList();
    }
    return CategoryList.from(fallback);
  }
}
