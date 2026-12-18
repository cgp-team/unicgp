enum AppRole { customer, driver, farmer, station }

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    this.role = AppRole.customer,
  });

  final int userId;
  final String accessToken;
  final String refreshToken;
  final DateTime? expiresAt;
  final AppRole role;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userId = json['userId'];
    final accessToken = json['accessToken'];
    final refreshToken = json['refreshToken'];
    if (userId is! num ||
        accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      throw const FormatException('登录响应缺少必要字段');
    }
    return AuthSession(
      userId: userId.toInt(),
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: DateTime.tryParse(json['expiresTime']?.toString() ?? ''),
      role: AppRole.values.firstWhere(
        (role) => role.name == json['role'],
        orElse: () => AppRole.customer,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresTime': expiresAt?.toIso8601String(),
        'role': role.name,
      };
}
