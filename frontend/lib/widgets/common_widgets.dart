import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'employee_avatar.dart';

/// Displays the LookIn brand logo with an accessible semantic label and icon fallback.
class LookInLogo extends StatelessWidget {
  const LookInLogo({
    super.key,
    this.height = 24,
    this.width,
  });

  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/lookin_logo.png',
      height: height,
      width: width,
      fit: BoxFit.contain,
      semanticLabel: 'LookIn',
      errorBuilder: (_, _, _) => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.fingerprint, color: AppTheme.primaryBlue, size: 24),
          SizedBox(width: 4),
          Text(
            'LookIn',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class HrdTopBar extends StatelessWidget {
  const HrdTopBar({
    super.key,
    this.showAvatar = false,
    this.avatarUrl,
    this.api,
    this.profile,
    this.onAvatarTap,
    this.padding = EdgeInsets.zero,
  });

  final bool showAvatar;
  final String? avatarUrl;
  final ApiService? api;
  final Map<String, dynamic>? profile;
  final VoidCallback? onAvatarTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final profileName = profile?['name']?.toString() ?? 'User';
    return Padding(
      padding: padding,
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const LookInLogo(height: 24),
            if (showAvatar)
              GestureDetector(
                onTap: onAvatarTap,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: api != null && profile != null
                        ? EmployeeAvatarImage(
                            api: api!,
                            profile: profile!,
                            name: profileName,
                            size: 35,
                          )
                        : _fallbackOrUrlAvatar(profileName),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackOrUrlAvatar(String profileName) {
    final cleanUrl = avatarUrl?.trim();
    if (cleanUrl != null && cleanUrl.isNotEmpty) {
      return Image.network(
        cleanUrl,
        width: 35,
        height: 35,
        fit: BoxFit.cover,
        headers: api?.authorizationHeaders,
        errorBuilder: (_, _, _) => _initialAvatar(profileName),
      );
    }
    return _initialAvatar(profileName);
  }

  Widget _initialAvatar(String profileName) {
    return Container(
      width: 35,
      height: 35,
      color: const Color(0xFFDCE8FF),
      alignment: Alignment.center,
      child: Text(
        profileName.trim().isEmpty ? '?' : profileName.trim()[0].toUpperCase(),
        style: const TextStyle(
          color: AppTheme.primaryBlue,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

typedef AppTopBar = HrdTopBar;

class HrdStepIndicator extends StatelessWidget {
  const HrdStepIndicator({
    super.key,
    this.activeStep = 0,
    this.totalSteps = 4,
  });

  final int activeStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (index) {
        final isActive = index == activeStep;
        return Expanded(
          child: Container(
            height: 2.5,
            margin: EdgeInsets.only(
              left: index == 0 ? 0 : 4,
              right: index == totalSteps - 1 ? 0 : 4,
            ),
            decoration: BoxDecoration(
              color: isActive ? AppTheme.primaryBlue : const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}
