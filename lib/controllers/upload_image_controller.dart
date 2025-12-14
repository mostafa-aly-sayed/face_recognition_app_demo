import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../services/face_recognition_service.dart';

class UploadImageController extends ChangeNotifier {
  UploadImageController({
    FaceRecognitionService? faceService,
    ImagePicker? picker,
  })  : _faceService = faceService ?? FaceRecognitionService(),
        _picker = picker ?? ImagePicker();

  final FaceRecognitionService _faceService;
  final ImagePicker _picker;

  File? _selectedImage;
  bool _isInitialized = false;
  bool _isProcessing = false;

  String? _recognizedPerson;
  double? _confidence;
  String? _errorMessage;

  // ───────── Public getters (read-only from UI) ─────────

  File? get selectedImage => _selectedImage;
  bool get isInitialized => _isInitialized;
  bool get isProcessing => _isProcessing;

  String? get recognizedPerson => _recognizedPerson;
  double? get confidence => _confidence;
  String? get errorMessage => _errorMessage;

  int get databaseSize => _faceService.databaseSize;

  // ───────── Init / dispose ─────────

  Future<void> initService() async {
    _isInitialized = false;
    _errorMessage = null;
    notifyListeners();

    try {
      await _faceService.initialize();
      _isInitialized = true;
      _errorMessage = null;
    } catch (e) {
      _isInitialized = false;
      _errorMessage = 'Initialization failed: $e';
    }

    notifyListeners();
  }

  // Pick from gallery
  Future<void> pickFromGallery() async {
    try {
      final XFile? imgFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (imgFile != null) {
        _selectedImage = File(imgFile.path);
        _recognizedPerson = null;
        _confidence = null;
        _errorMessage = null;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Failed to pick image: $e';
      notifyListeners();
    }
  }

  // Capture from camera
  Future<void> captureFromCamera() async {
    // 🔹 Guard: only allow camera on Android / iOS to avoid the
    // "cameraDelegate" error you saw on Windows/desktop.
    if (!Platform.isAndroid && !Platform.isIOS) {
      _errorMessage =
      'Camera capture is only supported on Android/iOS in this build.';
      notifyListeners();
      return;
    }

    if (!_isInitialized) {
      _errorMessage = 'Service not initialized';
      notifyListeners();
      return;
    }

    if (_isProcessing) {
      // avoid spam while processing
      return;
    }

    try {
      final XFile? imgFile = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (imgFile != null) {
        // ✅ This is what makes the preview card update
        _selectedImage = File(imgFile.path);
        _recognizedPerson = null;
        _confidence = null;
        _errorMessage = null;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Failed to capture image: $e';
      notifyListeners();
    }
  }

  // Run recognition
  Future<void> recognizeFace() async {
    if (_selectedImage == null) {
      _errorMessage = 'Please select an image first';
      notifyListeners();
      return;
    }

    if (!_isInitialized) {
      _errorMessage = 'Service not initialized';
      notifyListeners();
      return;
    }

    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final Uint8List bytes = await _selectedImage!.readAsBytes();
      final result = await _faceService.recognizeFace(bytes);

      _recognizedPerson = result.personName;
      _confidence = result.confidence;

      if (!result.success && result.personName != 'Unknown') {
        _errorMessage = result.message;
      } else {
        _errorMessage = null;
      }
    } catch (e) {
      _errorMessage = 'Recognition failed: $e';
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _faceService.dispose();
    super.dispose();
  }
}
