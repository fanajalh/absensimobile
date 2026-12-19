import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// Styled In-App Camera Screen (NO file/gallery upload and NO dummy photo fallback).
/// Supports front & rear camera switching, real rear LED flash (torch/auto/off),
/// front screen-flash, exact 1:1 preview-to-output No-Mirror/Mirror parity on
/// both Android and Web, and fullscreen preview zoom.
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
  List<CameraDescription> _cameras = const [];
  int _cameraIdx = 0;
  CameraController? _controller;
  bool _initializing = true;
  bool _capturing = false;
  bool _cameraUnavailable = false;
  String? _unavailableReason;
  bool _noMirror = true;
  FlashMode _flashMode = FlashMode.off;
  bool _screenFlashActive = false;

  XFile? _capturedFile;
  Uint8List? _capturedBytes;

  /// On Android: front camera. On Web: camera_web mirrors any non-back camera (front & external webcam).
  bool get _isSelfieCamera {
    if (_cameras.isEmpty || _cameraIdx >= _cameras.length) return false;
    final dir = _cameras[_cameraIdx].lensDirection;
    return kIsWeb ? dir != CameraLensDirection.back : dir == CameraLensDirection.front;
  }

  bool get _hasLiveCamera =>
      !_cameraUnavailable && _controller != null && _controller!.value.isInitialized;

  bool get _canCapture => !_initializing && !_capturing && _hasLiveCamera;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    final ctrl = _controller;
    _controller = null;
    if (ctrl != null) {
      try {
        ctrl.setFlashMode(FlashMode.off);
      } catch (_) {}
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _applyHardwareFlash(CameraController ctrl, {required bool isSelfie}) async {
    if (kIsWeb || !ctrl.value.isInitialized) return;
    try {
      if (isSelfie) {
        await ctrl.setFlashMode(FlashMode.off);
      } else {
        // Rear camera: FlashMode.torch guarantees reliable LED illumination on Android.
        final hwMode = switch (_flashMode) {
          FlashMode.always => FlashMode.torch,
          FlashMode.auto => FlashMode.auto,
          _ => FlashMode.off,
        };
        await ctrl.setFlashMode(hwMode);
      }
    } catch (_) {
      if (!isSelfie && _flashMode == FlashMode.always) {
        try {
          await ctrl.setFlashMode(FlashMode.always);
        } catch (_) {}
      }
    }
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
            _unavailableReason = 'Kamera tidak ditemukan di perangkat ini.';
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
      if (prev != null) {
        try {
          await prev.setFlashMode(FlashMode.off);
        } catch (_) {}
        await prev.dispose();
      }

      final ctrl = CameraController(
        _cameras[_cameraIdx],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await ctrl.initialize().timeout(const Duration(seconds: 8));
      await _applyHardwareFlash(ctrl, isSelfie: _isSelfieCamera);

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
              ? 'Kamera diblokir browser karena alamat bukan HTTPS (${Uri.base.host}). Buka lewat HTTPS atau aplikasi Android.'
              : 'Kamera tidak dapat diakses. Pastikan izin kamera sudah diaktifkan di pengaturan perangkat.';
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

  Future<void> _cycleFlash() async {
    if (!_hasLiveCamera || _initializing || _capturing) return;
    HapticFeedback.selectionClick();
    final next = switch (_flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.always,
      _ => FlashMode.off,
    };
    setState(() => _flashMode = next);
    final ctrl = _controller;
    if (ctrl != null) {
      await _applyHardwareFlash(ctrl, isSelfie: _isSelfieCamera);
    }
  }

  void _toggleNoMirror() {
    if (_initializing || _capturing) return;
    HapticFeedback.selectionClick();
    setState(() => _noMirror = !_noMirror);
  }

  Future<Uint8List> _flipBytesHorizontal(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(src.width.toDouble(), 0);
    canvas.scale(-1, 1);
    canvas.drawImage(src, Offset.zero, Paint());
    final picture = recorder.endRecording();
    final flipped = await picture.toImage(src.width, src.height);
    final data = await flipped.toByteData(format: ui.ImageByteFormat.png);
    src.dispose();
    flipped.dispose();
    return data?.buffer.asUint8List() ?? bytes;
  }

  Future<void> _capture() async {
    if (!_canCapture) return;
    HapticFeedback.mediumImpact();
    setState(() => _capturing = true);

    try {
      if (_hasLiveCamera) {
        final ctrl = _controller!;
        final isSelfie = _isSelfieCamera;

        if (isSelfie) {
          if (_flashMode == FlashMode.always) {
            if (mounted) setState(() => _screenFlashActive = true);
            await Future.delayed(const Duration(milliseconds: 180));
          }
        } else {
          await _applyHardwareFlash(ctrl, isSelfie: false);
          if (_flashMode == FlashMode.always) {
            await Future.delayed(const Duration(milliseconds: 140));
          }
        }

        final file = await ctrl.takePicture();

        if (!isSelfie && _flashMode == FlashMode.always) {
          try {
            await ctrl.setFlashMode(FlashMode.off);
          } catch (_) {}
        }
        if (_screenFlashActive && mounted) {
          setState(() => _screenFlashActive = false);
        }

        var bytes = await file.readAsBytes();
        var resultFile = file;

        // Guarantee 1:1 orientation parity with _buildLivePreview():
        // - camera_web outputs MIRRORED for !back -> flip when No Mirror (_noMirror == true).
        // - Android outputs UN-MIRRORED for front -> flip when Mirror (_noMirror == false).
        final shouldFlipOutput = isSelfie && (kIsWeb ? _noMirror : !_noMirror);
        if (shouldFlipOutput) {
          bytes = await _flipBytesHorizontal(bytes);
          resultFile = XFile.fromData(
            bytes,
            name: 'selfie_${DateTime.now().millisecondsSinceEpoch}.png',
            mimeType: 'image/png',
          );
        }

        if (!mounted) return;
        setState(() {
          _capturedFile = resultFile;
          _capturedBytes = bytes;
        });
      }
    } catch (_) {
      if (mounted) {
        AppTopToast.error(context, 'Gagal mengambil foto kamera. Coba ulangi.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _capturing = false;
          _screenFlashActive = false;
        });
      }
    }
  }

  void _retake() {
    HapticFeedback.selectionClick();
    setState(() {
      _capturedFile = null;
      _capturedBytes = null;
    });
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized) {
      _applyHardwareFlash(ctrl, isSelfie: _isSelfieCamera);
    }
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
    final isSelfie = _isSelfieCamera;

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
                    ),
                ],
              ),
            ),

            // Viewfinder / Captured Photo Stage
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          color: AppColors.charcoalSoft,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: hasPreview ? AppColors.lime : AppColors.primaryTile,
                            width: 2.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(29.5),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (hasPreview)
                                GestureDetector(
                                  onTap: () => showFullScreenImageViewer(
                                    context,
                                    imageBytes: _capturedBytes,
                                    title: widget.title,
                                    subtitle: 'Pratinjau foto presensi',
                                  ),
                                  child: Image.memory(
                                    _capturedBytes!,
                                    fit: BoxFit.cover,
                                  ),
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
                              else if (_hasLiveCamera)
                                _buildLivePreview(isSelfie)
                              else
                                _buildCameraErrorView(),

                              if (_screenFlashActive)
                                IgnorePointer(
                                  child: Container(color: Colors.white.withValues(alpha: 0.94)),
                                ),

                              if (!_initializing && hasPreview)
                                Positioned(
                                  left: 16,
                                  right: 16,
                                  bottom: 14,
                                  child: Center(
                                    child: GestureDetector(
                                      onTap: () => showFullScreenImageViewer(
                                        context,
                                        imageBytes: _capturedBytes,
                                        title: widget.title,
                                        subtitle: 'Pratinjau foto presensi',
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: AppColors.charcoal,
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: AppColors.lime, width: 1.2),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.fullscreen_rounded, size: 15, color: AppColors.lime),
                                            SizedBox(width: 6),
                                            Text(
                                              'Ketuk foto untuk layar penuh',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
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

            // Bottom Control Dock
            Container(
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad > 0 ? bottomPad + 14 : 20),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _CameraControlChip(
                              icon: switch (_flashMode) {
                                FlashMode.auto => Icons.flash_auto_rounded,
                                FlashMode.always => Icons.flash_on_rounded,
                                _ => Icons.flash_off_rounded,
                              },
                              label: switch (_flashMode) {
                                FlashMode.auto => 'Auto',
                                FlashMode.always => 'Flash On',
                                _ => 'Flash Off',
                              },
                              active: _flashMode != FlashMode.off,
                              onTap: _cycleFlash,
                            ),
                            Opacity(
                              opacity: _canCapture ? 1.0 : 0.45,
                              child: BouncyTap(
                                onTap: _canCapture ? _capture : null,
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
                            ),
                            _CameraControlChip(
                              icon: Icons.flip_rounded,
                              label: _noMirror ? 'No Mirror' : 'Mirror',
                              active: _noMirror,
                              onTap: _toggleNoMirror,
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLivePreview(bool isSelfie) {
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
    // Native front/webcam CameraPreview is mirrored by default; un-mirror when _noMirror is active
    // so live preview matches the captured output 1:1.
    if (isSelfie && _noMirror) {
      preview = Transform.flip(flipX: true, child: preview);
    }
    return preview;
  }

  Widget _buildCameraErrorView() {
    return Container(
      color: AppColors.charcoalSoft,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.primaryChip,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.no_photography_rounded, color: AppColors.lime, size: 32),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kamera Tidak Tersedia',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            _unavailableReason ?? 'Pastikan izin kamera sudah diaktifkan agar dapat melakukan absen foto.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFB3C0D4), fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 18),
          BouncyTap(
            onTap: () => _initCamera(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.lime,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, size: 17, color: AppColors.charcoal),
                  SizedBox(width: 6),
                  Text(
                    'Coba Aktifkan Kamera',
                    style: TextStyle(color: AppColors.charcoal, fontSize: 13, fontWeight: FontWeight.w900),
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

class _CameraControlChip extends StatelessWidget {
  const _CameraControlChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        width: 82,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.lime : AppColors.charcoalSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? AppColors.lime : const Color(0xFF3A3F4B),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: active ? AppColors.charcoal : Colors.white,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: active ? AppColors.charcoal : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
