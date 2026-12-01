import '../constants/api_endpoints.dart';

/// Mirrors `Triptriva.API.DTOs.Users.UserResponse`.
///
/// ASP.NET Core serialises with camelCase by default, so the JSON keys are
/// `id`, `name`, `email`, `phone`, `role`, `avatarUrl`, `language`,
/// `isActive`, `createdAt`, `updatedAt`. `passwordHash` never leaves the
/// server, so there is deliberately no field for it here.
class User {
  const User({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.role = 'normal',
    this.avatarUrl,
    this.language = 'en',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.canAccessAdminPanel,
    this.needsPayoutAccount,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      email: '${json['email'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      role: '${json['role'] ?? 'normal'}',
      // Uploads come back as "/media/avatars/…"; images need the full URL.
      avatarUrl: _absolute(json['avatarUrl'] as String?),
      language: '${json['language'] ?? 'en'}',
      isActive: json['isActive'] != false,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      updatedAt: DateTime.tryParse('${json['updatedAt']}'),
      canAccessAdminPanel: json['canAccessAdminPanel'] is bool
          ? json['canAccessAdminPanel'] as bool
          : null,
      needsPayoutAccount: json['needsPayoutAccount'] is bool
          ? json['needsPayoutAccount'] as bool
          : null,
    );
  }

  final String id;
  final String name;
  final String email;
  final String phone;

  /// One of `normal`, `partner`, `admin` (see `Triptriva.Common.UserRoles`).
  final String role;
  final String? avatarUrl;
  final String language;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// The server's answer to "may this account open the admin panel?" — only
  /// on `GET /api/auth/me`; null on other responses (unknown).
  final bool? canAccessAdminPanel;

  /// A partner who must verify a bank account before using the partner app —
  /// only on `GET /api/auth/me` for partners; null elsewhere (unknown).
  final bool? needsPayoutAccount;

  static String? _absolute(String? url) {
    final resolved = ApiConfig.mediaUrl(url);
    return resolved.isEmpty ? null : resolved;
  }

  bool get isPartner => role == 'partner';
  bool get isAdmin => role == 'admin';
}
