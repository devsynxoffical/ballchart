import 'package:fivecourt/core/constants/brand.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

class MicPermissionResult {
  final bool granted;
  final String? message;
  final bool openSettings;

  const MicPermissionResult({
    required this.granted,
    this.message,
    this.openSettings = false,
  });
}

Future<MicPermissionResult> ensureVoicePermissions() async {
  if (kIsWeb) {
    return const MicPermissionResult(
      granted: false,
      message: 'Voice capture is not supported in the browser.',
    );
  }

  var status = await Permission.microphone.status;
  if (!status.isGranted) {
    status = await Permission.microphone.request();
  }

  if (status.isGranted) {
    return const MicPermissionResult(granted: true);
  }

  if (status.isPermanentlyDenied || status.isRestricted) {
    return const MicPermissionResult(
      granted: false,
      openSettings: true,
      message: 'Microphone access is blocked. Open Settings and allow ${Brand.name} to use the Microphone.',
    );
  }

  return const MicPermissionResult(
    granted: false,
    message: 'Microphone permission denied.',
  );
}
