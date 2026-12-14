import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

Future<XFile?> captureCameraPhoto(BuildContext context) {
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
            video: web.MediaTrackConstraints(facingMode: 'environment'.toJS),
            audio: false.toJS,
          ),
        )
        .toDart;
    startupError = null;
  }

  return showDialog<XFile>(
    context: context,
    builder: (_) => _WebCameraDialog(
      cameraStream: cameraStream,
      startupError: startupError,
    ),
  );
}

class _WebCameraDialog extends StatefulWidget {
  const _WebCameraDialog({this.cameraStream, this.startupError});

  final Future<web.MediaStream>? cameraStream;
  final String? startupError;

  @override
  State<_WebCameraDialog> createState() => _WebCameraDialogState();
}

class _WebCameraDialogState extends State<_WebCameraDialog> {
  late final web.HTMLVideoElement _video;
  late final String _viewType;
  web.MediaStream? _stream;
  String? _error;
  bool _cameraReady = false;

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
    _startCamera();
  }

  Future<void> _startCamera() async {
    final startupError = widget.startupError;
    if (startupError != null) {
      setState(() {
        _error = startupError;
      });
      return;
    }

    web.MediaStream? stream;
    try {
      stream = await widget.cameraStream!;
      if (!mounted) {
        _stopStream(stream);
        return;
      }

      _stream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;
      if (mounted) setState(() => _cameraReady = true);
    } catch (error) {
      final activeStream = _stream;
      if (activeStream != null) {
        _stopStream(activeStream);
        _stream = null;
      }
      if (mounted) {
        setState(() => _error = _cameraErrorMessage(error));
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

  void _takePhoto() {
    final width = _video.videoWidth;
    final height = _video.videoHeight;
    if (!_cameraReady || width == 0 || height == 0) return;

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
    final photo = XFile.fromData(
      Uint8List.fromList(bytes),
      mimeType: 'image/jpeg',
      name: 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    Navigator.of(context).pop(photo);
  }

  void _stopStream(web.MediaStream stream) {
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
  }

  @override
  void dispose() {
    _video.pause();
    _video.srcObject = null;
    final stream = _stream;
    if (stream != null) _stopStream(stream);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ambil Foto'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Semantics(
                  label: 'Pratinjau kamera',
                  child: HtmlElementView(viewType: _viewType),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              )
            else
              const Text('Izinkan akses kamera pada browser jika diminta.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: _cameraReady && _error == null ? _takePhoto : null,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Ambil foto'),
        ),
      ],
    );
  }
}
