import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

import 'attendance_camera_page.dart';

Future<XFile?> captureAttendancePhoto(
  BuildContext context, {
  required String action,
}) {
  final Future<web.MediaStream>? cameraStream;
  final String? startupError;
  if (!web.window.isSecureContext) {
    cameraStream = null;
    startupError =
        'Kamera browser hanya bisa digunakan melalui HTTPS atau localhost.';
  } else {
    cameraStream = web.window.navigator.mediaDevices
        .getUserMedia(
          web.MediaStreamConstraints(
            video: web.MediaTrackConstraints(facingMode: 'user'.toJS),
            audio: false.toJS,
          ),
        )
        .toDart;
    startupError = null;
  }

  return Navigator.of(context).push<XFile>(
    MaterialPageRoute(
      builder: (_) => _WebAttendanceCameraPage(
        action: action,
        cameraStream: cameraStream,
        startupError: startupError,
      ),
    ),
  );
}

class _WebAttendanceCameraPage extends StatefulWidget {
  const _WebAttendanceCameraPage({
    required this.action,
    required this.cameraStream,
    required this.startupError,
  });

  final String action;
  final Future<web.MediaStream>? cameraStream;
  final String? startupError;

  @override
  State<_WebAttendanceCameraPage> createState() =>
      _WebAttendanceCameraPageState();
}

class _WebAttendanceCameraPageState extends State<_WebAttendanceCameraPage> {
  late final web.HTMLVideoElement _video;
  late final String _viewType;
  web.MediaStream? _stream;
  XFile? _photo;
  String? _errorMessage;
  bool _cameraReady = false;
  bool _takingPhoto = false;

  @override
  void initState() {
    super.initState();
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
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
      if (mounted) setState(() => _errorMessage = startupError);
      return;
    }

    try {
      final stream = await cameraStream!;
      if (!mounted) {
        _stopStream(stream);
        return;
      }

      _stream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;
      if (mounted) setState(() => _cameraReady = true);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _cameraErrorMessage(error));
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
    _stopActiveStream();
    if (!web.window.isSecureContext) {
      setState(() {
        _errorMessage =
            'Kamera browser hanya bisa digunakan melalui HTTPS atau localhost.';
      });
      return;
    }
    setState(() {
      _cameraReady = false;
      _errorMessage = null;
    });
    final stream = web.window.navigator.mediaDevices
        .getUserMedia(
          web.MediaStreamConstraints(
            video: web.MediaTrackConstraints(facingMode: 'user'.toJS),
            audio: false.toJS,
          ),
        )
        .toDart;
    await _startCamera(stream, null);
  }

  void _takePhoto() {
    final width = _video.videoWidth;
    final height = _video.videoHeight;
    if (!_cameraReady || width == 0 || height == 0 || _takingPhoto) return;

    setState(() => _takingPhoto = true);
    try {
      final scale = (1024 / width)
          .clamp(0.0, 1.0)
          .toDouble()
          .clamp(0.0, 1024 / height);
      final canvas = web.HTMLCanvasElement()
        ..width = (width * scale).round()
        ..height = (height * scale).round();
      final canvasContext =
          canvas.getContext('2d') as web.CanvasRenderingContext2D;
      canvasContext.drawImage(_video, 0, 0, canvas.width, canvas.height);

      final dataUrl = canvas.toDataURL('image/jpeg', 0.85.toJS);
      final bytes = base64Decode(dataUrl.substring(dataUrl.indexOf(',') + 1));
      setState(() {
        _photo = XFile.fromData(
          Uint8List.fromList(bytes),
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
      onClose: () => Navigator.of(context).pop(),
      onCapture: _takePhoto,
      onRetake: () => setState(() => _photo = null),
      onAccept: () {
        if (photo != null) Navigator.of(context).pop(photo);
      },
      onRetryCamera: _retryCamera,
    );
  }
}
