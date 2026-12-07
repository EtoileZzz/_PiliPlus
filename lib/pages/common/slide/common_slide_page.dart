import 'dart:math' show max;

import 'package:PiliPlus/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/gestures.dart' show HorizontalDragGestureRecognizer;
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:flutter/physics.dart' show SpringSimulation;

abstract class CommonSlidePage extends StatefulWidget {
  const CommonSlidePage({super.key, this.enableSlide = true});

  final bool enableSlide;
}

mixin CommonSlideMixin<T extends CommonSlidePage> on State<T>, TickerProvider {
  static const double offset = 30.0;
  double? _downDx;
  late double _maxWidth;
  double get maxWidth => _maxWidth;
  late bool _isRTL = false;
  late final bool enableSlide;
  late final AnimationController _animController;
  SlideDragGestureRecognizer? _slideDragGestureRecognizer;
  static bool slideDismissReplyPage = Pref.slideDismissReplyPage;

  bool isDxAllowed(double dx) {
    return enableSlide
        ? dx > CommonSlideMixin.offset &&
              dx < maxWidth - CommonSlideMixin.offset
        : true;
  }

  TabBarDragGestureRecognizer horizontalDragGestureRecognizer() {
    return TabBarDragGestureRecognizer(isDxAllowed: isDxAllowed);
  }

  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  void initState() {
    super.initState();
    enableSlide = widget.enableSlide && slideDismissReplyPage;
    if (enableSlide) {
      _animController = AnimationController(
        vsync: this,
        reverseDuration: AppMotion.duration(AppMotion.standard),
      );
      _slideDragGestureRecognizer =
          SlideDragGestureRecognizer(
              isDxAllowed: (double dx) {
                final isLTR = dx <= offset;
                final isRTL = dx >= _maxWidth - offset;
                if (isLTR || isRTL) {
                  _isRTL = isRTL;
                  return true;
                }
                return false;
              },
            )
            ..onStart = _onDragStart
            ..onUpdate = _onDragUpdate
            ..onEnd = _onDragEnd
            ..onCancel = _onDragCancel;
    }
  }

  @override
  void dispose() {
    if (enableSlide) {
      _animController.dispose();
      _slideDragGestureRecognizer?.dispose();
      _slideDragGestureRecognizer = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (enableSlide) {
      return LayoutBuilder(
        builder: (context, constraints) {
          _maxWidth = constraints.maxWidth;
          return AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              final t = _animController.value.clamp(0.0, 1.0);
              if (t == 0.0) {
                return child!;
              }
              final dx = (_isRTL ? -1.0 : 1.0) * t * _maxWidth;
              return Transform.translate(
                offset: Offset(dx, 0),
                child: Opacity(
                  opacity: (1.0 - 0.35 * t).clamp(0.0, 1.0),
                  child: child,
                ),
              );
            },
            child: buildPage(),
          );
        },
      );
    }
    return buildPage();
  }

  Widget buildPage();

  Widget buildList() => throw UnimplementedError();

  void _rebound(double velocityPx) {
    if (AppMotion.isDisabled(context)) {
      _animController.value = 0.0;
      return;
    }
    final normalizedVelocity = _maxWidth > 0
        ? (velocityPx / _maxWidth).clamp(-8.0, 8.0)
        : 0.0;
    final sim = SpringSimulation(
      AppMotion.sheetSpring,
      _animController.value,
      0.0,
      normalizedVelocity,
    );
    _animController.animateWith(sim);
  }

  void _onDragEnd(DragEndDetails details) {
    if (_downDx == null) return;
    final dx = _downDx!;
    _downDx = null;
    final rawVel = details.velocity.pixelsPerSecond.dx;
    final directionalVel = _isRTL ? -rawVel : rawVel;
    final draggedDistance =
        _animController.value * _maxWidth + (_isRTL ? (_maxWidth - dx) : dx);

    if (directionalVel > 650.0 ||
        _animController.value > 0.32 ||
        draggedDistance >= 100) {
      Get.back();
    } else {
      _rebound(-directionalVel);
    }
  }

  void _onDragCancel() {
    if (_downDx == null) return;
    _downDx = null;
    _rebound(0.0);
  }

  void _onDragStart(DragStartDetails details) {
    _animController.stop();
    _downDx = details.localPosition.dx;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final from = _downDx!;
    final to = details.localPosition.dx;
    _animController.value = max(0, _isRTL ? from - to : to - from) / _maxWidth;
  }

  Widget slideList() => Listener(
    onPointerDown: (event) => _slideDragGestureRecognizer?.addPointer(event),
    child: buildList(),
  );
}

typedef IsDxAllowed = bool Function(double dx);

class SlideDragGestureRecognizer extends HorizontalDragGestureRecognizer {
  SlideDragGestureRecognizer({
    super.debugOwner,
    super.supportedDevices,
    super.allowedButtonsFilter,
    required this.isDxAllowed,
  });

  final IsDxAllowed isDxAllowed;

  @override
  bool isPointerAllowed(PointerEvent event) {
    return isDxAllowed(event.localPosition.dx) && super.isPointerAllowed(event);
  }
}

class TabBarDragGestureRecognizer
    extends CustomHorizontalDragGestureRecognizer {
  TabBarDragGestureRecognizer({
    super.debugOwner,
    super.supportedDevices,
    super.allowedButtonsFilter,
    required this.isDxAllowed,
  });

  final IsDxAllowed isDxAllowed;

  @override
  bool isPointerAllowed(PointerEvent event) {
    return isDxAllowed(event.localPosition.dx) && super.isPointerAllowed(event);
  }
}
