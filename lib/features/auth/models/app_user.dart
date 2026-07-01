import 'package:cloud_firestore/cloud_firestore.dart';

/// Roles control who can post notices / create lunch polls.
enum UserRole { admin, member }

UserRole _roleFromString(String? value) =>
    value == 'admin' ? UserRole.admin : UserRole.member;

String _roleToString(UserRole role) =>
    role == UserRole.admin ? 'admin' : 'member';

/// App-level user profile, mirrored in the `users` Firestore collection.
/// Document ID == Firebase Auth uid.
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final UserRole role;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl,
    this.createdAt,
  });

  bool get isAdmin => role == UserRole.admin;

  /// Build from a Firestore document snapshot.
  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return AppUser(
      uid: doc.id,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      photoUrl: data['photoUrl'] as String?,
      role: _roleFromString(data['role'] as String?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Map written to Firestore. `createdAt` uses a server timestamp on create.
  Map<String, dynamic> toCreateMap() => {
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'role': _roleToString(role),
        'createdAt': FieldValue.serverTimestamp(),
      };

  /// Fields safe to update on every login (don't overwrite role/createdAt).
  Map<String, dynamic> toUpdateMap() => {
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'lastLoginAt': FieldValue.serverTimestamp(),
      };
}
