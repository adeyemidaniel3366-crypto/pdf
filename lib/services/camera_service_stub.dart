import 'dart:typed_data';
import 'package:camera/camera.dart';

/// Web stub – none of these methods are ever called on web.
class CameraResult {
  final List<XFile> files;
  final bool wasScanned;
  const CameraResult({required this.files, this.wasScanned = false});
}

class CameraService {
  CameraService._();
  static final CameraService instance = CameraService._();

  Future<bool> requestCameraPermission() async => false;
  Future<void> openPermissionSettings() async {}
  Future<List<CameraDescription>> getAvailableCameras() async => [];
  Future<CameraController> initController(CameraDescription camera) async =>
      throw UnsupportedError('Not available on this platform');
  Future<void> disposeController() async {}
  Future<XFile> capturePhoto() async =>
      throw UnsupportedError('Not available on this platform');
  Future<FlashMode> cycleFlash() async => FlashMode.off;
  Future<CameraResult?> scanDocument() async => null;
  Future<XFile> saveToTemp(Uint8List bytes, String filename) async =>
      throw UnsupportedError('Not available on this platform');
}

