import 'package:flutter/material.dart';

const _background = Color(0xFF1E0A50);
const _cameraGreen = Color(0xFF079321);
const _guideAmber = Color(0xFFF59E0B);
const _guideWhite = Color(0xFFF9F7FF);

enum AttendanceCameraPhase {
  loading,
  scanning,
  aligned,
  processing,
  success,
  error,
}

typedef AttendanceFaceCheck = Future<Map<String, dynamic>> Function(
  List<int> photoBytes,
  String fileName,
);

typedef AttendanceSubmit = Future<Map<String, dynamic>> Function(
  List<int> photoBytes,
  String fileName,
);

class AttendanceCameraPage extends StatelessWidget {
  const AttendanceCameraPage({
    super.key,
    required this.action,
    required this.preview,
    required this.cameraReady,
    required this.photoCaptured,
    required this.onClose,
    required this.onCapture,
    required this.onRetake,
    required this.onAccept,
    required this.onRetryCamera,
    this.errorMessage,
    this.autoVerify = false,
    this.phase = AttendanceCameraPhase.scanning,
    this.statusMessage,
    this.needsAdjustment = false,
  });

  final String action;
  final Widget preview;
  final bool cameraReady;
  final bool photoCaptured;
  final VoidCallback onClose;
  final VoidCallback onCapture;
  final VoidCallback onRetake;
  final VoidCallback onAccept;
  final VoidCallback onRetryCamera;
  final String? errorMessage;

  /// Mode otomatis untuk presensi: pengguna memposisikan wajah ke frame lalu
  /// sistem otomatis memverifikasi dan mencatat presensi tanpa tombol ambil foto.
  final bool autoVerify;
  final AttendanceCameraPhase phase;
  final String? statusMessage;
  final bool needsAdjustment;

  bool get _isCheckIn => action == 'check-in';

  Color _resolveGuideColor() {
    if (!autoVerify) return _guideWhite.withValues(alpha: 0.9);
    return switch (phase) {
      AttendanceCameraPhase.aligned ||
      AttendanceCameraPhase.processing ||
      AttendanceCameraPhase.success =>
        _cameraGreen,
      AttendanceCameraPhase.scanning when needsAdjustment => _guideAmber,
      _ => _guideWhite.withValues(alpha: 0.92),
    };
  }

