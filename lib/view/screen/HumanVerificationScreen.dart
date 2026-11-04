import 'dart:ui';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/class/status_request.dart';
import '../../../core/services/auth_service.dart';
import 'package:delivery/controller/FaceVerificationResult.dart';

class _VerifyColors {
  static const bg = Color(0xFF080D18);
  static const primary = Color(0xFF78A7FF);
  static const primaryDark = Color(0xFF386FE0);
  static const warning = Color(0xFFFFBF69);
  static const card = Color(0xFF111827);
}

class HumanVerificationScreen extends StatefulWidget {
  const HumanVerificationScreen({super.key});

  @override
  State<HumanVerificationScreen> createState() =>
      _HumanVerificationScreenState();
}

class _HumanVerificationScreenState extends State<HumanVerificationScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    Get.put(FaceVerificationController());

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  Color _statusColor(StatusRequest status) {
    switch (status) {
      case StatusRequest.loading:
        return _VerifyColors.warning;
      default:
        return _VerifyColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          AuthService.logout();
        }
      },
      child: Scaffold(
        backgroundColor: _VerifyColors.bg,
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(),
        body: GetBuilder<FaceVerificationController>(
          builder: (controller) {
            if (!controller.isCameraInitialized) {
              return _buildBootLoader();
            }

            final bool isLoading =
                controller.statusRequest == StatusRequest.loading;
            final Color accent = _statusColor(controller.statusRequest);

            return LayoutBuilder(
              builder: (context, constraints) {
                final frameWidth = math.min(constraints.maxWidth - 48, 300.0);
                final frameHeight = math.min(
                  frameWidth * 1.25,
                  constraints.maxHeight * 0.48,
                );

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.scale(
                      scale: 1.2,
                      child: Center(
                        child: CameraPreview(controller.cameraController!),
                      ),
                    ),
                    const _CameraGradient(),
                    _FaceScannerOverlay(
                      frameWidth: frameWidth,
                      frameHeight: frameHeight,
                    ),
                    Center(
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final glow = 0.2 + (_pulseController.value * 0.16);
                          return Container(
                            width: frameWidth,
                            height: frameHeight,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(36),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.88),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: glow),
                                  blurRadius: 28,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: child,
                          );
                        },
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            if (isLoading)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(36),
                                child: AnimatedBuilder(
                                  animation: _scanController,
                                  builder: (context, _) {
                                    return Align(
                                      alignment: Alignment(
                                        0,
                                        -1 + (_scanController.value * 2),
                                      ),
                                      child: Container(
                                        height: 3,
                                        width: frameWidth - 24,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              accent.withValues(alpha: 0),
                                              accent,
                                              accent.withValues(alpha: 0),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ..._buildCorners(accent),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 72,
                      left: 24,
                      right: 24,
                      child: Column(
                        children: [
                          _StatusPill(isLoading: isLoading, accent: accent),
                          const SizedBox(height: 12),
                          Text(
                            'face_verification_hint'.tr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.76),
                              fontSize: 13,
                              height: 1.45,
                              shadows: const [
                                Shadow(color: Colors.black54, blurRadius: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 20,
                      right: 20,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _InstructionsCard(isLoading: isLoading),
                            const SizedBox(height: 14),
                            _CaptureButton(
                              isLoading: isLoading,
                              onTap: controller.processVerification,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildCorners(Color accent) {
    const double offset = -2;
    const double length = 40;
    const double thickness = 5;

    Widget bracket({required Alignment alignment, required bool horizontal}) {
      return Positioned(
        top: alignment.y < 0 ? offset : null,
        bottom: alignment.y > 0 ? offset : null,
        left: alignment.x < 0 ? offset : null,
        right: alignment.x > 0 ? offset : null,
        child: Container(
          width: horizontal ? length : thickness,
          height: horizontal ? thickness : length,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
            boxShadow: [BoxShadow(color: accent, blurRadius: 8)],
          ),
        ),
      );
    }

    return [
      bracket(alignment: const Alignment(-1, -1), horizontal: true),
      bracket(alignment: const Alignment(-1, -1), horizontal: false),
      bracket(alignment: const Alignment(1, -1), horizontal: true),
      bracket(alignment: const Alignment(1, -1), horizontal: false),
      bracket(alignment: const Alignment(-1, 1), horizontal: true),
      bracket(alignment: const Alignment(-1, 1), horizontal: false),
      bracket(alignment: const Alignment(1, 1), horizontal: true),
      bracket(alignment: const Alignment(1, 1), horizontal: false),
    ];
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        'smart_verification_title'.tr,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 17,
          letterSpacing: 0.2,
        ),
      ),
      centerTitle: true,
      backgroundColor: _VerifyColors.bg.withValues(alpha: 0.35),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new,
          color: Colors.white,
          size: 20,
        ),
        onPressed: () => AuthService.logout(),
      ),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(color: _VerifyColors.bg.withValues(alpha: 0.26)),
        ),
      ),
    );
  }

  Widget _buildBootLoader() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: _VerifyColors.primary),
          const SizedBox(height: 16),
          Text(
            'camera_starting'.tr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool isLoading;
  final Color accent;

  const _StatusPill({required this.isLoading, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _VerifyColors.bg.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLoading ? Icons.autorenew_rounded : Icons.face_retouching_natural,
            color: accent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            isLoading ? 'verification_scanning'.tr : 'center_face_in_frame'.tr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InstructionsCard extends StatelessWidget {
  final bool isLoading;

  const _InstructionsCard({required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: isLoading
          ? const SizedBox.shrink()
          : Container(
              key: const ValueKey('instructions'),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
              decoration: BoxDecoration(
                color: _VerifyColors.card.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _VerifyColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.tips_and_updates_outlined,
                          color: _VerifyColors.primary,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'verification_guidance_title'.tr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _VerificationTip(
                    icon: Icons.wb_sunny_outlined,
                    text: 'verification_tip_lighting'.tr,
                  ),
                  const SizedBox(height: 9),
                  _VerificationTip(
                    icon: Icons.visibility_outlined,
                    text: 'verification_tip_face_visible'.tr,
                  ),
                  const SizedBox(height: 9),
                  _VerificationTip(
                    icon: Icons.phone_android_rounded,
                    text: 'verification_tip_hold_steady'.tr,
                  ),
                ],
              ),
            ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _CaptureButton({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        height: 62,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _VerifyColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: _VerifyColors.warning,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'verifying_identity'.tr,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [_VerifyColors.primary, _VerifyColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _VerifyColors.primaryDark.withValues(alpha: 0.3),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.camera_alt_rounded,
                color: Colors.white,
                size: 21,
              ),
              const SizedBox(width: 10),
              Text(
                'capture_verify'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HolePainter extends CustomPainter {
  final double frameWidth;
  final double frameHeight;

  const HolePainter({required this.frameWidth, required this.frameHeight});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _VerifyColors.bg.withValues(alpha: 0.7);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(size.width / 2, size.height / 2),
                width: frameWidth,
                height: frameHeight,
              ),
              const Radius.circular(40),
            ),
          )
          ..close(),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FaceScannerOverlay extends StatelessWidget {
  final double frameWidth;
  final double frameHeight;

  const _FaceScannerOverlay({
    required this.frameWidth,
    required this.frameHeight,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: HolePainter(frameWidth: frameWidth, frameHeight: frameHeight),
      child: const SizedBox.expand(),
    );
  }
}

class _CameraGradient extends StatelessWidget {
  const _CameraGradient();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x99080D18),
            Color(0x00080D18),
            Color(0x33080D18),
            Color(0xCC080D18),
          ],
          stops: [0, 0.28, 0.58, 1],
        ),
      ),
      child: SizedBox.expand(),
    );
  }
}

class _VerificationTip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _VerificationTip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: _VerifyColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
