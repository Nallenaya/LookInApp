import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<XFile?> captureCameraPhoto(BuildContext context) {
  return ImagePicker().pickImage(
    source: ImageSource.camera,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 85,
  );
}
