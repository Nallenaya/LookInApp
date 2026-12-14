import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

import '../../services/api_service.dart';
import 'attendance_camera_page.dart';

Future<XFile?> captureAttendancePhoto(
  BuildContext context, {
  required String action,
}) {
  final (cameraStream, startupError) = _openWebUserCamera();
  return Navigator.of(context).push<XFile>(
    MaterialPageRoute(
      builder: (_) => _WebAttendanceCameraPage<XFile>(
        action: action,
        cameraStream: cameraStream,
        startupError: startupError,
      ),
    ),
  );
}

Future<Map<String, dynamic>?> captureAndVerifyAttendance(
  BuildContext context, {
  required String action,
  required AttendanceFaceCheck onCheckFace,
  required AttendanceSubmit onSubmitAttendance,
}) {
  final (cameraStream, startupError) = _openWebUserCamera();
  return Navigator.of(context).push<Map<String, dynamic>>(
    MaterialPageRoute(
      builder: (_) => _WebAttendanceCameraPage<Map<String, dynamic>>(
        action: action,
        cameraStream: cameraStream,
        startupError: startupError,
        onCheckFace: onCheckFace,
        onSubmitAttendance: onSubmitAttendance,
      ),
    ),
  );
}

(Future<web.MediaStream>?, String?) _openWebUserCamera() {
  if (!web.window.isSecureContext) {
    return (
      null,
      'Kamera browser hanya bisa digunakan melalui HTTPS atau localhost.',
    );
  }
  final stream = web.window.navigator.mediaDevices
      .getUserMedia(
        web.MediaStreamConstraints(
          video: web.MediaTrackConstraints(facingMode: 'user'.toJS),
          audio: false.toJS,
        ),
      )
      .toDart;
  return (stream, null);
}

class _WebAttendanceCameraPage<T> extends StatefulWidget {
  const _WebAttendanceCameraPage({
    required this.action,
    required this.cameraStream,
    required this.startupError,
    this.onCheckFace,
    this.onSubmitAttendance,
  });

  final String action;
  final Future<web.MediaStream>? cameraStream;
  final String? startupError;
  final AttendanceFaceCheck? onCheckFace;
  final AttendanceSubmit? onSubmitAttendance;

  @override
  State<_WebAttendanceCameraPage<T>> createState() =>
      _WebAttendanceCameraPageState<T>();
}

