import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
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
  int _visitedApprovalsCount = 0;
  bool _editingProfile = false;
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _dashboard = {};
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

  Future<void> _loadOverview() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait<Map<String, dynamic>>([
        _api.profile(),
        _api.hrdDashboard(),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = result[0];
        _dashboard = result[1];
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
      final result = await Future.wait<Map<String, dynamic>>([
        _api.profile(),
        _api.hrdDashboard(),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = result[0];
        _dashboard = result[1];
      });
    } catch (_) {
      // Keep existing overview data during background refresh.
    }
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
      onRefresh: _loadOverview,
      onSeeRequests: () => setState(() {
        _selectedIndex = 1;
        _visitedApprovalsCount++;
        if (_visitedApprovalsCount > 1) {
          _approvalsRefreshVersion++;
        }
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
        onChanged: _loadOverview,
      ),
      HrdReportPanel(
        api: _api,
        dashboard: _dashboard,
        profile: _profile,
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
                        _visitedApprovalsCount++;
                        if (_visitedApprovalsCount > 1) {
                          _approvalsRefreshVersion++;
                        }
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
