import '../utils/json_parsers.dart';

/// Immutable authenticated user model matching `/api/auth/*` User DTO.
class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.createdAt,
  });

  final int id;
  final String email;
  final String fullName;
  final String? phone;
  final String role;
  final String? createdAt;

  bool get isAdmin => role.trim().toLowerCase() == 'admin';
  bool get isOwner => role.trim().toLowerCase() == 'owner';

  /// Returns user initials for avatars (e.g., "JD" for "Juan Dela Cruz").
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : 'U';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: parseInt(json['id']),
      email: parseString(json['email']),
      fullName: parseString(
        json['full_name'] ?? json['fullName'] ?? json['name'],
      ),
      phone: parseNullableString(json['phone']),
      role: parseString(json['role'], fallback: 'owner'),
      createdAt: parseNullableString(json['created_at'] ?? json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'role': role,
      'created_at': createdAt,
    };
  }

  UserModel copyWith({
    int? id,
    String? email,
    String? fullName,
    String? phone,
    String? role,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is UserModel &&
            other.id == id &&
            other.email == email &&
            other.fullName == fullName &&
            other.phone == phone &&
            other.role == role &&
            other.createdAt == createdAt);
  }

  @override
  int get hashCode => Object.hash(id, email, fullName, phone, role, createdAt);
}
