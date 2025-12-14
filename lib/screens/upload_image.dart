
import 'package:face_recognition_demo/Widgets/app_bar.dart';
import 'package:face_recognition_demo/Widgets/camera_fab.dart';
import 'package:face_recognition_demo/Widgets/main_body.dart';
import 'package:flutter/material.dart';

import '../controllers/upload_image_controller.dart';

class UploadImageScreen extends StatefulWidget {
  const UploadImageScreen({Key? key}) : super(key: key);

  @override
  State<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends State<UploadImageScreen> {
  late final UploadImageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = UploadImageController();
    _controller.addListener(_onControllerChanged);
    _controller.initService();
  }

  void _onControllerChanged() {
    // simple: whenever controller calls notifyListeners(), rebuild the screen
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: MainAppBar(
        isInitialized: _controller.isInitialized,
        databaseSize: _controller.databaseSize,
      ),
      body: MainBody(
        isInitialized: _controller.isInitialized,
        isProcessing: _controller.isProcessing,
        selectedImage: _controller.selectedImage,
        recognizedPerson: _controller.recognizedPerson,
        errorMessage: _controller.errorMessage,
        onPickImage: _controller.pickFromGallery,
        onRecognizeFace: _controller.recognizeFace,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: CameraFab(
        isProcessing: _controller.isProcessing,
        onCaptureFromCamera: _controller.captureFromCamera,
      ),
    );
  }
}
