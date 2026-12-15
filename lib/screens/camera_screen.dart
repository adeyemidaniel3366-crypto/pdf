import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/camera_service.dart';
import '../services/conversion_service.dart';
import '../widgets/success_view.dart';
import '../models/convert_tool.dart';

/// A full-screen camera experience.
///
/// Push this screen using [Navigator.push] and await the result:
/// ```dart
/// final result = await Navigator.push<List<PlatformFile>>(
///   context,
///   MaterialPageRoute(builder: (_) => const CameraScreen()),
/// );
/// if (result != null) { /* use files */ }
/// ```
class CameraScreen extends StatefulWidget {
  /// Whether to allow multiple document pages (only relevant for scan mode).
  final bool multiPage;

  const CameraScreen({super.key, this.multiPage = false});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

enum ConvertPhase { idle, converting, done }

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  final _service = CameraService.instance;

  // State
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  FlashMode _flashMode = FlashMode.off;

  bool _initialising = true;
  bool _capturing = false;
  String? _errorMessage;

  XFile? _capturedImage;
  String _selectedFormat = 'PDF';
  List<ConversionResult> _results = [];
  ConvertPhase _phase = ConvertPhase.idle;

  // ── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _service.disposeController();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(_cameraIndex);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.disposeController();
    super.dispose();
  }

  // ── Initialisation ───────────────────────────────────────────────────────

  Future<void> _boot() async {
    // 1. Request permission
    final granted = await _service.requestCameraPermission();
    if (!granted) {
      if (!mounted) return;
      setState(() {
        _initialising = false;
        _errorMessage = 'Camera permission was denied.';
      });
      return;
    }

    // 2. Get cameras
    try {
      _cameras = await _service.getAvailableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _initialising = false;
          _errorMessage = 'No cameras found on this device.';
        });
        return;
      }
      await _initCamera(0);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initialising = false;
        _errorMessage = 'Failed to initialise camera: $e';
      });
    }
  }

  Future<void> _initCamera(int index) async {
    if (index < 0 || index >= _cameras.length || !mounted) return;
    setState(() => _initialising = true);
    try {
      _controller = await _service.initController(_cameras[index]);
      _cameraIndex = index;
      _flashMode = FlashMode.off;
      if (!mounted) return;
      setState(() => _initialising = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initialising = false;
        _errorMessage = 'Camera init failed: $e';
      });
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _toggleFlash() async {
    final next = await _service.cycleFlash();
    setState(() => _flashMode = next);
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final next = (_cameraIndex + 1) % _cameras.length;
    await _initCamera(next);
  }

  Future<void> _capture() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final xFile = await _service.capturePhoto();
      setState(() {
        _capturedImage = xFile;
        _capturing = false;
        _phase = ConvertPhase.idle;
        _selectedFormat = 'PDF';
      });
    } catch (e) {
      if (mounted) {
        _showError('Capture failed: $e');
        setState(() => _capturing = false);
      }
    }
  }

  Future<void> _scanDocument() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final result = await _service.scanDocument();
      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _capturing = false);
        return;
      }
      final pFiles = await Future.wait(
        result.files.map((f) => _xFileToPlatformFile(f)),
      );
      if (mounted) Navigator.pop(context, pFiles);
    } catch (e) {
      if (mounted) {
        _showError('Scan failed: $e');
        setState(() => _capturing = false);
      }
    }
  }

  void _cancel() => Navigator.pop(context, null);

  Future<void> _convertCapturedImage() async {
    if (_capturedImage == null) return;
    setState(() => _phase = ConvertPhase.converting);
    try {
      final bytes = await _capturedImage!.readAsBytes();
      final pFile = PlatformFile(
        name: _capturedImage!.name,
        size: bytes.length,
        bytes: bytes,
      );
      _results = await ConversionService.convertImageToPdf([pFile]);
      if (mounted) setState(() => _phase = ConvertPhase.done);
    } catch (e) {
      if (mounted) {
        _showError('Conversion failed: $e');
        setState(() => _phase = ConvertPhase.idle);
      }
    }
  }

  void _resetCapture() {
    setState(() {
      _capturedImage = null;
      _phase = ConvertPhase.idle;
      _results = [];
    });
  }

  ConvertTool _createImageToPdfTool() {
    return const ConvertTool(
      id: 'image-to-pdf',
      title: 'Images → PDF',
      description: 'Convert your captured photo to PDF',
      formats: ['PDF'],
      accept: 'jpg,jpeg,png,webp',
      icon: Icons.photo_library_outlined,
      accentColor: Color(0xFFDB2777),
      multi: false,
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<PlatformFile> _xFileToPlatformFile(XFile f) async {
    final bytes = await f.readAsBytes();
    final name = f.name.isNotEmpty ? f.name : f.path.split('/').last;
    return PlatformFile(name: name, size: bytes.length, bytes: bytes);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter()),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Show conversion result
    if (_phase == ConvertPhase.done && _capturedImage != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  children: [
                    const SizedBox(height: 32),
                    SuccessView(
                      tool: _createImageToPdfTool(),
                      format: _selectedFormat,
                      files: [
                        PlatformFile(
                          name: _capturedImage!.name,
                          bytes: null,
                          size: 0,
                        )
                      ],
                      results: _results,
                      onReset: _resetCapture,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Show format selection after capture
    if (_capturedImage != null && _phase != ConvertPhase.converting) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _resetCapture,
          ),
          title: const Text('Select Format'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF7C3AED).withAlpha(38),
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF7C3AED),
                      size: 56,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Photo Captured! 📸',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Select a format to convert your document',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white60,
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _convertCapturedImage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Convert to PDF',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Show converting phase
    if (_phase == ConvertPhase.converting) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  color: Color(0xFF7C3AED),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Converting to PDF…',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show camera
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Camera preview / loading / error ──
          _buildBody(),

          // ── Top bar ──
          _TopBar(
            flashMode: _flashMode,
            hasMultipleCameras: _cameras.length > 1,
            onFlash: _controller != null ? _toggleFlash : null,
            onSwitch: _cameras.length > 1 ? _switchCamera : null,
            onCancel: _cancel,
          ),

          // ── Bottom controls ──
          if (!_initialising && _errorMessage == null)
            _BottomControls(
              capturing: _capturing,
              onCapture: _capture,
              onScan: kIsWeb ? null : () => _scanDocument(),
              onCancel: _cancel,
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_initialising) return const _LoadingView();
    if (_errorMessage != null) {
      return _PermissionErrorView(
        message: _errorMessage!,
        onOpenSettings: () async {
          await _service.openPermissionSettings();
        },
        onCancel: _cancel,
      );
    }
    if (_controller == null || !_controller!.value.isInitialized) {
      return const _LoadingView();
    }

    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _controller!.value.previewSize?.height ?? 1,
            height: _controller!.value.previewSize?.width ?? 1,
            child: CameraPreview(_controller!),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Top Bar
// ═══════════════════════════════════════════════════════════════════════════

class _TopBar extends StatelessWidget {
  final FlashMode flashMode;
  final bool hasMultipleCameras;
  final VoidCallback? onFlash;
  final VoidCallback? onSwitch;
  final VoidCallback onCancel;

  const _TopBar({
    required this.flashMode,
    required this.hasMultipleCameras,
    required this.onFlash,
    required this.onSwitch,
    required this.onCancel,
  });

  IconData get _flashIcon => switch (flashMode) {
        FlashMode.off => Icons.flash_off_rounded,
        FlashMode.auto => Icons.flash_auto_rounded,
        FlashMode.always => Icons.flash_on_rounded,
        _ => Icons.flash_off_rounded,
      };

  String get _flashLabel => switch (flashMode) {
        FlashMode.off => 'Off',
        FlashMode.auto => 'Auto',
        FlashMode.always => 'On',
        _ => 'Off',
      };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Cancel
            _GlassButton(
              icon: Icons.close_rounded,
              label: 'Cancel',
              onTap: onCancel,
            ),

            // Middle – flash
            if (onFlash != null)
              _GlassButton(
                icon: _flashIcon,
                label: _flashLabel,
                onTap: onFlash!,
              ),

            // Switch camera
            if (hasMultipleCameras && onSwitch != null)
              _GlassButton(
                icon: Icons.flip_camera_ios_rounded,
                label: 'Flip',
                onTap: onSwitch!,
              )
            else
              const SizedBox(width: 72),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Bottom Controls
// ═══════════════════════════════════════════════════════════════════════════

class _BottomControls extends StatelessWidget {
  final bool capturing;
  final VoidCallback onCapture;
  final VoidCallback? onScan;
  final VoidCallback onCancel;

  const _BottomControls({
    required this.capturing,
    required this.onCapture,
    this.onScan,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.black.withAlpha(220), Colors.transparent],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Scan Document button
            SizedBox(
              width: double.infinity,
              child: _ScanButton(
                capturing: capturing,
                onTap: onScan,
              ),
            ),
            const SizedBox(height: 24),

            // Shutter row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(width: 80), // balance
                _ShutterButton(
                  capturing: capturing,
                  onTap: onCapture,
                ),
                const SizedBox(width: 80),
              ],
            ),

            const SizedBox(height: 8),
            Text(
              'Tap to capture · or use Scan Document for edge detection',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shutter button ───────────────────────────────────────────────────────────

class _ShutterButton extends StatelessWidget {
  final bool capturing;
  final VoidCallback onTap;

  const _ShutterButton({required this.capturing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: capturing ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: capturing ? Colors.white38 : Colors.white,
          boxShadow: capturing
              ? []
              : [
                  const BoxShadow(
                    color: Color(0x997C3AED),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
        ),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black12, width: 2),
              gradient: LinearGradient(
                colors: capturing
                    ? [Colors.grey.shade400, Colors.grey.shade500]
                    : [const Color(0xFF7C3AED), const Color(0xFFDB2777)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: capturing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

// ── Scan Document button ──────────────────────────────────────────────────────

class _ScanButton extends StatelessWidget {
  final bool capturing;
  final VoidCallback? onTap;

  const _ScanButton({required this.capturing, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = !capturing && onTap != null;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: enabled
                ? [const Color(0xFF7C3AED), const Color(0xFF4F46E5)]
                : [Colors.grey.shade800, Colors.grey.shade900],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: enabled
              ? [
                  const BoxShadow(
                    color: Color(0x557C3AED),
                    blurRadius: 20,
                    spreadRadius: 2,
                  )
                ]
              : [],
          border: Border.all(
            color: Colors.white.withAlpha(38),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.document_scanner_outlined,
              color: Colors.white.withAlpha(enabled ? 255 : 128),
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              onTap == null ? 'Scan (Mobile Only)' : 'Scan Document',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white.withAlpha(enabled ? 255 : 128),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Glass icon button
// ═══════════════════════════════════════════════════════════════════════════

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(115),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white.withAlpha(38)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Loading view
// ═══════════════════════════════════════════════════════════════════════════

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: Color(0xFF7C3AED),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Starting camera…',
            style: GoogleFonts.inter(color: Colors.white60, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Permission error view
// ═══════════════════════════════════════════════════════════════════════════

class _PermissionErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onOpenSettings;
  final VoidCallback onCancel;

  const _PermissionErrorView({
    required this.message,
    required this.onOpenSettings,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.redAccent.withAlpha(38),
                border: Border.all(color: Colors.redAccent.withAlpha(89)),
              ),
              child: const Icon(
                Icons.no_photography_outlined,
                color: Colors.redAccent,
                size: 36,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Camera Access Required',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white54,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: onOpenSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(
                'Open Settings',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onCancel,
              child: Text(
                'Cancel',
                style: GoogleFonts.inter(color: Colors.white38),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
