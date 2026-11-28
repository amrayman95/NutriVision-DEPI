import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/scanner_mode.dart';

/// Emerald-accented viewfinder overlay with animated scan beam during active
/// barcode scanning or AI meal analysis.
class ScanningFrameOverlay extends StatefulWidget {
  const ScanningFrameOverlay({
    super.key,
    required this.mode,
    required this.isAnimating,
  });

  final ScannerMode mode;
  final bool isAnimating;

  @override
  State<ScanningFrameOverlay> createState() => _ScanningFrameOverlayState();
}

class _ScanningFrameOverlayState extends State<ScanningFrameOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ScanningFrameOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnimating && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isAnimating && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isBarcode = widget.mode == ScannerMode.barcodeScanner;
        final frameWidth = constraints.maxWidth * 0.78;
        final frameHeight = isBarcode
            ? (frameWidth * 0.56).clamp(140.0, 220.0)
            : (frameWidth * 0.92).clamp(220.0, 320.0);

        final frameRect = Rect.fromCenter(
          center: Offset(constraints.maxWidth / 2, constraints.maxHeight / 2),
          width: frameWidth,
          height: frameHeight,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _ScannerScrimAndCornersPainter(
                frameRect: frameRect,
                borderRadius: AppDimensions.cardBorderRadius,
                cornerColor: AppColors.primary,
              ),
            ),
            if (widget.isAnimating)
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final topY = frameRect.top +
                      12 +
                      (_controller.value * (frameRect.height - 24));
                  return Positioned(
                    left: frameRect.left + 12,
                    top: topY - 12,
                    width: frameRect.width - 24,
                    height: 24,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.primary.withValues(alpha: 0.0),
                              AppColors.primary.withValues(alpha: 0.55),
                              AppColors.primary,
                              AppColors.primary.withValues(alpha: 0.55),
                              AppColors.primary.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _ScannerScrimAndCornersPainter extends CustomPainter {
  const _ScannerScrimAndCornersPainter({
    required this.frameRect,
    required this.borderRadius,
    required this.cornerColor,
  });

  final Rect frameRect;
  final double borderRadius;
  final Color cornerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect =
        RRect.fromRectAndRadius(frameRect, Radius.circular(borderRadius));

    // Dim outside area while keeping viewfinder clear.
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = AppColors.scannerScrim,
    );

    // Subtle inner border.
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = cornerColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Bold Emerald corner brackets.
    final cornerPaint = Paint()
      ..color = cornerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;
    final r = borderRadius;
    final left = frameRect.left;
    final right = frameRect.right;
    final top = frameRect.top;
    final bottom = frameRect.bottom;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cornerLen)
        ..lineTo(left, top + r)
        ..quadraticBezierTo(left, top, left + r, top)
        ..lineTo(left + cornerLen, top),
      cornerPaint,
    );

    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(right - cornerLen, top)
        ..lineTo(right - r, top)
        ..quadraticBezierTo(right, top, right, top + r)
        ..lineTo(right, top + cornerLen),
      cornerPaint,
    );

    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - cornerLen)
        ..lineTo(left, bottom - r)
        ..quadraticBezierTo(left, bottom, left + r, bottom)
        ..lineTo(left + cornerLen, bottom),
      cornerPaint,
    );

    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(right - cornerLen, bottom)
        ..lineTo(right - r, bottom)
        ..quadraticBezierTo(right, bottom, right, bottom - r)
        ..lineTo(right, bottom - cornerLen),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerScrimAndCornersPainter oldDelegate) {
    return oldDelegate.frameRect != frameRect ||
        oldDelegate.cornerColor != cornerColor;
  }
}
