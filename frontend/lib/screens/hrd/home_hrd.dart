import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class HrdHomePanel extends StatelessWidget {
  const HrdHomePanel({
    super.key,
    this.api,
    required this.profile,
    required this.dashboard,
    required this.onRefresh,
    required this.onSeeRequests,
    this.todayAttendance,
    this.savingAttendance = false,
    this.onClockAction,
    this.onOpenHistory,
    this.onAvatarTap,
  });

  final ApiService? api;
  final Map<String, dynamic> profile;
  final Map<String, dynamic> dashboard;
  final Future<void> Function() onRefresh;
  final VoidCallback onSeeRequests;
  final Map<String, dynamic>? todayAttendance;
  final bool savingAttendance;
  final ValueChanged<String>? onClockAction;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final summary = dashboard['summary'] is Map
        ? Map<String, dynamic>.from(dashboard['summary'] as Map)
        : <String, dynamic>{};
    final notifications = dashboard['notifications'] is List
        ? (dashboard['notifications'] as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];
    final employees = _count(summary['employee_count']);
    final present = _count(summary['present_count']);
    final rate = employees == 0 ? 0.0 : (present / employees).clamp(0.0, 1.0);
    final now = DateTime.now();

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: HrdTheme.primaryBlue,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Top LookIn Logo & Profile Avatar
          HrdTopBar(
            showAvatar: true,
            api: api,
            profile: profile,
            onAvatarTap: onAvatarTap,
          ),
          const SizedBox(height: 12),

          // User Greeting Row
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_greeting(now.hour)}, ${profile['name'] ?? 'HRD'}',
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
                profile['division']?.toString() ?? 'Divisi SDM',
                style: const TextStyle(
                  color: HrdTheme.textGrey,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Cyan Date
          Text(
            _formattedDate(now),
            style: const TextStyle(
              color: HrdTheme.cyanDate,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),

          if (onClockAction != null) ...[
            _HrdPersonalAttendanceCard(
              todayAttendance: todayAttendance,
              saving: savingAttendance,
              onClockAction: onClockAction!,
              onOpenHistory: onOpenHistory,
            ),
            const SizedBox(height: 12),
          ],

          // Main Attendance Summary Card
          _AttendanceSummaryCard(
            employeeCount: employees,
            presentCount: present,
            rate: rate,
          ),
          const SizedBox(height: 12),

          // 3 Metric Cards: Cuti, Sakit, Menunggu
          Row(
            children: [
              _MetricCard(
                label: 'Cuti',
                count: _count(summary['active_cuti_count']),
                color: const Color(0xFF2855D9),
              ),
              const SizedBox(width: 8),
              _MetricCard(
                label: 'Sakit',
                count: _count(summary['active_sakit_count']),
                color: const Color(0xFF761ACB),
              ),
              const SizedBox(width: 8),
              _MetricCard(
                label: 'Menunggu',
                count: _count(summary['pending_request_count']),
                color: const Color(0xFFF28A00),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Notification Section Header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Notifikasi terbaru',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: HrdTheme.textDark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onSeeRequests,
                child: const Text(
                  'Lihat semua',
                  style: TextStyle(
                    color: HrdTheme.primaryBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Notifications List
          if (notifications.isEmpty)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: HrdTheme.cardShadow,
              ),
              padding: const EdgeInsets.all(16),
              child: const Text(
                'Belum ada notifikasi pengajuan.',
                style: TextStyle(color: Color(0xFF667085), fontSize: 13),
              ),
            )
          else
            ...notifications.map(
              (item) => _NotificationCard(item: item, onTap: onSeeRequests),
            ),
        ],
      ),
    );
  }
}

class _AttendanceSummaryCard extends StatelessWidget {
  const _AttendanceSummaryCard({
    required this.employeeCount,
    required this.presentCount,
    required this.rate,
  });

  final int employeeCount;
  final int presentCount;
  final double rate;

