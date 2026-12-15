import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class EmployeeHistoryPanel extends StatefulWidget {
  const EmployeeHistoryPanel({
    super.key,
    required this.api,
    this.avatarVersion = 0,
    this.onAvatarTap,
  });

  final ApiService api;
  final int avatarVersion;
  final VoidCallback? onAvatarTap;

  @override
  State<EmployeeHistoryPanel> createState() => _EmployeeHistoryPanelState();
}

class _EmployeeHistoryPanelState extends State<EmployeeHistoryPanel> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _records = [];
  Map<String, Map<String, dynamic>> _leaveDays = const {};
  bool _loading = true;
  String? _error;

  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Map<String, dynamic>? get _selectedAttendance {
    final key = _historyDateKey(_selectedDate);
    for (final record in _records) {
      if (record['tanggal']?.toString().startsWith(key) ?? false) {
        return record;
      }
    }
    return null;
  }

  Map<String, dynamic>? get _selectedLeave =>
      _leaveDays[_historyDateKey(_selectedDate)];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant EmployeeHistoryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.avatarVersion != oldWidget.avatarVersion) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.api.profile();
      final records = await widget.api.attendance(_monthKey);
      final leaveDays = Map<String, Map<String, dynamic>>.from(
        widget.api.lastAttendanceLeaveDays,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _records = records;
        _leaveDays = leaveDays;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = ApiService.errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeMonth(int offset) {
    final nextMonth = DateTime(_month.year, _month.month + offset);
    _selectMonth(nextMonth);
  }

  void _selectMonth(DateTime month) {
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final day = _selectedDate.day.clamp(1, lastDay);

    setState(() {
      _month = DateTime(month.year, month.month);
      _selectedDate = DateTime(month.year, month.month, day);
    });
    _load();
  }

  Future<void> _chooseMonthAndYear() async {
    final now = DateTime.now();
    var selectedYear = _month.year;
    var selectedMonth = _month.month;
    final years = List.generate(15, (index) => now.year - 5 + index);

    final result = await showDialog<DateTime>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pilih bulan dan tahun'),
          content: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: selectedMonth,
                  decoration: const InputDecoration(labelText: 'Bulan'),
                  items: List.generate(
                    12,
                    (index) => DropdownMenuItem(
                      value: index + 1,
                      child: Text(_historyMonthName(index + 1)),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedMonth = value);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: selectedYear,
                  decoration: const InputDecoration(labelText: 'Tahun'),
                  items: years
                      .map(
                        (year) => DropdownMenuItem(
                          value: year,
                          child: Text('$year'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedYear = value);
                    }
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                DateTime(selectedYear, selectedMonth),
              ),
              child: const Text('Pilih'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      _selectMonth(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _profile.isEmpty && _records.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: HrdTheme.primaryBlue),
      );
    }
    if (_error != null && _profile.isEmpty && _records.isEmpty) {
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

    final attendance = _selectedAttendance;
    final selectedLeave = _selectedLeave;
    final rawIn = attendance?['jam_masuk']?.toString();
    final rawOut = attendance?['jam_pulang']?.toString();
    final inTime = _formatTimeAmPm(rawIn ?? '06:50:00');
    final outTime = _formatTimeAmPm(rawOut ?? '18:00:00');
    final duration = _calculateDurationText(rawIn ?? '06:50:00', rawOut ?? '18:00:00');

    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;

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
                '${_greeting(DateTime.now().hour)}, $name',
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
          const SizedBox(height: 16),

          // Month Switcher Header
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Text(
                  '«',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: HrdTheme.cyanDate,
                  ),
                ),
                onPressed: () => _changeMonth(-1),
              ),
              Text(
                _prevMonthShort(_month),
                style: const TextStyle(
                  fontSize: 14,
                  color: HrdTheme.cyanDate,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _chooseMonthAndYear,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_shortMonthName(_month.month)} ${_month.year}',
                        style: const TextStyle(
                          fontSize: 15,
                          color: HrdTheme.primaryBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: HrdTheme.primaryBlue,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _nextMonthShort(_month),
                style: const TextStyle(
                  fontSize: 14,
                  color: HrdTheme.cyanDate,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Text(
                  '»',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: HrdTheme.cyanDate,
                  ),
                ),
                onPressed: () => _changeMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Days Grid (5 columns per row, matching Riwayat.png)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.88,
            ),
            itemCount: daysInMonth,
            itemBuilder: (context, index) {
              final dayNumber = index + 1;
              final dayDate = DateTime(_month.year, _month.month, dayNumber);
              final dayKey = _historyDateKey(dayDate);
              final leave = _leaveDays[dayKey];
              final isSelected = _selectedDate.year == dayDate.year &&
                  _selectedDate.month == dayDate.month &&
                  _selectedDate.day == dayDate.day;
              final isSunday = dayDate.weekday == DateTime.sunday;
              final dayName = _dayNameShort(dayDate.weekday);
              final (leaveBg, leaveFg) = switch (leave?['type']?.toString()) {
                'sakit' => (HrdTheme.purpleBadgeBg, HrdTheme.purpleBadgeText),
                'izin' => (HrdTheme.orangeBadgeBg, HrdTheme.orangeBadgeText),
                'cuti' => (HrdTheme.blueBadgeBg, HrdTheme.blueBadgeText),
                _ => (Colors.transparent, Colors.transparent),
              };

              return GestureDetector(
                onTap: () {
                  setState(() => _selectedDate = dayDate);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFBAE6FD) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSunday ? FontWeight.w700 : FontWeight.w500,
                          color: isSunday
                              ? const Color(0xFFDC2626)
                              : isSelected
                              ? HrdTheme.primaryBlue
                              : const Color(0xFF374151),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dayNumber.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? HrdTheme.primaryBlue
                              : const Color(0xFF1F2937),
                        ),
                      ),
                      if (leave != null) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: leaveBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            leave['label']?.toString() ?? 'Izin',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: leaveFg,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Daily Attendance Detail Card matching bottom of Riwayat.png
          if (attendance == null && selectedLeave != null)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: HrdTheme.cardShadow,
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCE8FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_available,
                      color: HrdTheme.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${selectedLeave['label'] ?? 'Izin'} (Disetujui HRD)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: HrdTheme.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (selectedLeave['reason']?.toString().trim().isNotEmpty ??
                                  false)
                              ? selectedLeave['reason'].toString()
                              : 'Pengajuan Anda pada tanggal ini telah disetujui.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: HrdTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: HrdTheme.cardShadow,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                // Left Column: Jam Masuk & Jam Pulang
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD1FAE5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.login,
                              color: Color(0xFF10B981),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jam Masuk',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: HrdTheme.textGrey,
                                  ),
                                ),
                                Text(
                                  inTime,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0066FF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEE2E2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.logout,
                              color: Color(0xFFEF4444),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jam Pulang',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: HrdTheme.textGrey,
                                  ),
                                ),
                                Text(
                                  outTime,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0066FF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Vertical Divider
                Container(
                  height: 60,
                  width: 1,
                  color: const Color(0xFFF3F4F6),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                ),

                // Right Column: Total Jam Kerja
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 32,
                        color: Color(0xFF1F2937),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Jam Kerja',
                              style: TextStyle(
                                fontSize: 11,
                                color: HrdTheme.textGrey,
                              ),
                            ),
                            Text(
                              duration,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0066FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatTimeAmPm(String timeStr) {
    if (timeStr.isEmpty) return '-';
    final parts = timeStr.trim().split(':');
    if (parts.length >= 2) {
      int hour = int.tryParse(parts[0]) ?? 0;
      int minute = int.tryParse(parts[1]) ?? 0;
      final ampm = hour >= 12 ? 'PM' : 'AM';
      int h12 = hour % 12;
      if (h12 == 0) h12 = 12;
      return '${h12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $ampm';
    }
    return timeStr;
  }

  static String _calculateDurationText(String inStr, String outStr) {
    if (inStr.isEmpty || outStr.isEmpty) return '-';
    final inParts = inStr.split(':');
    final outParts = outStr.split(':');
    if (inParts.length >= 2 && outParts.length >= 2) {
      int inH = int.tryParse(inParts[0]) ?? 0;
      int inM = int.tryParse(inParts[1]) ?? 0;
      int outH = int.tryParse(outParts[0]) ?? 0;
      int outM = int.tryParse(outParts[1]) ?? 0;
      int totalM = (outH * 60 + outM) - (inH * 60 + inM);
      if (totalM > 0) {
        int h = totalM ~/ 60;
        int m = totalM % 60;
        if (m > 0) {
          return '${h}j ${m}m';
        }
        return '${h}j';
      }
    }
    return '0j';
  }
}

String _historyDateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _greeting(int hour) {
  if (hour < 11) return 'Selamat pagi';
  if (hour < 15) return 'Selamat siang';
  if (hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

String _dayNameShort(int weekday) {
  const names = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jum’at', 'Sabtu', 'Minggu'];
  return names[weekday - 1];
}

String _prevMonthShort(DateTime month) {
  final prev = DateTime(month.year, month.month - 1);
  return _shortMonthName(prev.month);
}

String _nextMonthShort(DateTime month) {
  final next = DateTime(month.year, month.month + 1);
  return _shortMonthName(next.month);
}

String _shortMonthName(int month) => const [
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
][month - 1];

String _historyMonthName(int month) => const [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
][month - 1];
