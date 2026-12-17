import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// Styled In-App Face Camera Screen (NO file/gallery upload allowed).
/// Opens front camera directly inside the app with a Sporty Editorial face guide.
/// If the testing device has no camera hardware (e.g. desktop PC without webcam) or
/// browser blocks camera on insecure HTTP, provides an in-app testing capture mode
/// without ever opening any file upload picker.
class SelfieCameraScreen extends StatefulWidget {
  const SelfieCameraScreen({
    super.key,
    required this.title,
    this.statusLabel,
    this.statusOk = true,
  });

  final String title;
  final String? statusLabel;
  final bool statusOk;

  @override
  State<SelfieCameraScreen> createState() => _SelfieCameraScreenState();
}

class _SelfieCameraScreenState extends State<SelfieCameraScreen> {
  final GlobalKey _fallbackBoundaryKey = GlobalKey();
  List<CameraDescription> _cameras = const [];
  int _cameraIdx = 0;
  CameraController? _controller;
  bool _initializing = true;
  bool _capturing = false;
  bool _cameraUnavailable = false;
  String? _unavailableReason;

  XFile? _capturedFile;
  Uint8List? _capturedBytes;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initCamera({int? preferredIndex}) async {
    if (mounted) {
      setState(() {
        _initializing = true;
        _cameraUnavailable = false;
        _unavailableReason = null;
      });
    }

    try {
      if (_cameras.isEmpty) {
        final list = await availableCameras().timeout(const Duration(seconds: 6));
        _cameras = list;
      }
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _initializing = false;
            _cameraUnavailable = true;
            _unavailableReason = 'Kamera tidak ditemukan di perangkat ini';
          });
        }
        return;
      }

      var targetIdx = preferredIndex ??
          _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
      if (targetIdx < 0 || targetIdx >= _cameras.length) targetIdx = 0;
      _cameraIdx = targetIdx;

      final prev = _controller;
      _controller = null;
      await prev?.dispose();

      final ctrl = CameraController(
        _cameras[_cameraIdx],
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await ctrl.initialize().timeout(const Duration(seconds: 8));
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _initializing = false;
      });
    } catch (_) {
      if (mounted) {
        final isInsecureHttpWeb = kIsWeb &&
            Uri.base.scheme == 'http' &&
            Uri.base.host != 'localhost' &&
            Uri.base.host != '127.0.0.1';
        setState(() {
          _initializing = false;
          _cameraUnavailable = true;
          _unavailableReason = isInsecureHttpWeb
              ? 'Browser HP memblokir kamera di alamat HTTP (${Uri.base.host}). Pakai HTTPS / tunnel agar kamera HP aktif'
              : 'Kamera diblokir atau tidak tersedia di perangkat ini';
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _initializing || _capturing) return;
    HapticFeedback.selectionClick();
    final next = (_cameraIdx + 1) % _cameras.length;
    await _initCamera(preferredIndex: next);
  }

  Future<void> _capture() async {
    if (_capturing || _initializing) return;
    HapticFeedback.mediumImpact();
    setState(() => _capturing = true);

    try {
      if (_controller != null && _controller!.value.isInitialized) {
        final file = await _controller!.takePicture();
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        setState(() {
          _capturedFile = file;
          _capturedBytes = bytes;
        });
      } else {
        // In-app styled testing capture when device has no webcam / HTTPS blocked
        final boundary = _fallbackBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final img = await boundary.toImage(pixelRatio: 2.0);
          final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          if (byteData != null && mounted) {
            final bytes = byteData.buffer.asUint8List();
            final file = XFile.fromData(
              bytes,
              name: 'selfie_inapp_${DateTime.now().millisecondsSinceEpoch}.png',
              mimeType: 'image/png',
            );
            setState(() {
              _capturedFile = file;
              _capturedBytes = bytes;
            });
          }
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengambil foto kamera. Coba ulangi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _retake() {
    HapticFeedback.selectionClick();
    setState(() {
      _capturedFile = null;
      _capturedBytes = null;
    });
  }

  void _confirm() {
    if (_capturedFile == null) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(_capturedFile);
  }

  @override
  Widget build(BuildContext context) {
    final hasPreview = _capturedBytes != null;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final isFront = _cameras.isNotEmpty &&
        _cameraIdx < _cameras.length &&
        _cameras[_cameraIdx].lensDirection == CameraLensDirection.front;

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: MobileMaxWidth(
        child: Column(
          children: [
            // Solid Electric Blue Header Bar
            Container(
              padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Row(
                children: [
                  BouncyTap(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryChip,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (widget.statusLabel != null)
                          Text(
                            widget.statusLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: widget.statusOk ? AppColors.lime : const Color(0xFFDCEBFF),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!hasPreview && _cameras.length > 1)
                    BouncyTap(
                      onTap: _switchCamera,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryChip,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.cameraswitch_rounded, color: AppColors.lime, size: 20),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.charcoal,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'KAMERA LANGSUNG',
                        style: TextStyle(
                          color: AppColors.lime,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Styled Face Viewfinder / Captured Photo Stage
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.charcoalSoft,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: hasPreview ? AppColors.lime : AppColors.primaryTile,
                            width: 2.5,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (hasPreview)
                              Image.memory(
                                _capturedBytes!,
                                fit: BoxFit.cover,
                              )
                            else if (_initializing)
                              const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppLoadingIndicator(color: AppColors.lime),
                                    SizedBox(height: 12),
                                    Text(
                                      'Menyiapkan kamera...',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (_controller != null && _controller!.value.isInitialized)
                              _buildLivePreview(isFront)
                            else
                              _buildTestingViewfinder(),

                            // Face Oval Frame Overlay (styled Acid-Lime guide)
                            if (!_initializing && !hasPreview && !_cameraUnavailable)
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _FaceFramePainter(),
                                ),
                              ),

                            // Bottom Guide Pill Inside Viewfinder
                            if (!_initializing)
                              Positioned(
                                left: 16,
                                right: 16,
                                bottom: 14,
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: AppColors.charcoal,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: hasPreview ? AppColors.lime : AppColors.primaryTrack,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          hasPreview
                                              ? Icons.check_circle_rounded
                                              : (_cameraUnavailable
                                                  ? Icons.science_rounded
                                                  : Icons.face_retouching_natural_rounded),
                                          size: 15,
                                          color: AppColors.lime,
                                        ),
                                        const SizedBox(width: 7),
                                        Flexible(
                                          child: Text(
                                            hasPreview
                                                ? 'Foto wajah siap digunakan'
                                                : (_cameraUnavailable
                                                    ? 'Mode Testing · Tanpa upload file'
                                                    : 'Posisikan wajah di dalam bingkai'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Control Dock
            Container(
              padding: EdgeInsets.fromLTRB(18, 8, 18, bottomPad > 0 ? bottomPad + 14 : 20),
              child: hasPreview
                  ? Row(
                      children: [
                        Expanded(
                          child: BouncyTap(
                            onTap: _retake,
                            child: Container(
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.charcoalSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: const Color(0xFF3A3F4B)),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.refresh_rounded, color: Colors.white, size: 19),
                                  SizedBox(width: 8),
                                  Text(
                                    'Foto Ulang',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: BouncyTap(
                            onTap: _confirm,
                            child: Container(
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_circle_rounded, color: AppColors.charcoal, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Gunakan Foto',
                                    style: TextStyle(
                                      color: AppColors.charcoal,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Foto langsung dari kamera aplikasi (tanpa upload galeri)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFB3C0D4),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        BouncyTap(
                          onTap: (_initializing || _capturing) ? null : _capture,
                          scaleDown: 0.92,
                          child: Container(
                            width: 74,
                            height: 74,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.lime, width: 3.2),
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.lime,
                                shape: BoxShape.circle,
                              ),
                              child: _capturing
                                  ? const Padding(
                                      padding: EdgeInsets.all(18),
                                      child: CircularProgressIndicator(
                                        color: AppColors.charcoal,
                                        strokeWidth: 2.8,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_rounded,
                                      color: AppColors.charcoal,
                                      size: 30,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLivePreview(bool isFront) {
    final ctrl = _controller!;
    final size = ctrl.value.previewSize;
    final aspect = (size != null && size.height > 0)
        ? (size.height / size.width)
        : (3 / 4);

    Widget preview = FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: 300,
        height: 300 / (aspect > 0 ? aspect : 0.75),
        child: CameraPreview(ctrl),
      ),
    );
    if (isFront) {
      preview = Transform.flip(flipX: true, child: preview);
    }
    return preview;
  }

  Widget _buildTestingViewfinder() {
    final now = DateTime.now();
    final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return RepaintBoundary(
      key: _fallbackBoundaryKey,
      child: Container(
        color: AppColors.primaryDeep,
        alignment: Alignment.center,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 56),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
                border: Border.all(color: AppColors.lime, width: 3.5),
              ),
              child: const UserAvatarView(
                size: 146,
                borderColor: AppColors.lime,
                borderWidth: 3,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.charcoal,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'SELFIE IN-APP · $hhmm WIB',
                style: const TextStyle(
                  color: AppColors.lime,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            if (_unavailableReason != null) ...[
              const SizedBox(height: 10),
              Text(
                '$_unavailableReason.\nTekan tombol kamera di bawah untuk tes foto langsung.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFDCEBFF),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FaceFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ovalWidth = size.width * 0.66;
    final ovalHeight = (ovalWidth * 1.24).clamp(180.0, size.height * 0.68);
    final ovalRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: ovalWidth,
      height: ovalHeight,
    );

    final bgPath = Path()..addRect(Offset.zero & size);
    final holePath = Path()..addOval(ovalRect);
    final scrimPath = Path.combine(PathOperation.difference, bgPath, holePath);

    canvas.drawPath(
      scrimPath,
      Paint()..color = const Color(0x66121316),
    );

    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = AppColors.lime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    final innerRect = ovalRect.deflate(8);
    canvas.drawOval(
      innerRect,
      Paint()
        ..color = AppColors.primaryTrack
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
