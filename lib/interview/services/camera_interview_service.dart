import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraInterviewService {
  CameraController? _controller;
  Timer? _frameTimer;
  bool _isCapturing = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _controller?.value.isInitialized ?? false;

  Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();
    return (statuses[Permission.camera]?.isGranted ?? false) &&
        (statuses[Permission.microphone]?.isGranted ?? false);
  }

  Future<bool> initializeFrontCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return false;

      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final ctrl = CameraController(
        front,
        ResolutionPreset.low,
        enableAudio: false,
      );
      await ctrl.initialize();
      _controller = ctrl;
      return true;
    } catch (_) {
      return false;
    }
  }

  void startSampling({
    Duration interval = const Duration(seconds: 2),
    required Future<void> Function(Uint8List jpegBytes) onFrame,
  }) {
    _frameTimer?.cancel();
    _frameTimer = Timer.periodic(interval, (_) async {
      if (_isCapturing || !isInitialized) return;
      _isCapturing = true;
      try {
        final xfile = await _controller!.takePicture();
        final bytes = await xfile.readAsBytes();
        await onFrame(bytes);
      } catch (_) {
        // Ignore transient camera capture errors
      } finally {
        _isCapturing = false;
      }
    });
  }

  void stopSampling() {
    _frameTimer?.cancel();
    _frameTimer = null;
  }

  Future<void> dispose() async {
    stopSampling();
    await _controller?.dispose();
    _controller = null;
  }
}
