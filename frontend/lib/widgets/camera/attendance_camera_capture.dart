import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'attendance_camera_capture_stub.dart'
    if (dart.library.js_interop) 'attendance_camera_capture_web.dart'
    as implementation;
import 'attendance_camera_page.dart';
import 'camera_capture.dart' as legacy;

const bool useRedesignedAttendanceCamera = true;

Future<XFile?> captureAttendancePhoto(
  BuildContext context, {
  required String action,
}) {
  if (!useRedesignedAttendanceCamera) {
    return legacy.captureCameraPhoto(context);
  }
  return implementation.captureAttendancePhoto(context, action: action);
}

Future<Map<String, dynamic>?> captureAndVerifyAttendance(
  BuildContext context, {
  required String action,
  required AttendanceFaceCheck onCheckFace,
  required AttendanceSubmit onSubmitAttendance,
}) {
  return implementation.captureAndVerifyAttendance(
    context,
    action: action,
    onCheckFace: onCheckFace,
    onSubmitAttendance: onSubmitAttendance,
  );
}
