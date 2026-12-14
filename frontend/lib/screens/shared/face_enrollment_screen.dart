import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/camera/attendance_camera_capture.dart';

/// Allows authenticated HRD or employee users to register or remove their face template.
class FaceEnrollmentScreen extends StatefulWidget {
  const FaceEnrollmentScreen({super.key, required this.api});

  final ApiService api;

  @override
  State<FaceEnrollmentScreen> createState() => _FaceEnrollmentScreenState();
}

class _FaceEnrollmentScreenState extends State<FaceEnrollmentScreen> {
  bool _loading = true;
  bool _submitting = false;
  bool _isRegistered = false;
  bool _faceEnabled = false;
  String? _enrolledAt;
  String _selectedPose = 'front';
  String? _error;

  static const _poses = [
    ('front', 'Wajah Depan'),
    ('left', 'Samping Kiri'),
    ('right', 'Samping Kanan'),
    ('down', 'Menunduk'),
    ('up', 'Menengadah'),
  ];

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final status = await widget.api.faceStatus();
      if (!mounted) return;
      setState(() {
        _isRegistered = status['is_face_registered'] == true;
        _faceEnabled = status['face_recognition_enabled'] == true;
        _enrolledAt = status['face_enrolled_at']?.toString();
      });
    } catch (e) {
      if (mounted) setState(() => _error = ApiService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _enrollFromCamera() async {
    final photo = await captureAttendancePhoto(context, action: 'check-in');
    if (photo == null || !mounted) return;
    await _uploadFace(photo);
  }

  Future<void> _enrollFromGallery() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 90,
    );
    if (photo == null || !mounted) return;
    await _uploadFace(photo);
  }

  Future<void> _uploadFace(XFile photo) async {
    setState(() => _submitting = true);
    try {
      final bytes = await photo.readAsBytes();
      final result = await widget.api.enrollFace(
        bytes,
        fileName: photo.name,
        pose: _selectedPose,
      );
      if (!mounted) return;
      setState(() {
        _isRegistered = result['is_face_registered'] == true || true;
        _enrolledAt = result['face_enrolled_at']?.toString() ?? _enrolledAt;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Wajah berhasil didaftarkan.',
          ),
        ),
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _removeEnrollment() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Data Wajah?'),
        content: const Text(
          'Template wajah Anda akan dihapus dari layanan pengenalan wajah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await widget.api.removeFaceEnrollment();
      if (!mounted) return;
      setState(() {
        _isRegistered = false;
        _enrolledAt = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data wajah berhasil dihapus.')),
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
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
          'Registrasi Wajah',
          style: TextStyle(
            color: AppTheme.textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: _isRegistered
                                  ? AppTheme.greenBadgeBg
                                  : AppTheme.blueBadgeBg,
                              child: Icon(
                                _isRegistered
                                    ? Icons.verified_user_outlined
                                    : Icons.face_retouching_natural,
                                color: _isRegistered
                                    ? AppTheme.greenBadgeText
                                    : AppTheme.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Status Face Recognition',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textGrey,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isRegistered
                                        ? 'Wajah Terdaftar'
                                        : 'Belum Terdaftar',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: _isRegistered
                                          ? AppTheme.greenBadgeText
                                          : AppTheme.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _faceEnabled
                              ? 'Verifikasi wajah DeepFace aktif saat presensi masuk dan pulang.'
                              : 'Mode verifikasi wajah server belum diaktifkan (.env FACE_RECOGNITION_ENABLED).',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textGrey,
                            height: 1.4,
                          ),
                        ),
                        if (_enrolledAt != null && _enrolledAt!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Terakhir didaftarkan: $_enrolledAt',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textGrey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.redBadgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppTheme.redBadgeText),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Pilih Pose Foto',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _poses.map((entry) {
                            final selected = _selectedPose == entry.$1;
                            return ChoiceChip(
                              label: Text(entry.$2),
                              selected: selected,
                              onSelected: _submitting
                                  ? null
                                  : (_) =>
                                      setState(() => _selectedPose = entry.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _submitting ? null : _enrollFromCamera,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: Text(
                            _submitting
                                ? 'Memproses...'
                                : 'Ambil Foto dengan Kamera',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _submitting ? null : _enrollFromGallery,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Pilih Foto dari Galeri'),
                        ),
                        if (_isRegistered) ...[
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _submitting ? null : _removeEnrollment,
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Hapus Data Wajah',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