  @override
  Widget build(BuildContext context) {
    final percentage = (rate * 100).round();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: HrdTheme.cardShadow,
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Total karyawan',
                  style: TextStyle(fontSize: 13, color: HrdTheme.textDark),
                ),
              ),
              Text(
                'Hadir hari ini',
                style: TextStyle(fontSize: 13, color: HrdTheme.textDark),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  '$employeeCount',
                  style: const TextStyle(
                    height: 1.05,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: HrdTheme.textDark,
                  ),
                ),
              ),
              Text(
                '$presentCount',
                style: const TextStyle(
                  height: 1.05,
                  color: HrdTheme.greenPresent,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: rate,
              minHeight: 9,
              backgroundColor: const Color(0xFF8E9299),
              color: const Color(0xFF254EEB),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage% karyawan sudah hadir',
            style: const TextStyle(fontSize: 12, color: Color(0xFF6D7077)),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: HrdTheme.cardShadow,
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: HrdTheme.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 30,
                height: 1.05,
                fontWeight: FontWeight.w700,
                color: HrdTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final user = item['user'];
    final name = user is Map
        ? user['name']?.toString() ?? 'Karyawan'
        : 'Karyawan';
    final type = switch (item['type']?.toString()) {
      'cuti' => 'cuti',
      'izin' => 'izin',
      'sakit' => 'izin sakit',
      'lembur' => 'lembur',
      _ => 'pengajuan',
    };
    final status = item['status']?.toString() ?? 'pending';
    final message = status == 'pending'
        ? '$name mengajukan $type'
        : 'Pengajuan $type dari $name ${status == 'approved' ? 'disetujui' : 'ditolak'}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: HrdTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                const Icon(Icons.circle, size: 12, color: Color(0xFF2860E8)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: HrdTheme.textDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _timeAgo(item['created_at']),
                  style: const TextStyle(
                    fontSize: 11,
                    color: HrdTheme.textLightGrey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

int _count(dynamic value) => value is num ? value.toInt() : 0;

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

class _HrdPersonalAttendanceCard extends StatelessWidget {
  const _HrdPersonalAttendanceCard({
    required this.todayAttendance,
    required this.saving,
    required this.onClockAction,
    this.onOpenHistory,
  });

  final Map<String, dynamic>? todayAttendance;
  final bool saving;
  final ValueChanged<String> onClockAction;
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final att = todayAttendance;
    final hasIn = att != null && att['jam_masuk'] != null;
    final hasOut = att != null && att['jam_pulang'] != null;
    final inTime = _shortClock(att?['jam_masuk']?.toString()) ?? '--:--';
    final outTime = _shortClock(att?['jam_pulang']?.toString()) ?? '--:--';
    final isLate = att?['is_late'] == true;
    final lateMinutes = att?['late_minutes'] ?? 0;
    final isOvertime = att?['is_overtime'] == true;
    final overtimeMinutes = att?['overtime_minutes'] ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: HrdTheme.cardShadow,
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Presensi Saya Hari Ini',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: HrdTheme.textDark,
                  ),
                ),
              ),
              if (onOpenHistory != null)
                GestureDetector(
                  onTap: onOpenHistory,
                  child: const Text(
                    'Riwayat >',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: HrdTheme.primaryBlue,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _HrdTimeChip(
                  label: 'Jam Masuk',
                  value: inTime,
                  badgeText: hasIn && isLate ? 'Telat ${lateMinutes}m' : null,
                  badgeBg: const Color(0xFFFFF3E0),
                  badgeColor: const Color(0xFFE65100),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HrdTimeChip(
                  label: 'Jam Pulang',
                  value: outTime,
                  badgeText:
                      hasOut && isOvertime ? 'Lembur ${overtimeMinutes}m' : null,
                  badgeBg: const Color(0xFFEDE9FE),
                  badgeColor: const Color(0xFF5B21B6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      saving || hasIn ? null : () => onClockAction('check-in'),
                  icon: const Icon(Icons.login, size: 17),
                  label: const Text('Clock In'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    disabledBackgroundColor: const Color(0xFFE5E7EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      saving || !hasIn || hasOut
                          ? null
                          : () => onClockAction('check-out'),
                  icon: const Icon(Icons.logout, size: 17),
                  label: const Text('Clock Out'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    disabledBackgroundColor: const Color(0xFFE5E7EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String? _shortClock(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length < 2) return raw;
    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }
}

class _HrdTimeChip extends StatelessWidget {
  const _HrdTimeChip({
    required this.label,
    required this.value,
    this.badgeText,
    this.badgeBg,
    this.badgeColor,
  });

  final String label;
  final String value;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: HrdTheme.textGrey),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: HrdTheme.textDark,
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

String _timeAgo(dynamic value) {
  final createdAt = DateTime.tryParse(value?.toString() ?? '');
  if (createdAt == null) return 'Baru';
  final difference = DateTime.now().difference(createdAt);
  if (difference.isNegative || difference.inMinutes < 1) return 'Baru saja';
  if (difference.inMinutes < 60) return '${difference.inMinutes} mnt';
  if (difference.inHours < 24) return '${difference.inHours} jam';
  if (difference.inDays < 7) return '${difference.inDays} hari';
  return '${(difference.inDays / 7).floor()} mgg';
}
