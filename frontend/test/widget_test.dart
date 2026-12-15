import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/screens/auth/login_screen.dart';
import 'package:frontend/screens/hrd/hrd_dashboard.dart';
import 'package:frontend/screens/karyawan/employee_dashboard.dart';
import 'package:frontend/screens/shared/face_enrollment_screen.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/widgets/camera/attendance_camera_page.dart';

void main() {
  test('API base URL normalization removes trailing slashes', () {
    final api = ApiService();

    api.setBaseUrl('http://localhost:8000/');
    expect(api.baseUrl, 'http://localhost:8000/api');

    api.setBaseUrl('http://localhost:8000/api/');
    expect(api.baseUrl, 'http://localhost:8000/api');
  });

  test(
    'checkAuthStatus preserves session on reload without logging out',
    () async {
      SharedPreferences.setMockInitialValues({
        'token': 'existing_test_token',
        'role': 'karyawan',
        'user_id': 3,
      });

      final auth = AuthProvider();
      await auth.checkAuthStatus();

      expect(auth.isAuthenticated, isTrue);
      expect(auth.token, 'existing_test_token');
      expect(auth.role, 'karyawan');
      expect(auth.userId, 3);
    },
  );

  testWidgets('login screen loads correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AuthProvider())],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    expect(find.text('LookIn Presensi'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('HRD home displays live dashboard summary values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HrdHomePanel(
            profile: const {'name': 'HRD Test'},
            dashboard: const {
              'summary': {
                'employee_count': 75,
                'present_count': 58,
                'attendance_rate': 77,
                'active_cuti_count': 7,
                'active_sakit_count': 3,
                'pending_request_count': 5,
              },
              'notifications': [
                {
                  'type': 'sakit',
                  'status': 'pending',
                  'user': {'name': 'Nadia'},
                  'created_at': '2026-10-31T12:00:00Z',
                },
              ],
            },
            onRefresh: () async {},
            onSeeRequests: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('HRD Test'), findsOneWidget);
    expect(find.text('Total karyawan'), findsOneWidget);
    expect(find.text('75'), findsOneWidget);
    expect(find.text('58'), findsOneWidget);
    expect(find.text('77% karyawan sudah hadir'), findsOneWidget);
    expect(find.text('Notifikasi terbaru'), findsOneWidget);
    expect(find.text('Nadia mengajukan izin sakit'), findsOneWidget);
  });

  testWidgets('HRD dashboard loads and displays backend overview and reports', (
    WidgetTester tester,
  ) async {
    final api = _HrdDashboardApiStub();

    await tester.pumpWidget(MaterialApp(home: HrdDashboard(api: api)));
    await tester.pumpAndSettle();

    expect(api.profileRequests, 2);
    expect(api.dashboardRequests, 1);
    expect(find.textContaining('HRD Integrasi'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Presensi tercatat'), findsOneWidget);
    expect(find.textContaining('42'), findsOneWidget);

    await tester.tap(find.text('Persetujuan'));
    await tester.pumpAndSettle();
    expect(find.text('Persetujuan'), findsWidgets);
    expect(find.text('Nadia Putri'), findsOneWidget);
    await tester.tap(find.text('Setujui').last);
    await tester.pumpAndSettle();
    expect(find.text('Setujui pengajuan?'), findsOneWidget);
    await tester.tap(find.text('Setujui').last);
    await tester.pumpAndSettle();
    expect(api.requestDecision?['status'], 'approved');
  });

  testWidgets('employee history shows selected day attendance and duration', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EmployeeHistoryPanel(api: _HistoryApiStub())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Papoi'), findsOneWidget);
    expect(find.text('Jam Masuk'), findsOneWidget);
    await tester.ensureVisible(find.text('11j 10m'));
    expect(find.text('06:50 AM'), findsOneWidget);
    expect(find.text('06:00 PM'), findsOneWidget);
    expect(find.text('11j 10m'), findsOneWidget);
  });

  testWidgets('employee history can select a different month and year', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _HistoryApiStub();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EmployeeHistoryPanel(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('${DateTime.now().year}'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih bulan dan tahun'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<int>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('${DateTime.now().year - 1}').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Januari').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    expect(find.text('Jan ${DateTime.now().year - 1}'), findsOneWidget);
    expect(api.requestedMonths.last, '${DateTime.now().year - 1}-01');
  });

  testWidgets('employee can submit a request and see its latest status', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _RequestsApiStub();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EmployeeRequestsPanel(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buat Pengajuan'), findsOneWidget);
    expect(find.text('Cuti Tahunan'), findsOneWidget);
    expect(find.text('Status Terakhir'), findsOneWidget);
    expect(find.text('Izin Sakit'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tuliskan keterangan atau alasan...'),
      'Keperluan keluarga',
    );
    await tester.ensureVisible(find.text('Kirim Pengajuan'));
    await tester.tap(find.text('Kirim Pengajuan'));
    await tester.pumpAndSettle();

    expect(api.submittedRequest?['type'], 'cuti');
    expect(api.submittedRequest?['reason'], 'Keperluan keluarga');
    expect(find.text('Pengajuan berhasil dikirim.'), findsOneWidget);
  });

  testWidgets('employee opens camera before clocking in and out', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _AttendanceApiStub();
    var cameraOpens = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeeHomePanel(
            api: api,
            onRequest: (_) {},
            capturePhoto: (_) async {
              cameraOpens++;
              return XFile.fromData(
                Uint8List.fromList([1, 2, 3]),
                name: 'attendance.jpg',
                mimeType: 'image/jpeg',
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    // Before Clock In, Clock Out must not be clickable.
    await tester.tap(find.text('Clock Out'));
    await tester.pump();
    expect(api.actions, isEmpty);
    expect(cameraOpens, 0);

    await tester.tap(find.text('Clock In'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(api.actions, ['check-in']);
    expect(cameraOpens, 1);
    expect(api.photoBytes, [1, 2, 3]);

    // After Clock In, Clock In cannot be clicked again.
    await tester.tap(find.text('Clock In'));
    await tester.pump();
    expect(api.actions, ['check-in']);
    expect(cameraOpens, 1);

    await tester.tap(find.text('Clock Out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(api.actions, ['check-in', 'check-out']);
    expect(cameraOpens, 2);
    expect(api.photoBytes, [1, 2, 3]);
    expect(api.photoFileNames, hasLength(2));

    // After Clock Out, Clock Out cannot be clicked again.
    await tester.tap(find.text('Clock Out'));
    await tester.pump();
    expect(api.actions, ['check-in', 'check-out']);
    expect(cameraOpens, 2);
  });

  testWidgets('canceling the camera does not record attendance', (
    WidgetTester tester,
  ) async {
    final api = _AttendanceApiStub();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeeHomePanel(
            api: api,
            onRequest: (_) {},
            capturePhoto: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    await tester.tap(find.text('Clock In'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(api.actions, isEmpty);
  });

  testWidgets(
    'redesigned attendance camera provides a face guide and capture action',
    (WidgetTester tester) async {
      var captured = false;
      await tester.pumpWidget(
        MaterialApp(
          home: AttendanceCameraPage(
            action: 'check-in',
            preview: const ColoredBox(color: Colors.black),
            cameraReady: true,
            photoCaptured: false,
            onClose: () {},
            onCapture: () => captured = true,
            onRetake: () {},
            onAccept: () {},
            onRetryCamera: () {},
          ),
        ),
      );

      expect(find.text('Presensi Masuk'), findsOneWidget);
      expect(find.text('Posisikan wajah di dalam bingkai.'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Panduan posisi wajah, pusatkan wajah di dalam garis oval',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ambil foto'));
      expect(captured, isTrue);
    },
  );

  testWidgets(
    'redesigned attendance camera confirms photos without claiming verification',
    (WidgetTester tester) async {
      var accepted = false;
      var retaken = false;
      await tester.pumpWidget(
        MaterialApp(
          home: AttendanceCameraPage(
            action: 'check-out',
            preview: const SizedBox.shrink(),
            cameraReady: false,
            photoCaptured: true,
            onClose: () {},
            onCapture: () {},
            onRetake: () => retaken = true,
            onAccept: () => accepted = true,
            onRetryCamera: () {},
          ),
        ),
      );

      expect(find.text('Presensi Pulang'), findsOneWidget);
      expect(find.text('Foto siap digunakan untuk presensi.'), findsOneWidget);
      expect(
        find.text('Foto belum diverifikasi secara otomatis.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ambil ulang'));
      await tester.tap(find.text('Gunakan foto'));
      expect(retaken, isTrue);
      expect(accepted, isTrue);
    },
  );

  testWidgets(
    'auto-verify attendance camera hides manual photo buttons and shows frame status',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AttendanceCameraPage(
            action: 'check-in',
            preview: const ColoredBox(color: Colors.black),
            cameraReady: true,
            photoCaptured: false,
            autoVerify: true,
            phase: AttendanceCameraPhase.scanning,
            statusMessage: 'Geser wajah tepat ke tengah bingkai.',
            needsAdjustment: true,
            onClose: () {},
            onCapture: () {},
            onRetake: () {},
            onAccept: () {},
            onRetryCamera: () {},
          ),
        ),
      );

      expect(find.text('VERIFIKASI WAJAH'), findsOneWidget);
      expect(find.text('Geser wajah tepat ke tengah bingkai.'), findsOneWidget);
      expect(find.text('Ambil foto'), findsNothing);
      expect(find.text('Gunakan foto'), findsNothing);
    },
  );

  testWidgets('employee dashboard uses the four role-specific screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: EmployeeDashboard(api: _EmployeeDashboardApiStub())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.bySemanticsLabel('LookIn'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    expect(find.textContaining('${DateTime.now().year}'), findsWidgets);

    await tester.tap(find.text('Pengajuan'));
    await tester.pump();
    expect(find.text('Buat Pengajuan'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Papoi'), findsOneWidget);
    expect(find.text('Edit Profil'), findsOneWidget);
  });

  testWidgets('face enrollment screen renders status and pose options', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: FaceEnrollmentScreen(api: _EmployeeDashboardApiStub())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Registrasi Wajah'), findsOneWidget);
    expect(find.text('Wajah Terdaftar'), findsOneWidget);
    expect(find.text('Wajah Depan'), findsOneWidget);
    expect(find.text('Ambil Foto dengan Kamera'), findsOneWidget);
  });

  _registerPdfPreviewTest();
  _registerHrdPersonalAttendanceAndOverflowTests();
}

class _EmployeeDashboardApiStub extends ApiService {
  @override
  Future<Map<String, dynamic>> faceStatus() async => {
    'is_face_registered': true,
    'face_recognition_enabled': true,
    'face_enrolled_at': '2026-12-14 14:00:00',
  };
  @override
  Future<Map<String, dynamic>> profile() async => {
    'name': 'Papoi',
    'email': 'papoi@example.com',
    'role': 'karyawan',
  };

  @override
  Future<List<Map<String, dynamic>>> attendance(String month) async => [];

  @override
  Future<List<Map<String, dynamic>>> requests() async => [];

  @override
  Future<Map<String, dynamic>> recordAttendance(
    String action, {
    List<int>? photoBytes,
    String? photoFileName,
  }) async => {};
}

class _HrdDashboardApiStub extends ApiService {
  int profileRequests = 0;
  int dashboardRequests = 0;
  Map<String, dynamic>? requestDecision;

  @override
  Future<Map<String, dynamic>> profile() async {
    profileRequests++;
    return {'name': 'HRD Integrasi'};
  }

  @override
  Future<Map<String, dynamic>> hrdDashboard({
    String? month,
    String? date,
  }) async {
    dashboardRequests++;
    return {
      'summary': {
        'employee_count': 13,
        'present_count': 9,
        'attendance_rate': 69,
        'active_cuti_count': 2,
        'active_sakit_count': 1,
        'pending_request_count': 3,
        'monthly_attendance_count': 42,
        'monthly_request_count': 5,
      },
      'notifications': [],
      'weekly_attendance': [
        {'week': 'M1', 'count': 12},
        {'week': 'M2', 'count': 30},
      ],
      'employee_statuses': [
        {
          'id': 1,
          'name': 'Nadia Putri',
          'email': 'nadia@example.com',
          'status': 'hadir',
          'jam_masuk': '08:00:00',
        },
      ],
      'month':
          '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> attendance(String month) async => [];

  @override
  Future<List<Map<String, dynamic>>> requests() async => [
    {
      'id': 12,
      'type': 'sakit',
      'status': requestDecision?['status'] ?? 'pending',
      'start_date': '2026-10-12',
      'end_date': '2026-10-13',
      'reason': 'Demam, diminta dokter beristirahat.',
      'created_at': '2026-10-11T07:45:00Z',
      'user': {'name': 'Nadia Putri', 'email': 'nadia@example.com'},
    },
  ];

  @override
  Future<Map<String, dynamic>> decideRequest(
    String requestId,
    Map<String, dynamic> data,
  ) async {
    requestDecision = data;
    return {'message': 'Keputusan tersimpan.'};
  }
}

class _HistoryApiStub extends ApiService {
  final List<String> requestedMonths = [];

  @override
  Future<Map<String, dynamic>> profile() async => {'name': 'Papoi'};

  @override
  Future<List<Map<String, dynamic>>> attendance(String month) async {
    requestedMonths.add(month);
    final today = DateTime.now();
    return [
      {
        'tanggal':
            '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}',
        'jam_masuk': '06:50:00',
        'jam_pulang': '18:00:00',
      },
    ];
  }
}

class _RequestsApiStub extends ApiService {
  Map<String, dynamic>? submittedRequest;

  @override
  Future<Map<String, dynamic>> profile() async => {'name': 'Papoi'};

  @override
  Future<List<Map<String, dynamic>>> requests() async => [
    {
      'type': 'sakit',
      'status': 'approved',
      'start_date': '2026-09-15',
      'end_date': '2026-09-15',
    },
  ];

  @override
  Future<Map<String, dynamic>> submitRequest(
    Map<String, dynamic> data, {
    String? attachmentPath,
    List<int>? attachmentBytes,
    String? attachmentFileName,
  }) async {
    submittedRequest = data;
    return {'message': 'Pengajuan berhasil dikirim.'};
  }
}

class _AttendanceApiStub extends ApiService {
  final List<String> actions = [];
  final List<int> photoBytes = [];
  final List<String> photoFileNames = [];
  Map<String, dynamic>? todayAttendance;

  @override
  Future<Map<String, dynamic>> profile() async => {'name': 'Papoi'};

  @override
  Future<List<Map<String, dynamic>>> attendance(String month) async =>
      todayAttendance == null ? [] : [todayAttendance!];

  @override
  Future<Map<String, dynamic>> recordAttendance(
    String action, {
    List<int>? photoBytes,
    String? photoFileName,
  }) async {
    actions.add(action);
    this.photoBytes
      ..clear()
      ..addAll(photoBytes ?? []);
    photoFileNames.add(photoFileName ?? '');
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (action == 'check-in') {
      todayAttendance = {
        'tanggal': today,
        'jam_masuk': '08:00:00',
        'jam_pulang': null,
      };
    } else {
      todayAttendance = {...?todayAttendance, 'jam_pulang': '17:00:00'};
    }
    return {
      'message': action == 'check-in'
          ? 'Check In berhasil'
          : 'Check Out berhasil',
    };
  }
}

class _PdfStubApi extends ApiService {
  int downloadCount = 0;

  @override
  Future<Uint8List> downloadBytes(String url) async {
    downloadCount++;
    return Uint8List.fromList(
      ascii.encode('%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n'),
    );
  }
}

void _registerPdfPreviewTest() {
  testWidgets(
    'DetailPengajuanScreen displays inline PDF preview and opens viewer on Lihat',
    (WidgetTester tester) async {
      final api = _PdfStubApi();
      await tester.pumpWidget(
        MaterialApp(
          home: DetailPengajuanScreen(
            api: api,
            item: {
              'id': 1,
              'type': 'sakit',
              'start_date': '2026-12-14',
              'end_date': '2026-12-15',
              'reason': 'Demam tinggi',
              'attachment': 'attachments/surat_dokter.pdf',
              'attachment_original_name': 'surat_dokter.pdf',
              'user': {
                'name': 'Nallenaya',
                'division': 'Divisi IT',
                'avatar_url': '',
              },
            },
            onDecide: (_, _) async {},
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Preview PDF'), findsOneWidget);
      expect(find.byType(PdfPreview), findsOneWidget);
      expect(api.downloadCount, 1);

      await tester.ensureVisible(find.text('Lihat'));
      await tester.tap(find.text('Lihat'));
      await tester.pump();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('surat_dokter.pdf'), findsWidgets);
    },
  );
}

class _LongAttachmentApprovalsApiStub extends ApiService {
  @override
  Future<List<Map<String, dynamic>>> requests() async => [
    {
      'id': 9,
      'type': 'sakit',
      'status': 'pending',
      'start_date': '2026-12-15',
      'end_date': '2026-12-16',
      'reason': 'Demam tinggi',
      'attachment': 'attachments/surat_keterangan_dokter_sakit_rawat_inap_panjang_banget_2026.pdf',
      'attachment_original_name':
          'surat_keterangan_dokter_sakit_rawat_inap_rumah_sakit_umum_2026.pdf',
      'user': {
        'name': 'Nallenaya',
        'division': 'Programmer',
        'avatar_url': '',
      },
    },
  ];
}

void _registerHrdPersonalAttendanceAndOverflowTests() {
  testWidgets(
    'HrdHomePanel displays personal attendance card with clock actions and badges',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? tappedAction;
      var openedHistory = false;

      Widget buildPanel(Map<String, dynamic>? attendance) {
        return MaterialApp(
          home: Scaffold(
            body: HrdHomePanel(
              profile: const {'name': 'HRD Integrasi', 'position': 'HR Manager'},
              dashboard: const {
                'summary': {
                  'employee_count': 4,
                  'present_count': 3,
                  'late_count': 1,
                  'pending_requests': 1,
                  'on_leave_count': 0,
                  'attendance_rate': 75,
                },
                'notifications': [],
              },
              todayAttendance: attendance,
              onRefresh: () async {},
              onSeeRequests: () {},
              onClockAction: (action) => tappedAction = action,
              onOpenHistory: () => openedHistory = true,
            ),
          ),
        );
      }

      await tester.pumpWidget(buildPanel(null));
      expect(find.text('Presensi Saya Hari Ini'), findsOneWidget);
      await tester.tap(find.text('Clock In'));
      expect(tappedAction, 'check-in');

      await tester.tap(find.text('Riwayat >'));
      expect(openedHistory, isTrue);

      await tester.pumpWidget(
        buildPanel(const {
          'tanggal': '2026-12-15',
          'jam_masuk': '08:15:00',
          'jam_pulang': '17:30:00',
          'is_late': true,
          'late_minutes': 15,
          'is_overtime': true,
          'overtime_minutes': 30,
        }),
      );

      expect(find.text('08:15'), findsOneWidget);
      expect(find.text('17:30'), findsOneWidget);
      expect(find.text('Telat 15m'), findsOneWidget);
      expect(find.text('Lembur 30m'), findsOneWidget);
    },
  );

  testWidgets(
    'HrdApprovalsPanel handles long PDF attachment filenames without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HrdApprovalsPanel(
              api: _LongAttachmentApprovalsApiStub(),
              onChanged: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'surat_keterangan_dokter_sakit_rawat_inap_rumah_sakit_umum_2026.pdf',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'ApiService resolves per-user avatar endpoint when user id is present',
    () {
      final api = ApiService();
      api.setBaseUrl('http://127.0.0.1:8000');

      expect(
        api.avatarEndpointForUser({'id': 7, 'avatar': 'avatars/foto.jpg'}),
        'http://127.0.0.1:8000/api/users/7/avatar?v=avatars%2Ffoto.jpg',
      );
      expect(
        api.avatarEndpointForUser({'avatar': 'avatars/saya.jpg'}),
        'http://127.0.0.1:8000/api/profile/avatar?v=avatars%2Fsaya.jpg',
      );
      expect(api.avatarEndpointForUser({'id': 7}), isNull);
    },
  );

  testWidgets(
    'HrdTopBar aligns logo and profile avatar cleanly across HRD and employee views',
    (WidgetTester tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: HrdTopBar(
                showAvatar: true,
                profile: const {'name': 'Nallenaya'},
                onAvatarTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final barBox = tester.getRect(find.byType(HrdTopBar));
      expect(barBox.left, 16);
      expect(barBox.height, 40);
      expect(find.bySemanticsLabel('LookIn'), findsOneWidget);
      expect(find.text('N'), findsOneWidget);

      await tester.tap(find.text('N'));
      expect(tapped, isTrue);
    },
  );

  testWidgets(
    'employee screens show approved leave status, prevent clock-in, and deduct leave quota',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _ApprovedLeaveApiStub();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmployeeHomePanel(api: api, onRequest: (_) {}),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.text('Status hari ini: Cuti (Disetujui HRD) — Acara keluarga'),
        findsOneWidget,
      );
      await tester.tap(find.text('Clock In'));
      await tester.pump();
      expect(api.clockActions, isEmpty);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EmployeeHistoryPanel(api: api)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Cuti (Disetujui HRD)'), findsOneWidget);
      expect(find.text('Acara keluarga'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EmployeeRequestsPanel(api: api)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Sisa Cuti: 7'), findsOneWidget);
    },
  );
}

class _ApprovedLeaveApiStub extends ApiService {
  final List<String> clockActions = [];

  static String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Map<String, Map<String, dynamic>> get lastAttendanceLeaveDays => {
    _todayKey: {
      'request_id': 1,
      'type': 'cuti',
      'label': 'Cuti',
      'reason': 'Acara keluarga',
    },
  };

  @override
  Map<String, dynamic>? get lastLeaveBalance => {
    'annual_quota': 10,
    'used_days': 3,
    'remaining_days': 7,
  };

  @override
  Future<Map<String, dynamic>> profile() async => {'name': 'Nallenaya'};

  @override
  Future<List<Map<String, dynamic>>> attendance(String month) async => [];

  @override
  Future<Map<String, dynamic>> recordAttendance(
    String action, {
    List<int>? photoBytes,
    String? photoFileName,
  }) async {
    clockActions.add(action);
    return {};
  }

  @override
  Future<List<Map<String, dynamic>>> requests() async => [
    {
      'id': 1,
      'type': 'cuti',
      'status': 'approved',
      'start_date': _todayKey,
      'end_date': _todayKey,
      'reason': 'Acara keluarga',
    },
  ];
}
