import 'dart:io';
import 'package:camera/camera.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// The result of a camera/scan operation.
class CameraResult {
  /// The captured/scanned files as XFile instances.
  final List<XFile> files;
  final bool wasScanned; // true if edge-detection crop was applied

  const CameraResult({required this.files, this.wasScanned = false});
}

/// All camera & document scanning logic, completely decoupled from UI.
class CameraService {
  // ---------------------------------------------------------------------------
  // Singleton
  // ---------------------------------------------------------------------------
  CameraService._();
  static final CameraService instance = CameraService._();

  CameraController? _controller;
  List<CameraDescription>? _cameras;

  // ---------------------------------------------------------------------------
  // Permissions
  // ---------------------------------------------------------------------------

  /// Requests camera permission.
  /// Returns [true] if granted, [false] otherwise.
  Future<bool> requestCameraPermission() async {
    if (kIsWeb) return true; // web uses browser prompt automatically
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      debugPrint('Camera permission denied: $status');
    }
    return status.isGranted;
  }

  /// Opens the app-settings page so the user can grant permission manually.
  Future<void> openPermissionSettings() async {
    await openAppSettings();
  }

  // ---------------------------------------------------------------------------
  // Camera lifecycle
  // ---------------------------------------------------------------------------

  /// Returns the list of available cameras. Cached after the first call.
  Future<List<CameraDescription>> getAvailableCameras() async {
    _cameras ??= await availableCameras();
    return _cameras!;
  }

  /// Initialises a [CameraController] for the given [camera].
  /// Disposes any previously active controller first.
  Future<CameraController> initController(CameraDescription camera) async {
    await disposeController();
    _controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await _controller!.initialize();
    } on CameraException catch (e) {
      debugPrint('Camera initialization error: $e');
      await disposeController();
      throw Exception('Failed to initialize camera: ${e.description ?? e.code}');
    } catch (e) {
      debugPrint('Camera initialization error: $e');
      await disposeController();
      throw Exception('Failed to initialize camera: $e');
    }
    return _controller!;
  }

  /// Gracefully disposes the active [CameraController].
  Future<void> disposeController() async {
    try {
      await _controller?.dispose();
    } catch (_) {}
    _controller = null;
  }

  // ---------------------------------------------------------------------------
  // Capture
  // ---------------------------------------------------------------------------

  /// Takes a photo using the active controller, saves it to a temp [XFile].
  /// Throws if no controller is initialised.
  Future<XFile> capturePhoto() async {
    if (_controller == null) {
      throw StateError('Camera controller not initialized. Call initController() first.');
    }
    if (!_controller!.value.isInitialized) {
      throw StateError('Camera controller not ready. Wait for initialization to complete.');
    }
    try {
      return await _controller!.takePicture();
    } on CameraException catch (e) {
      debugPrint('Camera capture error: $e');
      throw Exception('Failed to capture photo: ${e.description ?? e.code}');
    } catch (e) {
      debugPrint('Camera capture error: $e');
      throw Exception('Failed to capture photo: $e');
    }
  }

  /// Toggles the flash between [FlashMode.off], [FlashMode.auto],
  /// and [FlashMode.always].
  Future<FlashMode> cycleFlash() async {
    if (_controller == null) return FlashMode.off;
    if (!_controller!.value.isInitialized) return FlashMode.off;
    final current = _controller!.value.flashMode;
    final next = switch (current) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.always,
      FlashMode.always => FlashMode.off,
      _ => FlashMode.off,
    };
    try {
      await _controller!.setFlashMode(next);
    } on CameraException catch (e) {
      debugPrint('Flash mode error: $e');
      throw Exception('Failed to change flash mode: ${e.description ?? e.code}');
    }
    return next;
  }

  /// Opens the native document scanner UI (edge detection + crop).
  /// Returns a [CameraResult] with the cropped images, or `null` if cancelled.
  /// Throws an [Exception] with a user-friendly message if scanning fails.
  Future<CameraResult?> scanDocument() async {
    if (kIsWeb) {
      throw UnsupportedError('Document scanner is not supported on web. Use the web camera capture instead.');
    }
    try {
      final paths = await CunningDocumentScanner.getPictures(
        noOfPages: 10,
        isGalleryImportAllowed: true,
      );
      if (paths == null || paths.isEmpty) return null;
      final files = paths.map((p) => XFile(p)).toList();
      return CameraResult(files: files, wasScanned: true);
    } on PlatformException catch (e) {
      debugPrint('Document scanner platform error: $e');
      throw Exception('Document scanner failed: ${e.message ?? 'Unknown platform error'}');
    } catch (e) {
      debugPrint('Document scanner error: $e');
      throw Exception('Document scanner failed: ${e.toString()}');
    }
  }

  // ---------------------------------------------------------------------------
  // File utilities
  // ---------------------------------------------------------------------------

  /// Saves [bytes] to the system temp directory with [filename], returns [XFile].
  Future<XFile> saveToTemp(Uint8List bytes, String filename) async {
    if (kIsWeb) {
      // On web we just return an XFile with the bytes directly.
      return XFile.fromData(bytes, name: filename);
    }
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safe = filename.replaceAll(RegExp(r'[^\w.]'), '_');
    final file = File('${dir.path}/${timestamp}_$safe');
    await file.writeAsBytes(bytes, flush: true);
    return XFile(file.path);
  }
}