class _WebAttendanceCameraPageState<T>
    extends State<_WebAttendanceCameraPage<T>> {
  late final web.HTMLVideoElement _video;
  late final String _viewType;
  web.MediaStream? _stream;
  XFile? _photo;
  String? _errorMessage;
  String? _statusMessage;
  bool _cameraReady = false;
  bool _takingPhoto = false;
  bool _needsAdjustment = false;
  bool _disposed = false;
  int _alignedStreak = 0;
  AttendanceCameraPhase _phase = AttendanceCameraPhase.loading;
  Timer? _scanTimer;

  bool get _isAutoVerify =>
      widget.onCheckFace != null && widget.onSubmitAttendance != null;

  @override
  void initState() {
    super.initState();
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.display = 'block'
      ..style.objectFit = 'cover'
      ..style.objectPosition = 'center'
      ..style.backgroundColor = '#111827';
    _viewType = 'attendance-camera-${identityHashCode(this)}';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int _) => _video,
    );
    _startCamera(widget.cameraStream, widget.startupError);
  }

  Future<void> _startCamera(
    Future<web.MediaStream>? cameraStream,
    String? startupError,
  ) async {
    if (startupError != null) {
      if (mounted) {
        setState(() {
          _errorMessage = startupError;
          _phase = AttendanceCameraPhase.error;
        });
      }
      return;
    }

    try {
      final stream = await cameraStream!;
      if (!mounted || _disposed) {
        _stopStream(stream);
        return;
      }

      _stream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;

      // Tunggu hingga dimensi video tersedia sebelum memulai pemindaian.
      for (var i = 0; i < 20 && _video.videoWidth == 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (!mounted || _disposed) return;
      }

      if (!mounted || _disposed) return;
      setState(() {
        _cameraReady = true;
        _phase = AttendanceCameraPhase.scanning;
        _statusMessage = 'Posisikan wajah tepat di dalam bingkai.';
        _needsAdjustment = false;
      });
      if (_isAutoVerify) {
        _scheduleScan(const Duration(milliseconds: 450));
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = _cameraErrorMessage(error);
          _phase = AttendanceCameraPhase.error;
        });
      }
    }
  }

  String _cameraErrorMessage(Object error) {
    final message = error.toString();
    if (message.contains('NotAllowedError') ||
        message.contains('PermissionDeniedError')) {
      return 'Izin kamera ditolak. Izinkan akses kamera untuk situs ini, lalu coba lagi.';
    }
    if (message.contains('NotFoundError') ||
        message.contains('DevicesNotFoundError')) {
      return 'Kamera tidak ditemukan pada perangkat ini.';
    }
    if (message.contains('NotReadableError') ||
        message.contains('TrackStartError')) {
      return 'Kamera sedang digunakan aplikasi lain. Tutup aplikasi tersebut lalu coba lagi.';
    }
    return 'Kamera tidak dapat dibuka. Pastikan browser mendukung kamera dan izinnya sudah diberikan.';
  }

  Future<void> _retryCamera() async {
    _scanTimer?.cancel();
    if (_isAutoVerify && _stream != null && _cameraReady) {
      setState(() {
        _errorMessage = null;
        _alignedStreak = 0;
        _needsAdjustment = false;
        _phase = AttendanceCameraPhase.scanning;
        _statusMessage = 'Posisikan wajah tepat di dalam bingkai.';
      });
      _scheduleScan(const Duration(milliseconds: 400));
      return;
    }

    _stopActiveStream();
    final (stream, startupError) = _openWebUserCamera();
    if (startupError != null) {
      setState(() {
        _errorMessage = startupError;
        _phase = AttendanceCameraPhase.error;
      });
      return;
    }
    setState(() {
      _cameraReady = false;
      _errorMessage = null;
      _alignedStreak = 0;
      _needsAdjustment = false;
      _phase = AttendanceCameraPhase.loading;
    });
    await _startCamera(stream, null);
  }

  Uint8List? _captureSquareFrame({int maxDim = 640, double quality = 0.85}) {
    final width = _video.videoWidth;
    final height = _video.videoHeight;
    if (!_cameraReady || width == 0 || height == 0) return null;

    final side = math.min(width, height);
    final sx = (width - side) ~/ 2;
    final sy = (height - side) ~/ 2;
    final target = math.min(side, maxDim);

    final canvas = web.HTMLCanvasElement()
      ..width = target
      ..height = target;
    final canvasContext =
        canvas.getContext('2d') as web.CanvasRenderingContext2D;
    canvasContext.drawImage(
      _video,
      sx,
      sy,
      side,
      side,
      0,
      0,
      target,
      target,
    );

    final dataUrl = canvas.toDataURL('image/jpeg', quality.toJS);
    final bytes = base64Decode(dataUrl.substring(dataUrl.indexOf(',') + 1));
    return Uint8List.fromList(bytes);
  }

  void _scheduleScan(Duration delay) {
    _scanTimer?.cancel();
    if (!_isAutoVerify || _disposed || !mounted) return;
    _scanTimer = Timer(delay, _scanAndVerifyStep);
  }

  Future<void> _scanAndVerifyStep() async {
    if (!_isAutoVerify ||
        _disposed ||
        !mounted ||
        !_cameraReady ||
        (_phase != AttendanceCameraPhase.scanning &&
            _phase != AttendanceCameraPhase.aligned)) {
      return;
    }

    final frameBytes = _captureSquareFrame(maxDim: 480, quality: 0.78);
    if (frameBytes == null) {
      _scheduleScan(const Duration(milliseconds: 400));
      return;
    }

    try {
      final check = await widget.onCheckFace!(
        frameBytes,
        'scan_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (!mounted || _disposed) return;

      final aligned = check['aligned'] == true;
      final reason = check['reason']?.toString() ?? '';
      final message = check['message']?.toString() ?? '';

      if (!aligned) {
        setState(() {
          _alignedStreak = 0;
          _phase = AttendanceCameraPhase.scanning;
          _needsAdjustment = reason != 'WAJAH_TIDAK_TERDETEKSI';
          _statusMessage = message.isNotEmpty
              ? message
              : 'Posisikan wajah tepat di dalam bingkai.';
        });
        _scheduleScan(const Duration(milliseconds: 550));
        return;
      }

      if (reason != 'FALLBACK' && _alignedStreak == 0) {
        setState(() {
          _alignedStreak = 1;
          _phase = AttendanceCameraPhase.aligned;
          _needsAdjustment = false;
          _statusMessage = 'Wajah tepat di bingkai! Tahan sebentar...';
        });
        _scheduleScan(const Duration(milliseconds: 350));
        return;
      }

      await _submitAttendanceFrame();
    } catch (error) {
      if (!mounted || _disposed) return;
      setState(() {
        _phase = AttendanceCameraPhase.error;
        _errorMessage = ApiService.errorMessage(error);
      });
    }
  }

  Future<void> _submitAttendanceFrame() async {
    if (!mounted || _disposed) return;
    final submitBytes = _captureSquareFrame(maxDim: 720, quality: 0.88);
    if (submitBytes == null) {
      setState(() {
        _alignedStreak = 0;
        _phase = AttendanceCameraPhase.scanning;
      });
      _scheduleScan(const Duration(milliseconds: 400));
      return;
    }

    setState(() {
      _phase = AttendanceCameraPhase.processing;
      _errorMessage = null;
      _needsAdjustment = false;
    });

    try {
      final result = await widget.onSubmitAttendance!(
        submitBytes,
        'attendance_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (!mounted || _disposed) return;

      final similarity = result['similarity'];
      setState(() {
        _phase = AttendanceCameraPhase.success;
        _statusMessage = similarity != null
            ? 'Presensi berhasil (Kecocokan: $similarity%)'
            : 'Presensi berhasil dicatat';
      });
      await Future<void>.delayed(const Duration(milliseconds: 850));
      if (!mounted || _disposed) return;
      Navigator.of(context).pop(result as T);
    } catch (error) {
      if (!mounted || _disposed) return;
      setState(() {
        _alignedStreak = 0;
        _phase = AttendanceCameraPhase.error;
        _errorMessage = ApiService.errorMessage(error);
      });
    }
  }

  void _takePhoto() {
    if (!_cameraReady || _takingPhoto) return;
    setState(() => _takingPhoto = true);
    try {
      final bytes = _captureSquareFrame(maxDim: 1024, quality: 0.85);
      if (bytes == null) return;
      setState(() {
        _photo = XFile.fromData(
          bytes,
          mimeType: 'image/jpeg',
          name: 'attendance_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
      });
    } catch (error) {
      setState(() => _errorMessage = _cameraErrorMessage(error));
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  void _stopStream(web.MediaStream stream) {
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
  }

  void _stopActiveStream() {
    final stream = _stream;
    if (stream != null) {
      _stopStream(stream);
      _stream = null;
    }
    _video.pause();
    _video.srcObject = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _scanTimer?.cancel();
    _stopActiveStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return AttendanceCameraPage(
      action: widget.action,
      preview: HtmlElementView(viewType: _viewType),
      cameraReady: _cameraReady && photo == null,
      photoCaptured: photo != null,
      errorMessage: _errorMessage,
      autoVerify: _isAutoVerify,
      phase: _phase,
      statusMessage: _statusMessage,
      needsAdjustment: _needsAdjustment,
      onClose: () => Navigator.of(context).pop(),
      onCapture: _takePhoto,
      onRetake: () => setState(() => _photo = null),
      onAccept: () {
        if (photo != null) Navigator.of(context).pop(photo as T);
      },
      onRetryCamera: _retryCamera,
    );
  }
}
