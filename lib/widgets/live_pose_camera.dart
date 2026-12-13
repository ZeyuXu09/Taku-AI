import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:peakform_ai/coach/coach_joint_angle.dart';
import 'package:peakform_ai/theme/app_colors.dart';
import 'package:peakform_ai/widgets/live_pose_overlay_painter.dart';

/// Live camera preview with on-device pose detection and pinch-to-zoom.
///
/// Orientation strategy (avoids double-rotation):
/// - Capture is always **locked to the current UI orientation**, not free-floating
///   sensors — so the preview does not flip “early” before Flutter’s UI rotates.
/// - When the UI orientation changes, the controller is disposed and recreated
///   once in the new orientation — no second widget-level [RotatedBox].
class LivePoseCamera extends StatefulWidget {
  const LivePoseCamera({
    super.key,
    required this.onPose,
    this.formGood = true,
    this.angles = const [],
    this.highlightTypes = const {},
    this.showFlipButton = true,
  });

  final void Function(Pose? pose) onPose;
  final bool formGood;
  final List<CoachJointAngle> angles;
  final Set<PoseLandmarkType> highlightTypes;
  final bool showFlipButton;

  @override
  State<LivePoseCamera> createState() => LivePoseCameraState();
}

class LivePoseCameraState extends State<LivePoseCamera>
    with WidgetsBindingObserver {
  final _detector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );

  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _cameraIndex = -1;
  int _frontCameraIndex = -1;
  int _backCameraIndex = -1;
  bool _busy = false;
  bool _disposed = false;
  bool _cameraChangeInProgress = false;
  bool _rebuildingForOrientation = false;
  /// Hides the preview while the phone/UI orientation is changing so the user
  /// never sees the intermediate “sensor flip then UI flip” double rotation.
  bool _hidePreviewForOrientationChange = false;

  Pose? _pose;
  Size _imageSize = Size.zero;
  InputImageRotation _rotation = InputImageRotation.rotation0deg;

  /// Capture lock that matches the UI when this controller was created.
  DeviceOrientation _lockedOrientation = DeviceOrientation.portraitUp;

  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  double _zoomAtScaleStart = 1.0;
  bool _showZoomHint = false;

  /// Capture lock currently shown, including one that is still settling.
  DeviceOrientation? _appliedOrientation;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setup();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_disposed ||
          !mounted ||
          _rebuildingForOrientation ||
          _cameraChangeInProgress) {
        return;
      }
      final next = _captureOrientationForUi();
      if (next == _lockedOrientation || next == _appliedOrientation) return;

      // Hide immediately so a sensor-driven preview flip isn't visible before
      // the Flutter UI catches up.
      _appliedOrientation = next;
      setState(() => _hidePreviewForOrientationChange = true);

      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (_disposed || !mounted) return;
      final settled = _captureOrientationForUi();
      if (settled == _lockedOrientation) {
        _appliedOrientation = _lockedOrientation;
        if (mounted) {
          setState(() => _hidePreviewForOrientationChange = false);
        }
        return;
      }
      _appliedOrientation = settled;

      await _rebuildControllerForUiOrientation();
      if (mounted && !_disposed) {
        setState(() => _hidePreviewForOrientationChange = false);
      }
    });
  }

  /// Map Flutter UI orientation → capture lock. Sensors are ignored so the
  /// camera cannot flip ahead of the UI.
  ///
  /// Landscape left and right are swapped against the notch side. The camera
  /// plugin treats those two directions the other way, which turned the
  /// preview upside down.
  DeviceOrientation _captureOrientationForUi() {
    if (!mounted) return DeviceOrientation.portraitUp;
    if (MediaQuery.orientationOf(context) == Orientation.portrait) {
      return DeviceOrientation.portraitUp;
    }

    final padding = MediaQuery.viewPaddingOf(context);
    if (padding.left > padding.right + 8) {
      return DeviceOrientation.landscapeRight;
    }
    return DeviceOrientation.landscapeLeft;
  }

  Future<void> _setup() async {
    _cameras = await availableCameras();
    _frontCameraIndex = _preferredCameraIndex(CameraLensDirection.front);
    _backCameraIndex = _preferredCameraIndex(CameraLensDirection.back);
    _cameraIndex = _frontCameraIndex >= 0
        ? _frontCameraIndex
        : (_backCameraIndex >= 0 ? _backCameraIndex : 0);
    if (_cameras.isNotEmpty && _cameraIndex >= 0 && _cameraIndex < _cameras.length) {
      await _startController();
    }
  }

  /// The wide lens for this side. Telephoto and ultra-wide stay out of Flip,
  /// because those lenses open already zoomed in or out.
  int _preferredCameraIndex(CameraLensDirection direction) {
    final indexes = <int>[];
    for (var i = 0; i < _cameras.length; i++) {
      if (_cameras[i].lensDirection == direction) indexes.add(i);
    }
    if (indexes.isEmpty) return -1;

    int rank(CameraLensType type) {
      switch (type) {
        case CameraLensType.wide:
          return 0;
        case CameraLensType.unknown:
          return 1;
        case CameraLensType.ultraWide:
          return 2;
        case CameraLensType.telephoto:
          return 3;
      }
    }

    indexes.sort(
      (a, b) => rank(_cameras[a].lensType).compareTo(rank(_cameras[b].lensType)),
    );
    return indexes.first;
  }

  Future<void> _startController() async {
    if (_cameraIndex < 0 || _cameras.isEmpty) return;

    final camera = _cameras[_cameraIndex];
    final lockTo = mounted
        ? _captureOrientationForUi()
        : DeviceOrientation.portraitUp;

    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );
    _controller = controller;
    await controller.initialize();
    if (_disposed) {
      await controller.dispose();
      return;
    }

    try {
      await controller.lockCaptureOrientation(lockTo);
    } catch (_) {}
    _lockedOrientation = lockTo;

    if (!controller.value.isStreamingImages) {
      await controller.startImageStream(_processImage);
    }
    if (_disposed) return;
    // Set zoom after the stream starts. iOS can apply its own zoom when the
    // session starts, which is what makes a fresh back camera look cropped.
    await _initZoom(controller);
    if (mounted) {
      _appliedOrientation = _lockedOrientation;
      setState(() {});
    }
  }

  /// Tear down and recreate the camera once the UI orientation has changed.
  /// One rebuild → one correct orientation (no early sensor flip + late UI flip).
  Future<void> _rebuildControllerForUiOrientation() async {
    if (_rebuildingForOrientation || _cameraChangeInProgress || _disposed) {
      return;
    }
    final nextLock = _captureOrientationForUi();
    if (nextLock == _lockedOrientation && _controller != null) {
      if (mounted) setState(() {});
      return;
    }

    _rebuildingForOrientation = true;
    final previousZoom = _currentZoom;
    try {
      final old = _controller;
      _controller = null;
      if (mounted) setState(() {});

      if (old != null) {
        try {
          if (old.value.isStreamingImages) {
            await old.stopImageStream();
          }
        } catch (_) {}
        await old.dispose();
      }

      if (_disposed) return;
      await _startController();

      if (!_disposed && _controller != null && previousZoom > _minZoom) {
        try {
          final restored = previousZoom.clamp(_minZoom, _maxZoom).toDouble();
          await _controller!.setZoomLevel(restored);
          _currentZoom = restored;
        } catch (_) {}
      }
    } finally {
      _rebuildingForOrientation = false;
      if (mounted && !_disposed) setState(() {});
    }
  }

  Future<void> _initZoom(CameraController controller) async {
    try {
      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = await controller.getMaxZoomLevel();
      // 1x is the normal field of view. Min zoom on some lenses is wider
      // than that, and a leftover zoom from the other camera looks cropped.
      final normal = 1.0.clamp(_minZoom, _maxZoom).toDouble();
      _currentZoom = normal;
      _zoomAtScaleStart = normal;
      await controller.setZoomLevel(normal);
    } catch (_) {
      _minZoom = 1.0;
      _maxZoom = 1.0;
      _currentZoom = 1.0;
    }
  }

  Future<void> switchCamera() => _switchCamera();

  bool get canSwitchCamera =>
      _frontCameraIndex >= 0 &&
      _backCameraIndex >= 0 &&
      _frontCameraIndex != _backCameraIndex;

  bool get canZoom => _maxZoom > _minZoom + 0.01;

  Future<void> zoomIn() => _nudgeZoom(1.15);

  Future<void> zoomOut() => _nudgeZoom(1 / 1.15);

  Future<void> _nudgeZoom(double factor) async {
    if (!canZoom) return;
    await _setZoom((_currentZoom * factor).clamp(_minZoom, _maxZoom));
  }

  Future<void> _setZoom(double zoom) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final next = zoom.clamp(_minZoom, _maxZoom);
    if ((next - _currentZoom).abs() < 0.01) return;
    try {
      await controller.setZoomLevel(next);
      if (!_disposed && mounted) {
        setState(() {
          _currentZoom = next;
          _showZoomHint = true;
        });
      } else {
        _currentZoom = next;
      }
    } catch (_) {}
  }

  void _onScaleStart(ScaleStartDetails details) {
    _zoomAtScaleStart = _currentZoom;
  }

  Future<void> _onScaleUpdate(ScaleUpdateDetails details) async {
    if (!canZoom) return;
    if (details.pointerCount < 2 && (details.scale - 1).abs() < 0.02) {
      return;
    }
    await _setZoom(
      (_zoomAtScaleStart * details.scale).clamp(_minZoom, _maxZoom),
    );
  }

  void _onScaleEnd(ScaleEndDetails details) {
    Future<void>.delayed(const Duration(milliseconds: 800), () {
      if (!_disposed && mounted) {
        setState(() => _showZoomHint = false);
      }
    });
  }

  Future<void> _switchCamera() async {
    if (!canSwitchCamera ||
        _cameraChangeInProgress ||
        _rebuildingForOrientation ||
        _disposed) {
      return;
    }
    _cameraChangeInProgress = true;
    final next = _cameraIndex == _backCameraIndex
        ? _frontCameraIndex
        : _backCameraIndex;
    try {
      await _replaceController(next);
    } finally {
      _cameraChangeInProgress = false;
    }
  }

  Future<void> _replaceController(int index) async {
    final old = _controller;
    _controller = null;
    _pose = null;
    _cameraIndex = index;
    if (mounted) setState(() {});

    if (old != null) {
      try {
        if (old.value.isStreamingImages) {
          await old.stopImageStream();
        }
      } catch (_) {}
      await old.dispose();
    }
    if (_disposed) return;
    await _startController();
  }

  Future<void> _processImage(CameraImage image) async {
    if (_busy || _disposed) return;
    _busy = true;
    final input = _toInputImage(image);
    if (input == null) {
      _busy = false;
      return;
    }

    try {
      final poses = await _detector.processImage(input);
      final pose = poses.isEmpty ? null : poses.first;
      widget.onPose(pose);
      if (!_disposed && mounted) {
        setState(() => _pose = pose);
      }
    } finally {
      _busy = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final controller = _controller;
    if (controller == null || _cameraIndex < 0) return null;

    final camera = _cameras[_cameraIndex];
    final sensorOrientation = camera.sensorOrientation;

    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else {
      // Use the UI-locked orientation, not a stale sensor reading.
      var compensation = _orientations[_lockedOrientation];
      if (compensation == null) return null;
      if (camera.lensDirection == CameraLensDirection.front) {
        compensation = (sensorOrientation + compensation) % 360;
      } else {
        compensation = (sensorOrientation - compensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(compensation);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      return null;
    }
    if (image.planes.length != 1) return null;

    final plane = image.planes.first;
    _imageSize = Size(image.width.toDouble(), image.height.toDouble());
    _rotation = rotation;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: _imageSize,
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.stopImageStream();
    } else if (state == AppLifecycleState.resumed) {
      () async {
        try {
          await controller.lockCaptureOrientation(_lockedOrientation);
        } catch (_) {}
        if (!_disposed && !controller.value.isStreamingImages) {
          await controller.startImageStream(_processImage);
        }
        if (mounted) setState(() {});
      }();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _detector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_hidePreviewForOrientationChange ||
        controller == null ||
        !controller.value.isInitialized) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
      );
    }

    final previewSize = controller.value.previewSize!;
    // Use the long and short sides so a buffer reported in the other
    // orientation is not stretched into a tight crop that looks zoomed in.
    final isPortraitLock =
        _lockedOrientation == DeviceOrientation.portraitUp ||
            _lockedOrientation == DeviceOrientation.portraitDown;
    final longSide = previewSize.width > previewSize.height
        ? previewSize.width
        : previewSize.height;
    final shortSide = previewSize.width > previewSize.height
        ? previewSize.height
        : previewSize.width;
    final childWidth = isPortraitLock ? shortSide : longSide;
    final childHeight = isPortraitLock ? longSide : shortSide;
    // The front camera is mirrored. In landscape that mirror turns the
    // picture upside down, so rotate the preview and the pose dots together.
    final turnUpright = Platform.isIOS &&
        !isPortraitLock &&
        _cameraIndex >= 0 &&
        _cameras[_cameraIndex].lensDirection == CameraLensDirection.front;

    final preview = ColoredBox(
      color: Colors.black,
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: childWidth,
          height: childHeight,
          child: CameraPreview(
            controller,
            key: ValueKey(_lockedOrientation),
          ),
        ),
      ),
    );
    final overlay = IgnorePointer(
      child: CustomPaint(
        painter: LivePoseOverlayPainter(
          pose: _pose,
          imageSize: _imageSize,
          rotation: _rotation,
          cameraLensDirection: _cameras[_cameraIndex].lensDirection,
          formGood: widget.formGood,
          angles: widget.angles,
          highlightTypes: widget.highlightTypes,
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: _onScaleStart,
      onScaleUpdate: _onScaleUpdate,
      onScaleEnd: _onScaleEnd,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: turnUpright
                ? Transform.rotate(
                    angle: math.pi,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [preview, overlay],
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [preview, overlay],
                  ),
          ),
          if (_showZoomHint && canZoom)
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    '${_currentZoom.toStringAsFixed(1)}x',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          if (widget.showFlipButton && canSwitchCamera)
            Positioned(
              top: 48,
              right: 8,
              child: Material(
                color: AppColors.background.withValues(alpha: 0.75),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _switchCamera,
                  child: Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(
                      Icons.cameraswitch_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
