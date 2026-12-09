import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../hrd/hrd_common_widgets.dart';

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
    final avatarPath =
        profile['avatar']?.toString() ?? profile['avatar_url']?.toString();
    if (avatarPath == null || avatarPath.isEmpty) return _fallback();

    final avatarUrl = Uri.parse(api.avatarImageUrl)
        .replace(queryParameters: {'v': avatarPath})
        .toString();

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
          color: HrdTheme.primaryBlue,
        ),
      ),
    );
  }
}