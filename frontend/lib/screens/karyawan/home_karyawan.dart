import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/camera/attendance_camera_capture.dart';
import '../../widgets/common_widgets.dart';

class EmployeeHomePanel extends StatefulWidget {
  const EmployeeHomePanel({
    super.key,
    required this.api,
    required this.onRequest,
    this.capturePhoto,
    this.isActive = true,
    this.avatarVersion = 0,
    this.onAvatarTap,
  });

  final ApiService api;
  final ValueChanged<String> onRequest;
  final Future<XFile?> Function(BuildContext context)? capturePhoto;
  final bool isActive;
  final int avatarVersion;
  final VoidCallback? onAvatarTap;

  @override
  State<EmployeeHomePanel> createState() => _EmployeeHomePanelState();
}

class _EmployeeHomePanelState extends State<EmployeeHomePanel> {
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  Map<String, dynamic> _profile = {};
  Map<String, dynamic>? _todayAttendance;
  Map<String, dynamic>? _todayLeave;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void didUpdateWidget(covariant EmployeeHomePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.avatarVersion != oldWidget.avatarVersion ||
        (!oldWidget.isActive && widget.isActive)) {
      _load();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.api.profile();
      final now = DateTime.now();
      final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final records = await widget.api.attendance(month);
      final todayKey = _dateKey(now);
      final today = records.cast<Map<String, dynamic>?>().firstWhere(
        (record) =>
            record?['tanggal']?.toString().startsWith(todayKey) ?? false,
        orElse: () => null,
      );
      final todayLeave = widget.api.lastAttendanceLeaveDays[todayKey];
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _todayAttendance = today;
        _todayLeave = todayLeave;
        _now = now;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = ApiService.errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _record(String action) async {
    final hasCheckedIn = _todayAttendance != null;
    final hasCheckedOut =
        _todayAttendance != null && _todayAttendance!['jam_pulang'] != null;

    if (action == 'check-in') {
      if (hasCheckedIn) return;
      if (_todayLeave != null) {
        final label = (_todayLeave?['label']?.toString() ?? 'izin').toLowerCase();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Anda sedang berstatus $label (disetujui HRD) hari ini.',
            ),
          ),
        );
        return;
      }
    } else if (action == 'check-out' && (!hasCheckedIn || hasCheckedOut)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final Map<String, dynamic>? result;
      if (widget.capturePhoto != null) {
        final photo = await widget.capturePhoto!(context);
        if (photo == null || !mounted) return;
        result = await widget.api.recordAttendance(
          action,
          photoBytes: await photo.readAsBytes(),
          photoFileName: photo.name,
        );
      } else {
        result = await captureAndVerifyAttendance(
          context,
          action: action,
          onCheckFace: (bytes, fileName) => widget.api.detectAttendanceFace(
            photoBytes: bytes,
            photoFileName: fileName,
          ),
          onSubmitAttendance: (bytes, fileName) => widget.api.recordAttendance(
            action,
            photoBytes: bytes,
            photoFileName: fileName,
          ),
        );
      }
      if (result == null || !mounted) return;
      final similarity = result['similarity'];
      final baseMessage = action == 'check-in'
          ? 'Presensi Masuk Berhasil'
          : 'Presensi Pulang Berhasil';
      _message(
        similarity != null
            ? '$baseMessage (Kecocokan wajah: $similarity%)'
            : baseMessage,
      );
      await _load();
    } catch (error) {
      if (mounted) _message(ApiService.errorMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _profile.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: HrdTheme.primaryBlue),
      );
    }
    if (_error != null && _profile.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')),
          ],
        ),
      );
    }

    final name = _profile['name']?.toString() ?? 'Papoi';
    final position = _profile['position']?.toString() ??
        _profile['division']?.toString() ??
        'Kepala Divisi';
    final branch = _profile['branch']?.toString() ?? 'Kantor Yogyakarta';

    final attendance = _todayAttendance;
    final todayLeave = _todayLeave;
    final hasCheckedIn = attendance != null;
    final hasCheckedOut =
        attendance != null && attendance['jam_pulang'] != null;
    final canClockIn = !_saving && !hasCheckedIn && todayLeave == null;
    final canClockOut = !_saving && hasCheckedIn && !hasCheckedOut;

    final inTime = hasCheckedIn
        ? _formatTimeDisplay(attendance['jam_masuk']?.toString())
        : (todayLeave != null
              ? '${todayLeave['label'] ?? 'Izin'} (Disetujui)'
              : '--:--');
    final outTime = hasCheckedOut
        ? _formatTimeDisplay(attendance['jam_pulang']?.toString())
        : '--:--';

    return RefreshIndicator(
      onRefresh: _load,
      color: HrdTheme.primaryBlue,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Top LookIn Logo & Profile Avatar
          HrdTopBar(
            showAvatar: true,
            api: widget.api,
            profile: _profile,
            onAvatarTap: widget.onAvatarTap,
          ),
          const SizedBox(height: 12),

          // User Greeting Row
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_greeting(_now.hour)}, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: HrdTheme.primaryBlue,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                position,
                style: const TextStyle(
                  color: HrdTheme.textGrey,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Center Cyan Date, Big Time, and Location
          Center(
            child: Column(
              children: [
                Text(
                  _formattedDate(_now),
                  style: const TextStyle(
                    color: HrdTheme.cyanDate,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatClockTime(_now),
                  style: const TextStyle(
                    fontSize: 54,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF007AFF),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on,
                      size: 16,
                      color: Color(0xFF4B5563),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      branch,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4B5563),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Clock In & Clock Out Cards
          Row(
            children: [
              Expanded(
                child: _ClockActionButton(
                  icon: Icons.login,
                  iconColor: const Color(0xFF10B981),
                  iconBg: const Color(0xFFD1FAE5),
                  label: 'Clock In',
                  isLoading: _saving,
                  enabled: canClockIn,
                  onTap: () => _record('check-in'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _ClockActionButton(
                  icon: Icons.logout,
                  iconColor: const Color(0xFFEF4444),
                  iconBg: const Color(0xFFFEE2E2),
                  label: 'Clock Out',
                  isLoading: _saving,
                  enabled: canClockOut,
                  onTap: () => _record('check-out'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 4 Category Icons: Cuti, Izin, Sakit, Lembur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _CategoryItem(
                icon: Icons.beach_access,
                label: 'Cuti',
                onTap: () => widget.onRequest('cuti'),
              ),
              _CategoryItem(
                icon: Icons.edit_note,
                label: 'Izin',
                onTap: () => widget.onRequest('izin'),
              ),
              _CategoryItem(
                icon: Icons.sick_outlined,
                label: 'Sakit',
                onTap: () => widget.onRequest('sakit'),
              ),
              _CategoryItem(
                icon: Icons.nights_stay_outlined,
                label: 'Lembur',
                onTap: () => widget.onRequest('lembur'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Aktivitas Hari Ini Section
          const Text(
            'Aktivitas Hari Ini',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4B5563),
            ),
          ),
          const SizedBox(height: 10),

          // Aktivitas Card
          if (!hasCheckedIn && todayLeave != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available,
                    color: HrdTheme.primaryBlue,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Status hari ini: ${todayLeave['label'] ?? 'Izin'} (Disetujui HRD)'
                      '${(todayLeave['reason']?.toString().trim().isNotEmpty ?? false) ? ' — ${todayLeave['reason']}' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: HrdTheme.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: HrdTheme.cardShadow,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD1FAE5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.login,
                        color: Color(0xFF10B981),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Jam Masuk',
                            style: TextStyle(
                              fontSize: 12,
                              color: HrdTheme.textGrey,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                inTime,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0066FF),
                                ),
                              ),
                              if (hasCheckedIn &&
                                  attendance['is_late'] == true) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF3E0),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Telat ${attendance['late_minutes'] ?? 0}m',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFE65100),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.logout,
                        color: Color(0xFFEF4444),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Jam Pulang',
                            style: TextStyle(
                              fontSize: 12,
                              color: HrdTheme.textGrey,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                outTime,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0066FF),
                                ),
                              ),
                              if (hasCheckedOut &&
                                  attendance['is_overtime'] == true) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE9FE),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Lembur ${attendance['overtime_minutes'] ?? 0}m',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF5B21B6),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockActionButton extends StatelessWidget {
  const _ClockActionButton({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.isLoading,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = enabled ? Colors.white : const Color(0xFFF3F4F6);
    final activeIconBg = enabled ? iconBg : const Color(0xFFE5E7EB);
    final activeIconColor = enabled ? iconColor : const Color(0xFF9CA3AF);
    final activeLabelColor =
        enabled ? const Color(0xFF8B2500) : const Color(0xFF9CA3AF);

    return Semantics(
      button: true,
      enabled: enabled && !isLoading,
      child: Container(
        decoration: BoxDecoration(
          color: activeBg,
          borderRadius: BorderRadius.circular(18),
          boxShadow: enabled ? HrdTheme.cardShadow : const [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading || !enabled ? null : onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: activeIconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: activeIconColor, size: 28),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: activeLabelColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  const _CategoryItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: HrdTheme.cardShadow,
            ),
            child: Center(
              child: Icon(
                icon,
                size: 30,
                color: HrdTheme.textDark,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF4B5563),
            ),
          ),
        ],
      ),
    );
  }
}

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _greeting(int hour) {
  if (hour < 11) return 'Selamat pagi';
  if (hour < 15) return 'Selamat siang';
  if (hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

String _formattedDate(DateTime date) {
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
}

String _formatClockTime(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _formatTimeDisplay(String? timeStr) {
  if (timeStr == null || timeStr.isEmpty) return '--:--';
  return timeStr;
}
