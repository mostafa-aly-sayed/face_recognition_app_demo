import 'dart:io';

import 'package:face_recognition_demo/Widgets/action_button.dart';
import 'package:face_recognition_demo/Widgets/error_message_card.dart';
import 'package:face_recognition_demo/Widgets/image_preview_card.dart';
import 'package:face_recognition_demo/Widgets/progressing_indicator.dart';
import 'package:face_recognition_demo/Widgets/result_status_card.dart';
import 'package:flutter/material.dart';

class MainBody extends StatelessWidget {
  const MainBody({
    super.key,
    required this.isInitialized,
    required this.isProcessing,
    required this.selectedImage,
    required this.recognizedPerson,
    required this.errorMessage,
    required this.onPickImage,
    required this.onRecognizeFace,
  });

  /// Comes from state in UploadImageScreen
  final bool isInitialized;
  final bool isProcessing;
  final File? selectedImage;
  final String? recognizedPerson;
  final String? errorMessage;

  /// Callbacks from UploadImageScreen
  final VoidCallback onPickImage;
  final VoidCallback onRecognizeFace;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Upload & Verify',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
                letterSpacing: 0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              isInitialized
                  ? 'Select an image and run face recognition.'
                  : 'Preparing recognition engine...',
              style: TextStyle(
                fontSize: 13,
                color: isInitialized
                    ? Colors.grey.shade600
                    : Colors.orange.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                color: Colors.white,
                border: Border.all(
                  color: Colors.grey.shade200,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ImagePreviewCard(imageFile: selectedImage),
                  const SizedBox(height: 22),

                  // Choose image button
                  ActionButton(
                    text: 'Choose Image',
                    icon: Icons.upload_file_rounded,
                    onPressed:
                    (isProcessing || !isInitialized) ? null : onPickImage,
                  ),

                  const SizedBox(height: 16),

                  // Recognize button only if we have an image
                  if (selectedImage != null)
                    ActionButton(
                      text: 'Recognize Face',
                      icon: Icons.face_retouching_natural,
                      onPressed: (!isInitialized || isProcessing)
                          ? null
                          : onRecognizeFace,
                    ),

                  // "Analyzing face..." indicator
                  if (isProcessing) const ProcessingIndicator(),

                  const SizedBox(height: 12),

                  // Result card ONLY when there is a result
                  if (recognizedPerson != null)
                    ResultStatusCard(personName: recognizedPerson!),

                  // Error card ONLY when there is an error
                  if (errorMessage != null)
                    ErrorMessageCard(errorMessage: errorMessage!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
