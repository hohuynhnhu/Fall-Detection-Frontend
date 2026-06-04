class AuthUser {
  final String id;
  final String email;
  final String? fullName;
  final String? role;
  final String? phoneNumber;
  final String? avatarUrl;
  final String accessToken;
  final String? refreshToken;

  const AuthUser({
    required this.id,
    required this.email,
    this.fullName,
    this.role,
    this.phoneNumber,
    this.avatarUrl,
    required this.accessToken,
    this.refreshToken,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        fullName: (json['full_name'] ?? json['display_name']) as String?,
        role: json['role'] as String?,
        phoneNumber: json['phone_number'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        accessToken: json['access_token']?.toString() ?? '',
        refreshToken: json['refresh_token'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'role': role,
        'phone_number': phoneNumber,
        'avatar_url': avatarUrl,
        'access_token': accessToken,
        'refresh_token': refreshToken,
      };

  AuthUser copyWith({
    String? fullName,
    String? role,
    String? phoneNumber,
    String? avatarUrl,
    String? accessToken,
    String? refreshToken,
  }) =>
      AuthUser(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        role: role ?? this.role,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        accessToken: accessToken ?? this.accessToken,
        refreshToken: refreshToken ?? this.refreshToken,
      );
}
