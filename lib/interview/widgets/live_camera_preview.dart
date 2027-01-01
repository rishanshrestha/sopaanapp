import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class LiveCameraPreview extends StatelessWidget {
  final CameraController? controller;
  final bool isInitialized;
  final bool isPaused;
  final bool isRecording;
  final String cameraFacingLabel;

  const LiveCameraPreview({
    super.key,
    required this.controller,
    required this.isInitialized,
    this.isPaused = false,
    this.isRecording = false,
    this.cameraFacingLabel = 'Initializing...',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0E172A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isInitialized && controller != null && !isPaused)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller!.value.previewSize?.height ?? 320,
                height: controller!.value.previewSize?.width ?? 240,
                child: CameraPreview(controller!),
              ),
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPaused ? Icons.pause_circle_outline : Icons.videocam_off_outlined,
                    color: Colors.white54,
                    size: 40,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isPaused ? 'Interview Paused' : 'Camera Preview Unavailable',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isRecording ? const Color(0xFFEF4444) : const Color(0xFF14B8A6),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isRecording ? 'LIVE · MIC ON' : cameraFacingLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
