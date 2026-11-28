import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/models/receipt.dart';
import 'confirmation_screen.dart';
import 'manual_entry_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraReady   = false;
  bool _isProcessing    = false;
  bool _isTakingPhoto   = false;
  String _processingText = 'Compression de l\'image...';
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;

      _cameraController = CameraController(
        _cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _cameraController!.initialize();

      if (mounted) setState(() => _isCameraReady = true);
    } catch (e) {
      // Camera not available — will fall back to image_picker
      if (mounted) setState(() => _isCameraReady = false);
    }
  }

  // ── Take photo from live preview ──────────────────────────────
  Future<void> _takePicture() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isTakingPhoto) return;

    setState(() => _isTakingPhoto = true);

    try {
      final XFile photo = await _cameraController!.takePicture();
      await _processImage(File(photo.path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTakingPhoto = false);
    }
  }

  // ── Pick from gallery ──────────────────────────────────────────
  Future<void> _pickFromGallery() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (picked == null) return;
      await _processImage(File(picked.path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  // ── Compress + send to backend ─────────────────────────────────
  Future<void> _processImage(File imageFile) async {
    setState(() {
      _isProcessing  = true;
      _processingText = 'Compression de l\'image...';
    });

    try {
      final dir = await getTemporaryDirectory();
      final targetPath =
          '${dir.path}/receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final XFile? compressed = await FlutterImageCompress.compressAndGetFile(
        imageFile.absolute.path,
        targetPath,
        quality: 80,
        minWidth: 800,
        minHeight: 800,
      );

      final File fileToSend =
          compressed != null ? File(compressed.path) : imageFile;

      setState(() => _processingText = 'L\'IA analyse votre ticket...');

      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(
          fileToSend.path,
          filename: 'receipt.jpg',
        ),
      });

      final response = await ApiService.postFormData(
        ApiConstants.scan,
        formData: formData,
      );

      final extracted =
          ReceiptModel.fromExtracted(response.data['extracted']);

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ConfirmationScreen(
            extracted: extracted,
            imageFile: fileToSend,
          ),
        ),
      );
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.response?.data?['message'] ??
                'Erreur lors de l\'analyse.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Live camera preview (fills the whole screen)
          if (_isCameraReady && _cameraController != null)
            Positioned.fill(
              child: CameraPreview(_cameraController!),
            )
          else
            // Fallback if camera not available
            const Positioned.fill(
              child: ColoredBox(color: Colors.black),
            ),

          // ── Dark overlay — top and bottom, keep center clear
          Positioned.fill(
            child: Column(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(color: Colors.black.withOpacity(0.55)),
                ),
                // Clear window — same size as scan frame
                SizedBox(
                  height: MediaQuery.of(context).size.width * 0.75 * 1.3,
                  width: MediaQuery.of(context).size.width * 0.75,
                ),
                Expanded(
                  flex: 3,
                  child: Container(color: Colors.black.withOpacity(0.55)),
                ),
              ],
            ),
          ),

          // ── UI layer
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back,
                            color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'Scanner un ticket',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      // Flash toggle
                      if (_isCameraReady)
                        IconButton(
                          icon: const Icon(Icons.flash_auto,
                              color: Colors.white),
                          onPressed: () async {
                            final current = _cameraController!
                                .value.flashMode;
                            await _cameraController!.setFlashMode(
                              current == FlashMode.off
                                  ? FlashMode.torch
                                  : FlashMode.off,
                            );
                            setState(() {});
                          },
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                ),

                // Scan frame — centered
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ScanFrame(),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Centrez le ticket dans le cadre',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom actions
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Gallery
                          _ActionButton(
                            icon: Icons.photo_library_outlined,
                            label: 'Galerie',
                            onTap: _isProcessing ? null : _pickFromGallery,
                          ),

                          // Shutter button
                          GestureDetector(
                            onTap: _isProcessing || _isTakingPhoto
                                ? null
                                : _takePicture,
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white, width: 3),
                                color: _isProcessing || _isTakingPhoto
                                    ? Colors.grey
                                    : Colors.white.withOpacity(0.2),
                              ),
                              child: Center(
                                child: Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _isProcessing || _isTakingPhoto
                                        ? Colors.grey
                                        : AppColors.primary,
                                  ),
                                  child: _isTakingPhoto
                                      ? const CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2)
                                      : const Icon(
                                          Icons.camera_alt_rounded,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                ),
                              ),
                            ),
                          ),

                          // Manual entry
                          _ActionButton(
                            icon: Icons.edit_outlined,
                            label: 'Manuel',
                            onTap: _isProcessing
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ManualEntryScreen(),
                                      ),
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info_outline,
                              size: 13,
                              color: Colors.white.withOpacity(0.4)),
                          const SizedBox(width: 5),
                          Text(
                            'Fonctionne aussi avec les photos de galerie',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Processing overlay
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.88),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withOpacity(0.2),
                        border: Border.all(
                            color: AppColors.primary, width: 2),
                      ),
                      child: const Icon(Icons.receipt_long,
                          size: 44, color: AppColors.primary),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _processingText,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Veuillez patienter...',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 200,
                      child: LinearProgressIndicator(
                        backgroundColor: Colors.white.withOpacity(0.1),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accent),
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

