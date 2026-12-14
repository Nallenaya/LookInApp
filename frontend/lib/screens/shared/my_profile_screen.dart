import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/camera/camera_capture.dart';
import 'edit_profile_panel.dart';

/// Shared detailed profile view with Personal, Professional, and Documents tabs.
class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({
    super.key,
    required this.api,
    this.initialProfile,
  });

  final ApiService api;
  final Map<String, dynamic>? initialProfile;

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  int _selectedTab = 0; // 0: Personal, 1: Professional, 2: Documents
  Map<String, dynamic> _profile = {};
  bool _loading = false;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile ?? {};
    if (_profile.isEmpty) {
      _loadProfile();
    }
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.api.profile();
      if (mounted) setState(() => _profile = profile);
    } catch (_) {
      // Fallback to initial profile data when refresh fails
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
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: AppTheme.primaryBlue,
                ),
                title: const Text('Galeri'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt,
                  color: AppTheme.primaryBlue,
                ),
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
        _profile = Map<String, dynamic>.from(_profile)
          ..['avatar'] = result['avatar'] ?? _profile['avatar']
          ..['avatar_url'] = result['avatar_url'] ??
              widget.api.resolveStorageUrl(result['avatar']?.toString());
      });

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left,
            size: 30,
            color: AppTheme.textDark,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: AppTheme.textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Profil',
            icon: const Icon(Icons.edit_outlined, color: AppTheme.primaryBlue),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Edit Profil')),
                    body: EditProfilePanel(
                      api: widget.api,
                      onSaved: _loadProfile,
                    ),
                  ),
                ),
              ).then((_) => _loadProfile());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              )
            : Column(
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: GestureDetector(
                      onTap: _uploadingAvatar ? null : _changeAvatar,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.primaryBlue,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _uploadingAvatar
                                  ? const Center(
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppTheme.primaryBlue,
                                        ),
                                      ),
                                    )
                                  : _buildAvatarImage(
                                      _profile['name']?.toString() ?? 'P',
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0096AA),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          _tabPill(0, 'Personal'),
                          _tabPill(1, 'Professional'),
                          _tabPill(2, 'Documents'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: IndexedStack(
                      index: _selectedTab,
                      children: [
                        _buildPersonalTab(),
                        _buildProfessionalTab(),
                        _buildDocumentsTab(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _tabPill(int index, String label) {
    final isSelected = _selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : const Color(0xFF6B7280),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalTab() {
    final name = _profile['name']?.toString() ?? 'Papoi Gila';
    final email = _profile['email']?.toString() ?? 'Papoi.gila123@gmail.com';
    final phone = _profile['phone']?.toString() ?? '08511311334';
    final address = _profile['address']?.toString() ?? 'Jl.Jombor no 43';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: [
        _profileField('Full Name', name),
        _profileField('Email Address', email),
        _profileField('Phone Number', phone),
        _profileField('Address', address),
      ],
    );
  }

  Widget _buildProfessionalTab() {
    final employeeId = _profile['employee_id']?.toString() ?? '7879987';
    final designation = _profile['position']?.toString() ??
        _profile['designation']?.toString() ??
        'Lead UI/UX Designer';
    final companyEmail =
        _profile['email']?.toString() ?? 'Papoi.gila123@gmail.com';
    const employeeType = 'Permanent';
    final department = _profile['division']?.toString() ?? 'Design';
    const reportingManager = 'Robert Fox';
    const experience = '2 Year 5 Months';
    final officeTime =
        _profile['shift_time']?.toString() ?? '10:00 am to 07:00 pm';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: [
        _profileField('Employee ID', employeeId),
        _profileField('Designation', designation),
        _profileField('Company Email Address', companyEmail),
        _profileField('Employee Type', employeeType),
        _profileField('Department', department),
        _profileField('Reporting Manager', reportingManager),
        _profileField('Company Experience', experience),
        _profileField('Office Time', officeTime),
      ],
    );
  }

  Widget _buildDocumentsTab() {
    const documents = [
      'Offer Letter',
      'Appointment Letter',
      'Bond Agreement',
      'Appraisal Letter',
      'Salary Slip',
    ];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      children: documents.map(_documentCard).toList(),
    );
  }

  Widget _profileField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF9CA3AF),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
        ],
      ),
    );
  }

  Widget _documentCard(String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F2F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Icon(
            Icons.description_outlined,
            size: 22,
            color: AppTheme.textDark,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Mengunduh $title...')),
              );
            },
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF6B7280)),
              ),
              child: const Icon(
                Icons.arrow_downward,
                size: 16,
                color: Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarImage(String name) {
    final avatarUrl = widget.api.resolveStorageUrl(
      _profile['avatar_url']?.toString() ?? _profile['avatar']?.toString(),
    );
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return Image.network(
        avatarUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _avatarFallback(name),
      );
    }
    return Image.asset(
      'assets/images/profile_avatar_badge.png',
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => _avatarFallback(name),
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      color: const Color(0xFFDCE8FF),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryBlue,
        ),
      ),
    );
  }
}

typedef MyProfileHrdScreen = MyProfileScreen;
typedef MyProfileKaryawanScreen = MyProfileScreen;