  String _resolveInstruction() {
    if (!autoVerify) {
      return photoCaptured
          ? 'Foto siap digunakan untuk presensi.'
          : 'Posisikan wajah di dalam bingkai.';
    }
    return switch (phase) {
      AttendanceCameraPhase.loading => 'Menyiapkan kamera...',
      AttendanceCameraPhase.scanning =>
        statusMessage ?? 'Posisikan wajah tepat di dalam bingkai.',
      AttendanceCameraPhase.aligned =>
        statusMessage ?? 'Wajah tepat di bingkai! Memproses...',
      AttendanceCameraPhase.processing =>
        _isCheckIn
            ? 'Memverifikasi wajah & mencatat presensi masuk...'
            : 'Memverifikasi wajah & mencatat presensi pulang...',
      AttendanceCameraPhase.success =>
        statusMessage ??
            (_isCheckIn ? 'Presensi Masuk Berhasil' : 'Presensi Pulang Berhasil'),
      AttendanceCameraPhase.error => 'Verifikasi wajah belum berhasil.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final title = _isCheckIn ? 'Presensi Masuk' : 'Presensi Pulang';
    final instruction = _resolveInstruction();
    final isSuccess = autoVerify
        ? phase == AttendanceCameraPhase.success
        : photoCaptured;
    final showErrorBox =
        errorMessage != null && (!autoVerify || phase == AttendanceCameraPhase.error);
    final guideColor = _resolveGuideColor();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Tutup kamera',
                    onPressed:
                        autoVerify && phase == AttendanceCameraPhase.processing
                            ? null
                            : onClose,
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'LOOKIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF362071),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  autoVerify ? 'VERIFIKASI WAJAH' : 'PRESENSI FOTO',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                instruction,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: autoVerify &&
                          (phase == AttendanceCameraPhase.aligned ||
                              phase == AttendanceCameraPhase.success)
                      ? const Color(0xFF86EFAC)
                      : autoVerify &&
                              phase == AttendanceCameraPhase.scanning &&
                              needsAdjustment
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFFD8D0EA),
                  fontSize: 13,
                  fontWeight: autoVerify ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (isSuccess)
                            Semantics(
                              label: autoVerify
                                  ? 'Presensi berhasil'
                                  : 'Foto berhasil diambil',
                              child: const ColoredBox(
                                color: _cameraGreen,
                                child: Center(
                                  child: Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 76,
                                  ),
                                ),
                              ),
                            )
                          else if (showErrorBox)
                            ColoredBox(
                              color: const Color(0xFF2A1D40),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            Stack(
                              fit: StackFit.expand,
                              children: [
                                preview,
                                if (cameraReady)
                                  CustomPaint(
                                    painter: _FaceGuidePainter(
                                      guideColor: guideColor,
                                    ),
                                    child: Semantics(
                                      label:
                                          'Panduan posisi wajah, pusatkan wajah di dalam garis oval',
                                      child: const SizedBox.expand(),
                                    ),
                                  )
                                else
                                  const ColoredBox(
                                    color: Color(0xFF2A1D40),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                if (autoVerify &&
                                    phase == AttendanceCameraPhase.processing)
                                  const ColoredBox(
                                    color: Color(0x881E0A50),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircularProgressIndicator(
                                            color: Colors.white,
                                          ),
                                          SizedBox(height: 12),
                                          Text(
                                            'Memverifikasi wajah...',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (autoVerify)
                _AutoVerifyFooter(
                  phase: phase,
                  isCheckIn: _isCheckIn,
                  errorMessage: errorMessage,
                  onRetry: onRetryCamera,
                )
              else ...[
                if (!photoCaptured && errorMessage == null)
                  const Text(
                    'Pastikan wajah terlihat jelas dan pencahayaan cukup.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFD8D0EA), fontSize: 12),
                  )
                else if (photoCaptured)
                  const Text(
                    'Foto belum diverifikasi secara otomatis.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFD8D0EA), fontSize: 12),
                  ),
                const SizedBox(height: 16),
                if (errorMessage != null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onRetryCamera,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  )
                else if (photoCaptured)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onRetake,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Ambil ulang'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: onAccept,
                          style: FilledButton.styleFrom(
                            backgroundColor: _cameraGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Gunakan foto'),
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: cameraReady ? onCapture : null,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Ambil foto'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _background,
                        disabledForegroundColor: Colors.white54,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoVerifyFooter extends StatelessWidget {
  const _AutoVerifyFooter({
    required this.phase,
    required this.isCheckIn,
    required this.errorMessage,
    required this.onRetry,
  });

  final AttendanceCameraPhase phase;
  final bool isCheckIn;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (phase == AttendanceCameraPhase.error || errorMessage != null) {
      return Column(
        children: [
          const Text(
            'Pastikan wajah terlihat jelas di dalam bingkai oval.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFD8D0EA), fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Pindai ulang'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      );
    }

    final isWorking =
        phase == AttendanceCameraPhase.aligned ||
        phase == AttendanceCameraPhase.processing ||
        phase == AttendanceCameraPhase.success;

    final label = switch (phase) {
      AttendanceCameraPhase.loading => 'Menghubungkan ke kamera...',
      AttendanceCameraPhase.scanning =>
        'Otomatis memproses saat wajah tepat di bingkai',
      AttendanceCameraPhase.aligned => 'Wajah terdeteksi, tahan sebentar...',
      AttendanceCameraPhase.processing =>
        isCheckIn ? 'Memproses absen masuk...' : 'Memproses absen keluar...',
      AttendanceCameraPhase.success =>
        isCheckIn ? 'Absen masuk tercatat!' : 'Absen keluar tercatat!',
      AttendanceCameraPhase.error => '',
    };

    return Column(
      children: [
        const Text(
          'Pastikan wajah terlihat jelas dan pencahayaan cukup.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFFD8D0EA), fontSize: 12),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isWorking
                ? _cameraGreen.withValues(alpha: 0.25)
                : const Color(0xFF362071),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isWorking
                  ? _cameraGreen
                  : Colors.white.withValues(alpha: 0.16),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (phase == AttendanceCameraPhase.success)
                const Icon(Icons.check_circle, color: Colors.white, size: 18)
              else
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FaceGuidePainter extends CustomPainter {
  const _FaceGuidePainter({required this.guideColor});

  final Color guideColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = guideColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    const cornerLength = 18.0;
    const inset = 12.0;
    for (final corner in [
      (inset, inset, 1.0, 1.0),
      (size.width - inset, inset, -1.0, 1.0),
      (inset, size.height - inset, 1.0, -1.0),
      (size.width - inset, size.height - inset, -1.0, -1.0),
    ]) {
      final (x, y, directionX, directionY) = corner;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + cornerLength * directionX, y),
        paint,
      );
      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + cornerLength * directionY),
        paint,
      );
    }

    final faceOval = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 0.45),
          width: size.width * 0.48,
          height: size.height * 0.68,
        ),
      );
    final dotPaint = Paint()
      ..color = guideColor
      ..style = PaintingStyle.fill;
    for (final metric in faceOval.computeMetrics()) {
      for (var distance = 0.0; distance < metric.length; distance += 7) {
        final position = metric.getTangentForOffset(distance)?.position;
        if (position != null) canvas.drawCircle(position, 1.4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaceGuidePainter oldDelegate) =>
      oldDelegate.guideColor != guideColor;
}