// ── Scan Frame ─────────────────────────────────────────────────────────────
class _ScanFrame extends StatefulWidget {
  @override
  State<_ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<_ScanFrame>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.0, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size.width * 0.75;
    final height = size * 1.3;
    return SizedBox(
      width: size,
      height: height,
      child: Stack(
        children: [
          // Corners
          ..._buildCorners(size, height),
          // Scan line
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) => Positioned(
              top: _anim.value * (height - 2),
              left: 0,
              right: 0,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Colors.transparent,
                    AppColors.accent,
                    Colors.transparent,
                  ]),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCorners(double w, double h) {
    const s = 32.0;
    const t = 3.0;
    final c = AppColors.accent;
    return [
      Positioned(top: 0, left: 0,
          child: _Corner(size: s, thickness: t, color: c, top: true, left: true)),
      Positioned(top: 0, right: 0,
          child: _Corner(size: s, thickness: t, color: c, top: true, left: false)),
      Positioned(bottom: 0, left: 0,
          child: _Corner(size: s, thickness: t, color: c, top: false, left: true)),
      Positioned(bottom: 0, right: 0,
          child: _Corner(size: s, thickness: t, color: c, top: false, left: false)),
    ];
  }
}

class _Corner extends StatelessWidget {
  final double size;
  final double thickness;
  final Color color;
  final bool top;
  final bool left;
  const _Corner({
    required this.size, required this.thickness,
    required this.color, required this.top, required this.left,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size,
    child: CustomPaint(
      painter: _CornerPainter(
          color: color, thickness: thickness, top: top, left: left),
    ),
  );
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final bool top;
  final bool left;
  const _CornerPainter({
    required this.color, required this.thickness,
    required this.top, required this.left,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path();
    if (top && left) {
      path.moveTo(0, size.height); path.lineTo(0, 0); path.lineTo(size.width, 0);
    } else if (top && !left) {
      path.moveTo(0, 0); path.lineTo(size.width, 0); path.lineTo(size.width, size.height);
    } else if (!top && left) {
      path.moveTo(0, 0); path.lineTo(0, size.height); path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, size.height); path.lineTo(size.width, size.height); path.lineTo(size.width, 0);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _ActionButton({
    required this.icon, required this.label, this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Opacity(
      opacity: onTap == null ? 0.4 : 1.0,
      child: Column(
        children: [
          Container(
            width: 54, height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              border: Border.all(
                  color: Colors.white.withOpacity(0.3), width: 1),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.7), fontSize: 12)),
        ],
      ),
    ),
  );
}