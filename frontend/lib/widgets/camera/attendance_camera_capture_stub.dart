import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'attendance_camera_page.dart';

Future<XFile?> captureAttendancePhoto(
  BuildContext context, {
  required String action,
}) {
  return Navigator.of(context).push<XFile>(
    MaterialPageRoute(
      builder: (_) => _NativeAttendanceCameraPage<XFile>(action: action),
    ),
  );
}

Future<Map<String, dynamic>?> captureAndVerifyAttendance(
  BuildContext context, {
  required String action,
  required AttendanceFaceCheck onCheckFace,
  required AttendanceSubmit onSubmitAttendance,
}) {
  return Navigator.of(context).push<Map<String, dynamic>>(
    MaterialPageRoute(
      builder: (_) => _NativeAttendanceCameraPage<Map<String, dynamic>>(
        action: action,
        onCheckFace: onCheckFace,
        onSubmitAttendance: onSubmitAttendance,
      ),
    ),
  );
}

class _NativeAttendanceCameraPage<T> extends StatefulWidget {
  const _NativeAttendanceCameraPage({
    required this.action,
    this.onCheckFace,
    this.onSubmitAttendance,
  });

  final String action;
  final AttendanceFaceCheck? onCheckFace;
  final AttendanceSubmit? onSubmitAttendance;

  @override
  State<_NativeAttendanceCameraPage<T>> createState() =>
      _NativeAttendanceCameraPageState<T>();
}

class _NativeAttendanceCameraPageState<T>
    extends State<_NativeAttendanceCameraPage<T>> {
  CameraController? _controller;
  XFile? _photo;
  String? _errorMessage;
  String? _statusMessage;
  bool _initializing = true;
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
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    _scanTimer?.cancel();
    if (_isAutoVerify &&
        _controller != null &&
        _controller!.value.isInitialized &&
        _phase == AttendanceCameraPhase.error) {
      setState(() {
        _errorMessage = null;
        _alignedStreak = 0;
        _needsAdjustment = false;
        _phase = AttendanceCameraPhase.scanning;
        _statusMessage = 'Posisikan wajah tepat di dalam bingkai.';
      });
      _scheduleScan(const Duration(milliseconds: 450));
      return;
    }

    setState(() {
      _initializing = true;
      _errorMessage = null;
      _photo = null;
      _alignedStreak = 0;
      _needsAdjustment = false;
      _phase = AttendanceCameraPhase.loading;
    });

    try {
      final cameras = await availableCameras();
      final camera = cameras.where(
        (item) => item.lensDirection == CameraLensDirection.front,
      );
      if (camera.isEmpty) {
        throw StateError('Kamera depan tidak ditemukan pada perangkat ini.');
      }

      final controller = CameraController(
        camera.first,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted || _disposed) {
        await controller.dispose();
        return;
      }

      final oldController = _controller;
      _controller = controller;
      if (oldController != null) await oldController.dispose();

      setState(() {
        _phase = AttendanceCameraPhase.scanning;
        _statusMessage = 'Posisikan wajah tepat di dalam bingkai.';
      });
      if (_isAutoVerify) {
        _scheduleScan(const Duration(milliseconds: 500));
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = _cameraErrorMessage(error);
          _phase = AttendanceCameraPhase.error;
        });
      }
    } finally {
      if (mounted) setState(() => _initializing = false);
    }
  }

  String _cameraErrorMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('permission') || message.contains('denied')) {
      return 'Izin kamera ditolak. Izinkan akses kamera di pengaturan perangkat, lalu coba lagi.';
    }
    if (message.contains('not found') || message.contains('no camera')) {
      return 'Kamera depan tidak ditemukan pada perangkat ini.';
    }
    return 'Kamera tidak dapat dibuka. Pastikan kamera tidak sedang digunakan aplikasi lain.';
  }

  void _scheduleScan(Duration delay) {
    _scanTimer?.cancel();
    if (!_isAutoVerify || _disposed || !mounted) return;
    _scanTimer = Timer(delay, _scanAndVerifyStep);
  }

  Future<void> _scanAndVerifyStep() async {
    final controller = _controller;
    if (!_isAutoVerify ||
        _disposed ||
        !mounted ||
        _initializing ||
        _takingPhoto ||
        controller == null ||
        !controller.value.isInitialized ||
        (_phase != AttendanceCameraPhase.scanning &&
            _phase != AttendanceCameraPhase.aligned)) {
      return;
    }

    _takingPhoto = true;
    try {
      final shot = await controller.takePicture();
      final bytes = await shot.readAsBytes();
      if (!mounted || _disposed) return;

      final check = await widget.onCheckFace!(bytes, shot.name);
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
        _scheduleScan(const Duration(milliseconds: 650));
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

      setState(() {
        _phase = AttendanceCameraPhase.processing;
        _errorMessage = null;
        _needsAdjustment = false;
      });

      final finalShot = await controller.takePicture();
      final finalBytes = await finalShot.readAsBytes();
      if (!mounted || _disposed) return;

      final result = await widget.onSubmitAttendance!(finalBytes, finalShot.name);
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
    } finally {
      _takingPhoto = false;
    }
  }

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _takingPhoto) {
      return;
    }
    setState(() => _takingPhoto = true);
    try {
      final photo = await controller.takePicture();
      if (mounted) setState(() => _photo = photo);
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = _cameraErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _scanTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildProportionalPreview(CameraController controller) {
    final previewSize = controller.value.previewSize;
    final isPortrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final ratio = controller.value.aspectRatio > 0
        ? controller.value.aspectRatio
        : 4 / 3;
    final previewWidth = previewSize != null
        ? (isPortrait ? previewSize.height : previewSize.width)
        : (isPortrait ? 3.0 : 3.0 * ratio);
    final previewHeight = previewSize != null
        ? (isPortrait ? previewSize.width : previewSize.height)
        : (isPortrait ? 3.0 * ratio : 3.0);

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewWidth,
          height: previewHeight,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final photo = _photo;

    return AttendanceCameraPage(
      action: widget.action,
      preview: _initializing
          ? const ColoredBox(color: Color(0xFF2A1D40))
          : photo != null
          ? FutureBuilder<Uint8List>(
              future: photo.readAsBytes(),
              builder: (_, snapshot) {
                final bytes = snapshot.data;
                if (bytes == null) {
                  return controller != null && controller.value.isInitialized
                      ? _buildProportionalPreview(controller)
                      : const ColoredBox(color: Color(0xFF2A1D40));
                }
                return Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                );
              },
            )
          : controller != null && controller.value.isInitialized
          ? _buildProportionalPreview(controller)
          : const ColoredBox(color: Color(0xFF2A1D40)),
      cameraReady:
          !_initializing &&
          _errorMessage == null &&
          controller?.value.isInitialized == true &&
          photo == null,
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
      onRetryCamera: _initializeCamera,
    );
  }
}
