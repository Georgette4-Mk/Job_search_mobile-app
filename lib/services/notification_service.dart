import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'api_config.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  NotificationService._internal();

  factory NotificationService() => _instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addNotification({
    required String userId,
    required String title,
    required String body,
    String? type,
  }) async {
    if (userId.isEmpty) return;

    await _firestore.collection('notifications').add({
      'userId': userId,
      'title': title,
      'body': body,
      'type': type ?? 'general',
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
    });
  }

  Stream<List<Map<String, dynamic>>> watchNotifications(String userId) {
    if (userId.isEmpty) {
      return const Stream<List<Map<String, dynamic>>>.empty();
    }

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return {'id': doc.id, ...data, 'createdAt': data['createdAt']};
          }).toList(),
        );
  }

  Future<List<Map<String, dynamic>>> fetchBackendNotifications(
    String userId, {
    String? role,
  }) async {
    if (userId.isEmpty) return [];
    final response = await http.get(
      Uri.parse(
        '${ApiConfig.baseUrl}/notifications/?user=$userId${role == null ? '' : '&role=$role'}',
      ),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode != 200) return [];
    final data = jsonDecode(response.body);
    return data is List ? data.whereType<Map<String, dynamic>>().toList() : [];
  }

  Future<void> markAllAsRead(String userId) async {
    if (userId.isEmpty) return;

    final snapshot = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  String? getCurrentUserId() => FirebaseAuth.instance.currentUser?.uid;
}
