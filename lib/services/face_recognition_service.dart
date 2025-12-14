import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';
import 'package:image/image.dart' as img;

// 10 enrollment images in assets/enrollment
const List<String> kEnrollmentAssetPaths = [
  'assets/enrollment/Aldo_Paredes.jpeg',
  'assets/enrollment/Bill_Sizemore.jpeg',
  'assets/enrollment/Bob_Hope.jpeg',
  'assets/enrollment/Carmen_Electra.jpeg',
  'assets/enrollment/Choi_Sung_Hong.jpeg',
  'assets/enrollment/Chung_Mong_Joon.jpeg',
  'assets/enrollment/Claire_Hentzen.jpeg',
  'assets/enrollment/Conan_Obrien.jpeg',
  'assets/enrollment/Cristina_Saralegui.jpeg',
];

// Cosine similarity threshold for accepting a match
// If bestSim < this → we treat as Unknown.
const double kSimilarityThreshold = 0.40;

class FaceRecognitionService {
  OrtSession? _recognitionSession;
  bool _isInitialized = false;

  final List<List<double>> _databaseEmbeddings = [];
  final List<String> _databaseNames = [];

  bool get isInitialized => _isInitialized;
  int get databaseSize => _databaseNames.length;

  // ───────────────────────────────────
  // INITIALIZE: load model + enroll faces
  // ───────────────────────────────────
  Future<void> initialize() async {
    if (_isInitialized) return;

    final startTime = DateTime.now();
    print('\n${'=' * 80}');
    print('🔧 INITIALIZATION STARTED at $startTime');
    print('${'=' * 80}');

    try {
      // 1) Load recognition model
      print('\n📍 STEP 1/2: Loading recognition model (w600k_r50.onnx)...');
      final modelBytes = await rootBundle.load('assets/w600k_r50.onnx');
      final buffer = modelBytes.buffer.asUint8List();
      final options = OrtSessionOptions();
      _recognitionSession = OrtSession.fromBuffer(buffer, options);
      print('   ✅ Recognition model loaded.');
      print('   ➜ inputNames: ${_recognitionSession!.inputNames}');
      print('   ➜ outputNames: ${_recognitionSession!.outputNames}');

      // 2) Enroll database from asset images using REAL embeddings
      print('\n📍 STEP 2/2: Enrolling faces from assets/enrollment/...');

      for (final path in kEnrollmentAssetPaths) {
        try {
          print('   ➜ Loading asset: $path');
          final data = await rootBundle.load(path);
          final bytes = data.buffer.asUint8List();

          final decoded = img.decodeImage(bytes);
          if (decoded == null) {
            print('   ❌ Failed to decode image for $path');
            continue;
          }
          print('   🔹 decoded: ${decoded.width}x${decoded.height}');

          final face = _centerCropSquare(decoded);
          print('   🔹 center crop: ${face.width}x${face.height}');

          final aligned = img.copyResize(
            face,
            width: 112,
            height: 112,
            interpolation: img.Interpolation.cubic,
          );
          print('   🔹 resized to: ${aligned.width}x${aligned.height}');

          final embedding = await _extractEmbedding(aligned);
          print('   🔹 embedding length = ${embedding.length}');
          print('   🔹 embedding first 5: ${embedding.take(5).toList()}');

          final name = _nameFromAssetPath(path);
          _databaseNames.add(name);
          _databaseEmbeddings.add(embedding);

          print('   ✅ Enrolled $name (real embedding) from $path');
        } catch (e, st) {
          print('   ❌ Failed enrolling from $path: $e');
          print(st);
        }
      }

      print('   ✅ Enrollment complete. DB size = ${_databaseNames.length}');

      _isInitialized = true;

      final totalMs = DateTime.now().difference(startTime).inMilliseconds;
      print('\n${'=' * 80}');
      print('✅ INITIALIZATION COMPLETE in ${totalMs}ms');
      print('${'=' * 80}\n');
    } catch (e, st) {
      print('\n${'=' * 80}');
      print('❌ INITIALIZATION FAILED: $e');
      print(st);
      print('${'=' * 80}\n');
      _isInitialized = false;
      rethrow;
    }
  }

  String _nameFromAssetPath(String path) {
    final fileName = path.split('/').last; // e.g. Aldo_Paredes.jpeg
    final base = fileName.split('.').first; // Aldo_Paredes
    return base.replaceAll('_', ' ');       // Aldo Paredes
  }

