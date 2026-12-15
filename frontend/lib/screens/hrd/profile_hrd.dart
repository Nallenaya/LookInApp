import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/camera/camera_capture.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/employee_avatar.dart';
import '../karyawan/riwayat_karyawan.dart';
import '../shared/change_password_screen.dart';
import '../shared/face_enrollment_screen.dart';
import '../shared/my_profile_screen.dart';
import '../shared/privacy_policy_screen.dart';
import '../shared/terms_screen.dart';

class HrdProfilePanel extends StatefulWidget {
  const HrdProfilePanel({
    super.key,
    required this.api,
    required this.onEdit,
    required this.onLogout,
    this.onProfileChanged,
    this.onOpenHistory,
  });

  final ApiService api;
  final VoidCallback onEdit;
  final VoidCallback onLogout;
  final VoidCallback? onProfileChanged;
  final VoidCallback? onOpenHistory;

  @override
  State<HrdProfilePanel> createState() => _HrdProfilePanelState();
}

class _HrdProfilePanelState extends State<HrdProfilePanel> {
  Map<String, dynamic> _profile = {};
  bool _loading = true;
  bool _uploadingAvatar = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await widget.api.profile();
      if (mounted) setState(() => _profile = profile);
    } catch (error) {
      if (mounted) setState(() => _error = ApiService.errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pilih Sumber Foto',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: HrdTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_library, color: HrdTheme.primaryBlue),
                title: const Text('Galeri'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: HrdTheme.primaryBlue),
                title: const Text('Kamera'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;

    try {
      final picked = source == ImageSource.camera
          ? await captureCameraPhoto(context)
          : await ImagePicker().pickImage(
              source: source,
              maxWidth: 1024,
              maxHeight: 1024,
              imageQuality: 85,
            );
      if (picked == null) return;

      setState(() => _uploadingAvatar = true);
      final bytes = await picked.readAsBytes();
      final result = await widget.api.uploadAvatar(
        picked.path,
        bytes: bytes,
        fileName: picked.name,
      );
      if (!mounted) return;

      setState(() {
        _profile['avatar'] = result['avatar'] ?? _profile['avatar'];
        _profile['avatar_url'] = result['avatar_url'] ??
            widget.api.resolveStorageUrl(result['avatar']?.toString());
      });
      widget.onProfileChanged?.call();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ApiService.errorMessage(e)),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  void _navigateToMyProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyProfileHrdScreen(
          api: widget.api,
          initialProfile: _profile,
        ),
      ),
    ).then((_) async {
      await _load();
      widget.onProfileChanged?.call();
    });
  }

  void _navigateToSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsHrdScreen(
          api: widget.api,
          profile: _profile,
        ),
      ),
    ).then((_) async {
      await _load();
      widget.onProfileChanged?.call();
    });
  }

  void _navigateToTerms() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SyaratKetentuanHrdScreen(),
      ),
    );
  }

  void _navigateToPrivacy() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const KebijakanPrivasiHrdScreen(),
      ),
    );
  }

  void _navigateToHistory() {
    if (widget.onOpenHistory != null) {
      widget.onOpenHistory!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: HrdTheme.scaffoldBg,
          appBar: AppBar(
            backgroundColor: HrdTheme.scaffoldBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: const Text('Riwayat Presensi Saya'),
          ),
          body: EmployeeHistoryPanel(api: widget.api),
        ),
      ),
    );
  }

  void _navigateToFaceEnrollment() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FaceEnrollmentScreen(api: widget.api),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: HrdTheme.primaryBlue),
      );
    }

    final name = _profile['name']?.toString() ?? 'Papoi Gila';
    final position = _profile['position']?.toString() ??
        _profile['designation']?.toString() ??
        'Kepala Divisi';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Top LookIn Logo
        const HrdTopBar(showAvatar: false),
        const SizedBox(height: 10),

        // Profile Avatar Section
        Center(
          child: Column(
            children: [
              // Character Avatar Badge with Camera
              GestureDetector(
                onTap: _uploadingAvatar ? null : _changeAvatar,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: HrdTheme.primaryBlue, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _uploadingAvatar
                            ? const Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: HrdTheme.primaryBlue,
                                  ),
                                ),
                              )
                            : _buildAvatarImage(name),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0096AA),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // User Name
              Text(
                name,
                style: const TextStyle(
                  color: HrdTheme.primaryBlue,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),

              // User Position/Title
              Text(
                position,
                style: const TextStyle(
                  color: HrdTheme.textGrey,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),

              // Edit Profil Button
              SizedBox(
                width: 230,
                height: 44,
                child: FilledButton(
                  onPressed: widget.onEdit,
                  style: FilledButton.styleFrom(
                    backgroundColor: HrdTheme.primaryBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Edit Profil',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 14),
          ListTile(
            leading: const Icon(Icons.error_outline, color: Colors.red),
            title: Text(_error!),
            trailing: IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
        const SizedBox(height: 24),

        // Navigation Menu List matching profil.png
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: HrdTheme.cardShadow,
          ),
          child: Column(
            children: [
              _menuTile(
                title: 'My Profile',
                onTap: _navigateToMyProfile,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              _menuTile(
                title: 'Registrasi Wajah',
                onTap: _navigateToFaceEnrollment,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              _menuTile(
                title: 'Riwayat Presensi Saya',
                onTap: _navigateToHistory,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              _menuTile(
                title: 'Settings',
                onTap: _navigateToSettings,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              _menuTile(
                title: 'Syarat & Ketentuan',
                onTap: _navigateToTerms,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              _menuTile(
                title: 'Kebijakan Privasi',
                onTap: _navigateToPrivacy,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              _menuTile(
                title: 'Log out',
                onTap: widget.onLogout,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _menuTile({
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: HrdTheme.textDark,
                ),
              ),
              const Text(
                '>',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: HrdTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarImage(String name) {
    return EmployeeAvatarImage(
      api: widget.api,
      profile: _profile,
      name: name,
      size: 104,
    );
  }
}
