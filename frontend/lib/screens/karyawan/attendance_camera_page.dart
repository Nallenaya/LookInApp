import 'package:flutter/material.dart';

const _background = Color(0xFF1E0A50);
const _cameraGreen = Color(0xFF079321);
const _guideWhite = Color(0xFFF9F7FF);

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

  bool get _isCheckIn => action == 'check-in';

  @override
  Widget build(BuildContext context) {
    final title = _isCheckIn ? 'Presensi Masuk' : 'Presensi Pulang';
    final instruction = photoCaptured
        ? 'Foto siap digunakan untuk presensi.'
        : 'Posisikan wajah di dalam bingkai.';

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
                    onPressed: onClose,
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
                child: const Text(
                  'PRESENSI FOTO',
                  style: TextStyle(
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
                style: const TextStyle(color: Color(0xFFD8D0EA), fontSize: 13),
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
                          if (photoCaptured)
                            Semantics(
                              label: 'Foto berhasil diambil',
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
                          else if (errorMessage != null)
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
                                    painter: _FaceGuidePainter(),
                                    child: Semantics(
                                      label: 'Panduan posisi wajah, pusatkan wajah di dalam garis oval',
                                      child: SizedBox.expand(),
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
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
          ),
        ),
      ),
    );
  }
}

class _FaceGuidePainter extends CustomPainter {
  const _FaceGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _guideWhite.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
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
      ..color = _guideWhite.withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;
    for (final metric in faceOval.computeMetrics()) {
      for (var distance = 0.0; distance < metric.length; distance += 7) {
        final position = metric.getTangentForOffset(distance)?.position;
        if (position != null) canvas.drawCircle(position, 1.2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaceGuidePainter oldDelegate) => false;
}