  // ───────────────────────────────────
  // PUBLIC: recognize from gallery image bytes
  // ───────────────────────────────────
  Future<RecognitionResult> recognizeFace(Uint8List imageBytes) async {
    final startTime = DateTime.now();
    print('\n${'🔍' * 20}');
    print('🔍 RECOGNITION STARTED at $startTime');
    print('${'🔍' * 20}');

    if (!_isInitialized) {
      return RecognitionResult(success: false, message: 'Service not initialized');
    }

    if (_databaseEmbeddings.isEmpty) {
      return RecognitionResult(success: false, message: 'Database is empty (enrollment failed).');
    }

    try {
      print('📍 STEP 1: decode + crop + resize + embedding');
      final embedding = await _computeEmbeddingFromBytes(imageBytes);
      print('   🔹 query embedding length = ${embedding.length}');
      print('   🔹 query embedding first 5: ${embedding.take(5).toList()}');

      print('📍 STEP 2: search DB');
      final res = _searchDatabase(embedding);

      final totalMs = DateTime.now().difference(startTime).inMilliseconds;
      print('✅ RECOGNITION COMPLETE in ${totalMs}ms → $res');

      return res;
    } catch (e, st) {
      print('❌ RECOGNITION FAILED: $e');
      print(st);
      return RecognitionResult(success: false, message: 'Error: $e');
    }
  }

  // ───────────────────────── image bytes → 112×112 → embedding ─────────────────────────
  Future<List<double>> _computeEmbeddingFromBytes(Uint8List imageBytes) async {
    print('   🔹 _computeEmbeddingFromBytes: bytes length = ${imageBytes.length}');
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw Exception('Failed to decode image');
    }
    print('   🔹 decoded image: ${decoded.width}x${decoded.height}');

    final face = _centerCropSquare(decoded);
    print('   🔹 center crop: ${face.width}x${face.height}');

    final aligned = img.copyResize(
      face,
      width: 112,
      height: 112,
      interpolation: img.Interpolation.cubic,
    );
    print('   🔹 resized to: ${aligned.width}x${aligned.height}');

