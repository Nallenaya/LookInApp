import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/camera/attendance_camera_capture.dart';
import '../karyawan/riwayat_karyawan.dart';
import '../shared/edit_profile_panel.dart';
import 'home_hrd.dart';
import 'laporan_hrd.dart';
import 'persetujuan_hrd.dart';
import 'profile_hrd.dart';

export '../../theme/app_theme.dart';
export '../../widgets/common_widgets.dart';
export '../shared/change_password_screen.dart';
export '../shared/my_profile_screen.dart';
export '../shared/privacy_policy_screen.dart';
export '../shared/terms_screen.dart';
export 'detail_pengajuan_screen.dart';
export 'home_hrd.dart';
export 'laporan_hrd.dart';
export 'persetujuan_hrd.dart';
export 'profile_hrd.dart';

class HrdDashboard extends StatefulWidget {
  const HrdDashboard({super.key, this.api});

  final ApiService? api;

  @override
  State<HrdDashboard> createState() => _HrdDashboardState();
}

class _HrdDashboardState extends State<HrdDashboard> {
  static const _titles = ['Home', 'Persetujuan', 'Laporan', 'Profil'];

  late final ApiService _api;
  int _selectedIndex = 0;
  int _approvalsRefreshVersion = 0;
  int _visitedHomeCount = 0;
  bool _editingProfile = false;
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _dashboard = {};
  Map<String, dynamic>? _todayAttendance;
  bool _savingAttendance = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? context.read<AuthProvider>().api;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadOverview();
    });
  }

  String _monthKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}';

  String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Map<String, dynamic>? _findTodayAttendance(List<Map<String, dynamic>> rows) {
    final today = _dateKey(DateTime.now());
    for (final row in rows) {
      if (row['tanggal']?.toString().startsWith(today) ?? false) {
        return row;
      }
    }
    return null;
  }

  Future<void> _loadOverview() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final month = _monthKey(DateTime.now());
      final profileFuture = _api.profile();
      final dashboardFuture = _api.hrdDashboard();
      final attendanceFuture = _api.attendance(month);

      final profile = await profileFuture;
      final dashboard = await dashboardFuture;
      final records = await attendanceFuture;

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _dashboard = dashboard;
        _todayAttendance = _findTodayAttendance(records);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = ApiService.errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshSilently() async {
    try {
      final month = _monthKey(DateTime.now());
      final profile = await _api.profile();
      final dashboard = await _api.hrdDashboard();
      final records = await _api.attendance(month);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _dashboard = dashboard;
        _todayAttendance = _findTodayAttendance(records);
      });
    } catch (_) {
      // Keep existing overview data during background refresh.
    }
  }

  Future<void> _recordAttendance(String action) async {
    if (_savingAttendance) return;
    setState(() => _savingAttendance = true);
    try {
      final result = await captureAndVerifyAttendance(
        context,
        action: action,
        onCheckFace: (bytes, fileName) => _api.detectAttendanceFace(
          photoBytes: bytes,
          photoFileName: fileName,
        ),
        onSubmitAttendance: (bytes, fileName) => _api.recordAttendance(
          action,
          photoBytes: bytes,
          photoFileName: fileName,
        ),
      );
      if (result == null || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Presensi berhasil dicatat.',
          ),
        ),
      );
      await _refreshSilently();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiService.errorMessage(error)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _savingAttendance = false);
    }
  }

  void _openHistory() {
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
          body: EmployeeHistoryPanel(api: _api),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
    }
  }

  Widget _overview() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: HrdTheme.primaryBlue),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 40),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loadOverview,
                style: FilledButton.styleFrom(
                  backgroundColor: HrdTheme.primaryBlue,
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    return HrdHomePanel(
      api: _api,
      profile: _profile,
      dashboard: _dashboard,
      todayAttendance: _todayAttendance,
      savingAttendance: _savingAttendance,
      onClockAction: _recordAttendance,
      onOpenHistory: _openHistory,
      onAvatarTap: () => setState(() {
        _selectedIndex = 3;
        _editingProfile = false;
      }),
      onRefresh: _loadOverview,
      onSeeRequests: () => setState(() {
        _selectedIndex = 1;
        _approvalsRefreshVersion++;
        _refreshSilently();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _overview(),
      HrdApprovalsPanel(
        api: _api,
        profile: _profile,
        refreshVersion: _approvalsRefreshVersion,
        onAvatarTap: () => setState(() {
          _selectedIndex = 3;
          _editingProfile = false;
        }),
        onChanged: _loadOverview,
      ),
      HrdReportPanel(
        api: _api,
        dashboard: _dashboard,
        profile: _profile,
        onAvatarTap: () => setState(() {
          _selectedIndex = 3;
          _editingProfile = false;
        }),
      ),
      _editingProfile
          ? ProfilePanel(
              key: const ValueKey('hrd-profile-editor'),
              api: _api,
              onSaved: () {
                setState(() => _editingProfile = false);
                _refreshSilently();
              },
            )
          : HrdProfilePanel(
              api: _api,
              onEdit: () => setState(() => _editingProfile = true),
              onLogout: _logout,
              onProfileChanged: _refreshSilently,
              onOpenHistory: _openHistory,
            ),
    ];

    return Scaffold(
      backgroundColor: HrdTheme.scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: IndexedStack(index: _selectedIndex, children: pages),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_titles.length, (index) {
                final isSelected = _selectedIndex == index;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedIndex = index;
                      if (index != 3) _editingProfile = false;
                      if (index == 0) {
                        _visitedHomeCount++;
                        if (_visitedHomeCount > 0) {
                          _refreshSilently();
                        }
                      } else if (index == 1) {
                        _approvalsRefreshVersion++;
                        _refreshSilently();
                      } else if (index == 2) {
                        _refreshSilently();
                      }
                    });
                  },
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Text(
                      _titles[index],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? HrdTheme.primaryBlue
                            : const Color(0xFF8C95A6),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
