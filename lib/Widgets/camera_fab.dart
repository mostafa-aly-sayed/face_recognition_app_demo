import 'package:flutter/material.dart';

class CameraFab extends StatelessWidget {
  const CameraFab({
    super.key,
    required this.isProcessing,
    required this.onCaptureFromCamera,
  });

  final bool isProcessing;
  final VoidCallback onCaptureFromCamera;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: () {
        if (isProcessing) return; // don't interrupt recognition
        onCaptureFromCamera();
      },
      backgroundColor: Colors.black,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(
        Icons.camera_alt_rounded,
        color: Colors.white,
        size: 26,
      ),
    );
  }
}