    final emb = await _extractEmbedding(aligned);
    print('   🔹 embedding length = ${emb.length}');
    print('   🔹 embedding first 5: ${emb.take(5).toList()}');
    return emb;
  }

  img.Image _centerCropSquare(img.Image image) {
    final w = image.width;
    final h = image.height;
    final size = min(w, h);
    final left = (w - size) ~/ 2;
    final top = (h - size) ~/ 2;
    return img.copyCrop(image, x: left, y: top, width: size, height: size);
  }

  // ───────────────────────── 112×112 → embedding (ONNX) ─────────────────────────
  Future<List<double>> _extractEmbedding(img.Image face) async {
    print('   🧠 _extractEmbedding: start, ${face.width}x${face.height}');
    if (_recognitionSession == null) {
      throw Exception('Recognition session is null');
    }
    if (face.width != 112 || face.height != 112) {
      throw Exception('Face must be 112x112, got ${face.width}x${face.height}');
    }

    // 1) Prepare input tensor: NCHW, BGR, normalized
    final inputData = _imageToFloat32Bgr(face);
    print('   🧠 inputData length = ${inputData.length}');

    final inputTensor = OrtValueTensor.createTensorWithDataList(
      inputData,
      [1, 3, 112, 112],
    );

    // 2) Run model with the correct input name
    final inputNames = _recognitionSession!.inputNames;
    final inputName = inputNames.first; // e.g., "input.1"
    print('   🧠 session inputNames = $inputNames');
    print('   🧠 using inputName: $inputName');

    print('   🧠 calling session.run()...');
    final outputs = _recognitionSession!.run(
      OrtRunOptions(),
      {inputName: inputTensor},
    );
    print('   🧠 run() returned ${outputs.length} outputs');

    // Release only input tensor for now
    inputTensor.release();

    if (outputs.isEmpty || outputs[0] == null) {
      throw Exception('Empty output from recognition model');
    }

    final outputTensor = outputs[0]!;
    final outputValue = outputTensor.value;
    print('   🧠 output value type: ${outputValue.runtimeType}');

    // 3) Interpret output as List<List<num>> or Float32List
    List<double> embedding;

    if (outputValue is List) {
      if (outputValue.isEmpty) {
        throw Exception('Output list is empty');
      }
      final firstRow = outputValue.first;
      if (firstRow is List) {
        embedding = firstRow
            .cast<num>()
            .map((e) => e.toDouble())
            .toList();
        print('   🧠 embedding row length = ${embedding.length}');
      } else if (firstRow is num) {
        // Flat [D]
        embedding = outputValue
            .cast<num>()
            .map((e) => e.toDouble())
            .toList();
        print('   🧠 flat embedding length = ${embedding.length}');
      } else {
        throw Exception('Unexpected inner type: ${firstRow.runtimeType}');
      }
    } else if (outputValue is Float32List) {
      embedding = outputValue.map((e) => e.toDouble()).toList();
      print('   🧠 embedding length (Float32List) = ${embedding.length}');
    } else {
      throw Exception('Unexpected output type: ${outputValue.runtimeType}');
    }

    print('   🧠 raw embedding first 5: ${embedding.take(5).toList()}');

    // 4) Force size 512
    if (embedding.length != 512) {
      print('   🧠 embedding length ${embedding.length}, expected 512. Truncating/padding.');
      if (embedding.length > 512) {
        embedding = embedding.sublist(0, 512);
      } else {
        embedding = [
          ...embedding,
          ...List<double>.filled(512 - embedding.length, 0.0),
        ];
      }
    }

    // 5) Normalize
    final normalized = _normalizeEmbedding(embedding);
    print('   🧠 normalized embedding first 5: ${normalized.take(5).toList()}');
    print('   🧠 normalized embedding length = ${normalized.length}');
    return normalized;
  }

  // NCHW, BGR, (v - 127.5) / 127.5
  Float32List _imageToFloat32Bgr(img.Image image) {
    final w = image.width;
    final h = image.height;
    final data = Float32List(3 * h * w);
    int idx = 0;

    for (int c = 0; c < 3; c++) {
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final p = image.getPixel(x, y);
          late num v;
          if (c == 0) {
            v = p.b; // B
          } else if (c == 1) {
            v = p.g; // G
          } else {
            v = p.r; // R
          }
          data[idx++] = (v - 127.5) / 127.5;
        }
      }
    }

    return data;
  }

  List<double> _normalizeEmbedding(List<double> embedding) {
    double norm = 0.0;
    for (final v in embedding) {
      norm += v * v;
    }
    norm = sqrt(norm);
    if (norm < 1e-10) norm = 1.0;
    return embedding.map((v) => v / norm).toList();
  }

  // ───────────────────────── DB search ─────────────────────────
  RecognitionResult _searchDatabase(List<double> embedding) {
    print('\n   🔍 SEARCH: DB size = ${_databaseEmbeddings.length}');

    double bestSim = -1.0;
    int bestIndex = -1;

    for (int i = 0; i < _databaseEmbeddings.length; i++) {
      final dbEmb = _databaseEmbeddings[i];
      double dot = 0.0;
      for (int j = 0; j < 512; j++) {
        dot += embedding[j] * dbEmb[j];
      }
      print('   🔍 Person $i (${_databaseNames[i]}): ${dot.toStringAsFixed(4)}');
      if (dot > bestSim) {
        bestSim = dot;
        bestIndex = i;
      }
    }

    final threshold = kSimilarityThreshold;
    print('   🔍 Best sim = ${bestSim.toStringAsFixed(4)}, threshold = $threshold');

    if (bestIndex >= 0 && bestSim >= threshold) {
      print('   🔍 Best match: ${_databaseNames[bestIndex]} (sim=${bestSim.toStringAsFixed(4)})');
      return RecognitionResult(
        success: true,
        personName: _databaseNames[bestIndex],
        confidence: bestSim,
        message: 'Match found',
      );
    } else {
      print('   🔍 No match above threshold. Best sim=${bestSim.toStringAsFixed(4)}');
      return RecognitionResult(
        success: false,
        personName: 'Unknown',
        confidence: bestSim,
        message: 'No match found',
      );
    }
  }

  void dispose() {
    print('\n🗑️ DISPOSE: Cleaning up...');
    try {
      _recognitionSession?.release();
      _recognitionSession = null;
      _databaseEmbeddings.clear();
      _databaseNames.clear();
      _isInitialized = false;
      print('🗑️ DISPOSE: ✅ Done');
    } catch (e) {
      print('🗑️ DISPOSE: ❌ Error: $e');
    }
  }
}

class RecognitionResult {
  final bool success;
  final String? personName;
  final double? confidence;
  final String message;

  RecognitionResult({
    required this.success,
    this.personName,
    this.confidence,
    required this.message,
  });

  @override
  String toString() {
    return 'RecognitionResult(success: $success, '
        'person: $personName, '
        'confidence: ${confidence?.toStringAsFixed(3)}, '
        'message: $message)';
  }
}
