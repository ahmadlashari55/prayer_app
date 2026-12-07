import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserDataService {
  static DocumentReference<Map<String, dynamic>>? get _doc {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(u.uid);
  }

  static Future<void> createProfile(String uid, String name, String email) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'method': 'karachi',
        'fiqh': 'hanafi',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> load() async {
    try {
      final s = await _doc?.get().timeout(const Duration(seconds: 8));
      return s?.data();
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveSettings(
      {required String method, required String fiqh}) async {
    try {
      await _doc?.set({
        'method': method,
        'fiqh': fiqh,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}