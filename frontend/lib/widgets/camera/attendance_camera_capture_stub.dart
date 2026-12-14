import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'attendance_camera_page.dart';

Future<XFile?> captureAttendancePhoto(
  BuildContext context, {
  required String action,
}) {
  return Navigator.of(context).push<XFile>(
    MaterialPageRoute(
      builder: (_) => _NativeAttendanceCameraPage(action: action),
    ),
  );
}

class _NativeAttendanceCameraPage extends StatefulWidget {
  const _NativeAttendanceCameraPage({required this.action});

  final String action;

  @override
  State<_NativeAttendanceCameraPage> createState() =>
      _NativeAttendanceCameraPageState();
}

class _NativeAttendanceCameraPageState
    extends State<_NativeAttendanceCameraPage> {
  CameraController? _controller;
  XFile? _photo;
  String? _errorMessage;
  bool _initializing = true;
  bool _takingPhoto = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    setState(() {
      _initializing = true;
      _errorMessage = null;
      _photo = null;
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
      if (!mounted) {
        await controller.dispose();
        return;
      }

      final oldController = _controller;
      _controller = controller;
      if (oldController != null) await oldController.dispose();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _cameraErrorMessage(error));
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
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final photo = _photo;

    return AttendanceCameraPage(
      action: widget.action,
      preview: _initializing
          ? const ColoredBox(color: Color(0xFF2A1D40))
          : controller != null && controller.value.isInitialized
          ? CameraPreview(controller)
          : const ColoredBox(color: Color(0xFF2A1D40)),
      cameraReady:
          !_initializing &&
          _errorMessage == null &&
          controller?.value.isInitialized == true &&
          photo == null,
      photoCaptured: photo != null,
      errorMessage: _errorMessage,
      onClose: () => Navigator.of(context).pop(),
      onCapture: _takePhoto,
      onRetake: () => setState(() => _photo = null),
      onAccept: () {
        if (photo != null) Navigator.of(context).pop(photo);
      },
      onRetryCamera: _initializeCamera,
    );
  }
}
