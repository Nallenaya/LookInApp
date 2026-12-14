import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'camera_capture_stub.dart'
    if (dart.library.js_interop) 'camera_capture_web.dart' as implementation;

Future<XFile?> captureCameraPhoto(BuildContext context) {
  return implementation.captureCameraPhoto(context);
}
