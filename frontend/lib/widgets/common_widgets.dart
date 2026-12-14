import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
    this.onAvatarTap,
  });

  final bool showAvatar;
  final String? avatarUrl;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const LookInLogo(),
          if (showAvatar)
            GestureDetector(
              onTap: onAvatarTap,
              child: avatarUrl != null && avatarUrl!.trim().isNotEmpty
                  ? ClipOval(
                      child: Image.network(
                        avatarUrl!.trim(),
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white,
                          backgroundImage: AssetImage(
                            'assets/images/avatar_persetujuan.png',
                          ),
                        ),
                      ),
                    )
                  : const CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.white,
                      backgroundImage:
                          AssetImage('assets/images/avatar_persetujuan.png'),
                    ),
            ),
        ],
      ),
    );
  }
}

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
