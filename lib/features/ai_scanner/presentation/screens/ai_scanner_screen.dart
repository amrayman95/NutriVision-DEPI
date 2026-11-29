import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/services/gemini_api_key_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/analyzed_meal_entity.dart';
import '../../domain/entities/scanner_mode.dart';
import '../cubit/ai_scanner_cubit.dart';
import '../cubit/ai_scanner_state.dart';
import '../widgets/analyzing_loading_overlay.dart';
import '../widgets/scanner_mode_toggle.dart';
import '../widgets/scanning_frame_overlay.dart';
import 'ai_review_screen.dart';

/// Custom camera & barcode scanner screen for NutriVision Module 2.
class AiScannerScreen extends StatefulWidget {
  const AiScannerScreen({
    super.key,
    this.onMealConfirmed,
  });

  /// Hook for Module 1 / Daily Diary integration when user taps
  /// "إضافة إلى يومياتي".
  final ValueChanged<AnalyzedMealEntity>? onMealConfirmed;

  @override
  State<AiScannerScreen> createState() => _AiScannerScreenState();
}

class _AiScannerScreenState extends State<AiScannerScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  MobileScannerController? _barcodeController;
  final ImagePicker _imagePicker = ImagePicker();

  bool _isInitializingCamera = false;
  bool _cameraUnavailable = false;
  bool _torchOn = false;
  bool _isReviewSheetOpen = false;
  ScannerMode _activeHardwareMode = ScannerMode.aiMealVision;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initForMode(context.read<AiScannerCubit>().state.mode);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _disposeHardwareControllers();
    } else if (state == AppLifecycleState.resumed) {
      if (mounted) {
        _initForMode(context.read<AiScannerCubit>().state.mode);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeHardwareControllers();
    super.dispose();
  }

  Future<void> _disposeHardwareControllers() async {
    final cam = _cameraController;
    _cameraController = null;
    if (cam != null) {
      await cam.dispose();
    }

    final barcode = _barcodeController;
    _barcodeController = null;
    if (barcode != null) {
      await barcode.dispose();
    }
  }

  Future<void> _initForMode(ScannerMode mode) async {
    _activeHardwareMode = mode;
    _torchOn = false;

    await _disposeHardwareControllers();
    if (!mounted || _activeHardwareMode != mode) return;

    if (mode == ScannerMode.barcodeScanner) {
      try {
        final controller = MobileScannerController(
          detectionSpeed: DetectionSpeed.normal,
          facing: CameraFacing.back,
        );
        if (!mounted || _activeHardwareMode != mode) {
          await controller.dispose();
          return;
        }
        setState(() {
          _barcodeController = controller;
          _cameraUnavailable = false;
          _isInitializingCamera = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _cameraUnavailable = true;
          _isInitializingCamera = false;
        });
      }
      return;
    }

    // AI Meal Vision hardware camera
    setState(() {
      _isInitializingCamera = true;
      _cameraUnavailable = false;
    });

    try {
      final cameras = await availableCameras();
      if (!mounted || _activeHardwareMode != mode) return;
      if (cameras.isEmpty) {
        setState(() {
          _cameraUnavailable = true;
          _isInitializingCamera = false;
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted || _activeHardwareMode != mode) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isInitializingCamera = false;
        _cameraUnavailable = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cameraUnavailable = true;
        _isInitializingCamera = false;
      });
    }
  }

  Future<void> _toggleTorch() async {
    if (_activeHardwareMode == ScannerMode.barcodeScanner) {
      final ctrl = _barcodeController;
      if (ctrl == null) return;
      try {
        await ctrl.toggleTorch();
        if (mounted) setState(() => _torchOn = !_torchOn);
      } catch (_) {}
      return;
    }

    final cam = _cameraController;
    if (cam == null || !cam.value.isInitialized) return;
    try {
      final next = !_torchOn;
      await cam.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _torchOn = next);
    } catch (_) {}
  }

  Future<void> _captureMealPhoto() async {
    final cubit = context.read<AiScannerCubit>();
    final cam = _cameraController;
    if (cam == null || !cam.value.isInitialized || cam.value.isTakingPicture) {
      await _pickFromGallery();
      return;
    }

    cubit.startCapturing();
    try {
      final file = await cam.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await cubit.analyzeMealBytes(bytes);
    } catch (_) {
      if (!mounted) return;
      cubit.reportCameraError(
        'تعذر التقاط الصورة من الكاميرا. يمكنك اختيار صورة من المعرض.',
      );
    }
  }

  Future<void> _pickFromGallery() async {
    final cubit = context.read<AiScannerCubit>();
    try {
      final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      await cubit.analyzeMealBytes(bytes);
    } catch (_) {
      if (!mounted) return;
      cubit.reportCameraError('تعذر فتح معرض الصور.');
    }
  }

  Future<void> _runQuickSampleAnalysis() async {
    // Creates a compact valid JPEG buffer so compression + AI pipeline runs end-to-end.
    final sample = img.Image(width: 120, height: 120);
    img.fill(sample, color: img.ColorRgb8(16, 185, 129));
    final bytes = Uint8List.fromList(img.encodeJpg(sample, quality: 80));
    await context.read<AiScannerCubit>().analyzeMealBytes(bytes);
  }

  Future<void> _showManualBarcodeDialog() async {
    final controller = TextEditingController();
    final barcode = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('إدخال الباركود يدوياً'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'مثال: 3017620422003',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'إلغاء',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(110, 44),
                maximumSize: const Size(130, 44),
              ),
              child: const Text('بحث'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (barcode != null && barcode.isNotEmpty && mounted) {
      await context.read<AiScannerCubit>().scanBarcode(barcode);
    }
  }

  GeminiApiKeyService? _readKeyServiceOrNull() {
    try {
      return context.read<GeminiApiKeyService>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _showGeminiKeyDialog() async {
    final keyService = _readKeyServiceOrNull();
    if (keyService == null) return;

    final controller = TextEditingController(
      text: keyService.isStoredLocally ? keyService.apiKey : '',
    );
    final action = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('تفعيل الذكاء الاصطناعي الحقيقي'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'لتحليل صور الوجبات الحقيقية بدلاً من المعاينة التجريبية، الصق مفتاح Gemini API المجاني من:\nhttps://aistudio.google.com/apikey',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('gemini_api_key_input'),
                controller: controller,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Gemini API Key',
                  hintText: 'AIzaSy...',
                ),
              ),
            ],
          ),
          actions: [
            if (keyService.isStoredLocally)
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop('__CLEAR__'),
                child: const Text(
                  'مسح المفتاح',
                  style: TextStyle(color: AppColors.fats),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text(
                'إلغاء',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogCtx).pop(controller.text.trim()),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(96, 44),
              ),
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (!mounted || action == null) return;
    if (action == '__CLEAR__') {
      await keyService.clearApiKey();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم مسح المفتاح والعودة لوضع المعاينة')),
        );
      }
    } else if (action.isNotEmpty) {
      await keyService.saveApiKey(action);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تفعيل Gemini Vision AI الحقيقي بنجاح!'),
          ),
        );
      }
    }
  }

  void _handleConfirmedMeal(AnalyzedMealEntity meal) {
    if (widget.onMealConfirmed != null) {
      widget.onMealConfirmed!(meal);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت إضافة "${meal.mealNameAr}" (${meal.totalCalories.round()} سعرة) إلى يومياتك بنجاح',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocConsumer<AiScannerCubit, AiScannerState>(
        listener: (context, state) async {
          if (state is AiScannerSuccessWithIngredients && !_isReviewSheetOpen) {
            _isReviewSheetOpen = true;
            final cubit = context.read<AiScannerCubit>();
            await AiReviewScreen.showAsBottomSheet(
              context,
              cubit: cubit,
              onAddToDiary: _handleConfirmedMeal,
            );
            _isReviewSheetOpen = false;
            if (mounted) {
              cubit.resetToScanner();
            }
          }
        },
        builder: (context, state) {
          final isAnalyzing = state is AiScannerAnalyzingImage;
          final isCapturing = state is AiScannerCapturing;

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Live camera / barcode preview or fallback surface
              _buildCameraViewport(state.mode),

              // 2. Emerald scanning frame overlay
              if (!isAnalyzing)
                ScanningFrameOverlay(
                  mode: state.mode,
                  isAnimating: state.mode == ScannerMode.barcodeScanner &&
                      !_cameraUnavailable,
                ),

              // 3. Interactive loading overlay during image analysis / API lookup
              if (state is AiScannerAnalyzingImage)
                AnalyzingLoadingOverlay(
                  mode: state.mode,
                  statusMessage: state.statusMessage,
                  previewImageBytes: state.previewImageBytes,
                ),

              // 4. Top header: Mode toggle + Flash button
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ScannerModeToggle(
                              selectedMode: state.mode,
                              enabled: !isAnalyzing && !isCapturing,
                              onModeChanged: (nextMode) {
                                context
                                    .read<AiScannerCubit>()
                                    .switchMode(nextMode);
                                _initForMode(nextMode);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          _CircularIconAction(
                            key: const Key('gemini_key_settings_button'),
                            icon: Icons.vpn_key_rounded,
                            tooltip: (_readKeyServiceOrNull()?.hasApiKey ?? false)
                                ? 'AI الحقيقي مُفعّل'
                                : 'تفعيل مفتاح Gemini AI',
                            isActive:
                                _readKeyServiceOrNull()?.hasApiKey ?? false,
                            onTap: _showGeminiKeyDialog,
                          ),
                          const SizedBox(width: 8),
                          _CircularIconAction(
                            icon: _torchOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            tooltip: 'الفلاش',
                            isActive: _torchOn,
                            onTap: _cameraUnavailable ? null : _toggleTorch,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (!isAnalyzing)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.buttonBorderRadius,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            state.mode == ScannerMode.aiMealVision
                                ? 'وجّه الكاميرا نحو طبق الطعام ليتعرف الذكاء الاصطناعي على المكونات'
                                : 'وجّه الكاميرا نحو باركود المنتج لجلب قيمته الغذائية تلقائياً',
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                          ),
                        ),
                      const Spacer(),
                      if (state is AiScannerError) ...[
                        _ErrorBannerCard(
                          state: state,
                          onRetry: () =>
                              context.read<AiScannerCubit>().retryLastImage(),
                          onPickGallery: _pickFromGallery,
                          onManualBarcode: _showManualBarcodeDialog,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (!isAnalyzing) _buildBottomControls(state),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCameraViewport(ScannerMode mode) {
    if (_cameraUnavailable) {
      return _CameraUnavailableFallback(
        mode: mode,
        onPickGallery: _pickFromGallery,
        onManualBarcode: _showManualBarcodeDialog,
        onRunDemo: _runQuickSampleAnalysis,
      );
    }

    if (mode == ScannerMode.barcodeScanner) {
      final controller = _barcodeController;
      if (controller == null) {
        return const ColoredBox(color: AppColors.background);
      }
      return MobileScanner(
        controller: controller,
        onDetect: (capture) {
          for (final barcode in capture.barcodes) {
            final value = barcode.rawValue;
            if (value != null && value.trim().isNotEmpty) {
              context.read<AiScannerCubit>().scanBarcode(value);
              break;
            }
          }
        },
        errorBuilder: (_, _) {
          return _CameraUnavailableFallback(
            mode: mode,
            onPickGallery: _pickFromGallery,
            onManualBarcode: _showManualBarcodeDialog,
            onRunDemo: _runQuickSampleAnalysis,
          );
        },
      );
    }

    if (_isInitializingCamera ||
        _cameraController == null ||
        !_cameraController!.value.isInitialized) {
      return const ColoredBox(
        color: AppColors.background,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _cameraController!.value.previewSize?.height ?? 1080,
          height: _cameraController!.value.previewSize?.width ?? 1920,
          child: CameraPreview(_cameraController!),
        ),
      ),
    );
  }

  Widget _buildBottomControls(AiScannerState state) {
    final isBarcode = state.mode == ScannerMode.barcodeScanner;
    final isBusy = state is AiScannerCapturing;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircularIconAction(
            icon: Icons.photo_library_outlined,
            tooltip: 'من المعرض',
            onTap: isBusy ? null : _pickFromGallery,
          ),
          if (isBarcode)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  height: AppDimensions.buttonHeight,
                  child: ElevatedButton.icon(
                    key: const Key('manual_barcode_button'),
                    onPressed: _showManualBarcodeDialog,
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('إدخال الباركود يدوياً'),
                  ),
                ),
              ),
            )
          else
            GestureDetector(
              key: const Key('capture_meal_button'),
              onTap: isBusy ? null : _captureMealPhoto,
              child: Container(
                width: 70,
                height: 70,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary,
                    width: 3,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isBusy ? AppColors.textSecondary : AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.textPrimary,
                    size: 28,
                  ),
                ),
              ),
            ),
          _CircularIconAction(
            icon: Icons.auto_awesome_rounded,
            tooltip: 'معاينة سريعة',
            onTap: isBusy || isBarcode ? null : _runQuickSampleAnalysis,
          ),
        ],
      ),
    );
  }
}

