import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';

class EmployeeAvatarImage extends StatelessWidget {
  const EmployeeAvatarImage({
    super.key,
    required this.api,
    required this.profile,
    required this.name,
    required this.size,
  });

  final ApiService api;
  final Map<String, dynamic> profile;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = api.avatarEndpointForUser(profile);
    if (avatarUrl == null || avatarUrl.isEmpty) return _fallback();

    return Image.network(
      avatarUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
      headers: api.authorizationHeaders,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      color: const Color(0xFFDCE8FF),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryBlue,
        ),
      ),
    );
  }
}

class UserAvatarBadge extends StatelessWidget {
  const UserAvatarBadge({
    super.key,
    required this.name,
    this.avatarUrl,
    this.api,
    this.user,
    this.radius = 20,
  });

  final String name;
  final String? avatarUrl;
  final ApiService? api;
  final Map<String, dynamic>? user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    if (api != null && user != null) {
      return ClipOval(
        child: EmployeeAvatarImage(
          api: api!,
          profile: user!,
          name: name,
          size: size,
        ),
      );
    }

    final cleanUrl = avatarUrl?.trim();
    if (cleanUrl == null || cleanUrl.isEmpty) {
      return _fallback(size);
    }

    return ClipOval(
      child: Image.network(
        cleanUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        headers: api?.authorizationHeaders,
        errorBuilder: (_, _, _) => _fallback(size),
      ),
    );
  }

  Widget _fallback(double size) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFDCE8FF),
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
          color: AppTheme.primaryBlue,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