class _CircularIconAction extends StatelessWidget {
  const _CircularIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
              width: AppDimensions.cardBorderWidth,
            ),
          ),
          child: Icon(
            icon,
            color: onTap == null
                ? AppColors.textSecondary.withValues(alpha: 0.45)
                : AppColors.textPrimary,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _CameraUnavailableFallback extends StatelessWidget {
  const _CameraUnavailableFallback({
    required this.mode,
    required this.onPickGallery,
    required this.onManualBarcode,
    required this.onRunDemo,
  });

  final ScannerMode mode;
  final VoidCallback onPickGallery;
  final VoidCallback onManualBarcode;
  final VoidCallback onRunDemo;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            mode == ScannerMode.barcodeScanner
                ? Icons.qr_code_scanner_rounded
                : Icons.no_photography_outlined,
            color: AppColors.primary,
            size: 52,
          ),
          const SizedBox(height: 12),
          Text(
            'الكاميرا غير متاحة على هذا الجهاز',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            mode == ScannerMode.barcodeScanner
                ? 'استخدم زر إدخال الباركود يدوياً بالأسفل للبحث في OpenFoodFacts'
                : 'اختر صورة من المعرض أو جرّب التحليل السريع بالأسفل',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed:
                mode == ScannerMode.barcodeScanner ? onManualBarcode : onPickGallery,
            icon: Icon(
              mode == ScannerMode.barcodeScanner
                  ? Icons.qr_code_2_rounded
                  : Icons.photo_library_outlined,
              color: AppColors.primary,
            ),
            label: Text(
              mode == ScannerMode.barcodeScanner
                  ? 'إدخال رقم الباركود'
                  : 'اختيار صورة من المعرض',
            ),
          ),
          if (mode == ScannerMode.aiMealVision) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRunDemo,
              icon: const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.primary),
              label: const Text(
                'تشغيل تحليل تجريبي',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorBannerCard extends StatelessWidget {
  const _ErrorBannerCard({
    required this.state,
    required this.onRetry,
    required this.onPickGallery,
    required this.onManualBarcode,
  });

  final AiScannerError state;
  final VoidCallback onRetry;
  final VoidCallback onPickGallery;
  final VoidCallback onManualBarcode;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(
          color: AppColors.fats.withValues(alpha: 0.7),
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.fats,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onRetry,
                  child: const Text('إعادة المحاولة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: state.mode == ScannerMode.barcodeScanner
                      ? onManualBarcode
                      : onPickGallery,
                  child: Text(
                    state.mode == ScannerMode.barcodeScanner
                        ? 'إدخال يدوي'
                        : 'من المعرض',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
