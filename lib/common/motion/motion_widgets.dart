import 'dart:collection';
import 'dart:math' as math;

import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:material_ui/material_ui.dart';

class FluidAnimatedSwitcher extends StatelessWidget {
  const FluidAnimatedSwitcher({
    super.key,
    required this.child,
    this.duration,
    this.reverseDuration,
    this.switchInCurve,
    this.switchOutCurve,
    this.layoutBuilder = AnimatedSwitcher.defaultLayoutBuilder,
    this.enableScale = false,
    this.beginScale = 0.94,
    this.slideOffset,
  });

  final Widget child;
  final Duration? duration;
  final Duration? reverseDuration;
  final Curve? switchInCurve;
  final Curve? switchOutCurve;
  final AnimatedSwitcherLayoutBuilder layoutBuilder;
  final bool enableScale;
  final double beginScale;
  final Offset? slideOffset;

  @override
  Widget build(BuildContext context) {
    final disabled = AppMotion.isDisabled(context);
    final reduced = AppMotion.isReduced(context);
    final effDuration = disabled
        ? Duration.zero
        : AppMotion.duration(duration ?? AppMotion.quick, context);
    final effReverseDuration = disabled
        ? Duration.zero
        : AppMotion.duration(
            reverseDuration ?? duration ?? AppMotion.instant,
            context,
          );

    return AnimatedSwitcher(
      duration: effDuration,
      reverseDuration: effReverseDuration,
      switchInCurve: AppMotion.curve(
        switchInCurve ?? AppMotion.enterCurve,
        context,
      ),
      switchOutCurve: AppMotion.curve(
        switchOutCurve ?? AppMotion.exitCurve,
        context,
      ),
      layoutBuilder: layoutBuilder,
      transitionBuilder: (child, animation) {
        if (disabled) {
          return child;
        }
        Widget result = FadeTransition(opacity: animation, child: child);
        if (!reduced) {
          if (enableScale) {
            result = ScaleTransition(
              scale: Tween<double>(begin: beginScale, end: 1.0).animate(
                animation,
              ),
              child: result,
            );
          }
          if (slideOffset != null) {
            result = SlideTransition(
              position: Tween<Offset>(
                begin: slideOffset!,
                end: Offset.zero,
              ).animate(animation),
              child: result,
            );
          }
        }
        return result;
      },
      child: child,
    );
  }
}

class FluidFadeIn extends StatefulWidget {
  const FluidFadeIn({
    super.key,
    required this.child,
    this.duration,
    this.curve,
    this.beginOffset = Offset.zero,
    this.enabled = true,
    this.triggerKey,
  });

  final Widget child;
  final Duration? duration;
  final Curve? curve;
  final Offset beginOffset;
  final bool enabled;
  final Object? triggerKey;

  @override
  State<FluidFadeIn> createState() => _FluidFadeInState();
}

class _FluidFadeInState extends State<FluidFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  CurvedAnimation? _curvedAnim;
  late Animation<double> _curved;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _curved = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncConfig();
    if (!_initialized) {
      _initialized = true;
      if (!widget.enabled || AppMotion.isDisabled(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void didUpdateWidget(covariant FluidFadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncConfig();
    if (widget.triggerKey != null &&
        widget.triggerKey != oldWidget.triggerKey) {
      if (!widget.enabled || AppMotion.isDisabled(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  void _syncConfig() {
    final duration = AppMotion.duration(
      widget.duration ?? AppMotion.standard,
      context,
    );
    _controller.duration = duration;
    _curvedAnim?.dispose();
    _curvedAnim = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.curve(widget.curve ?? AppMotion.enterCurve, context),
    );
    _curved = _curvedAnim!;
  }

  @override
  void dispose() {
    _curvedAnim?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.isDisabled(context)) {
      return widget.child;
    }
    final useSlide =
        widget.beginOffset != Offset.zero && !AppMotion.isReduced(context);
    Widget result = FadeTransition(opacity: _curved, child: widget.child);
    if (useSlide) {
      result = SlideTransition(
        position: Tween<Offset>(
          begin: widget.beginOffset,
          end: Offset.zero,
        ).animate(_curved),
        child: result,
      );
    }
    return result;
  }
}

class SliverFluidFadeIn extends StatefulWidget {
  const SliverFluidFadeIn({
    super.key,
    this.stateKey,
    this.animateOnInit = false,
    this.duration,
    this.curve,
    required this.sliver,
  });

  final Object? stateKey;
  final bool animateOnInit;
  final Duration? duration;
  final Curve? curve;
  final Widget sliver;

  @override
  State<SliverFluidFadeIn> createState() => _SliverFluidFadeInState();
}

class _SliverFluidFadeInState extends State<SliverFluidFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  CurvedAnimation? _opacityAnim;
  late Animation<double> _opacity;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _opacity = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncConfig();
    if (!_initialized) {
      _initialized = true;
      if (widget.animateOnInit && !AppMotion.isDisabled(context)) {
        _controller.forward(from: 0.0);
      } else {
        _controller.value = 1.0;
      }
    }
  }

  @override
  void didUpdateWidget(covariant SliverFluidFadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncConfig();
    if (widget.stateKey != null && widget.stateKey != oldWidget.stateKey) {
      if (AppMotion.isDisabled(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  void _syncConfig() {
    _controller.duration = AppMotion.duration(
      widget.duration ?? AppMotion.standard,
      context,
    );
    _opacityAnim?.dispose();
    _opacityAnim = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.curve(widget.curve ?? AppMotion.enterCurve, context),
    );
    _opacity = _opacityAnim!;
  }

  @override
  void dispose() {
    _opacityAnim?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isDisabled(context)) {
      return widget.sliver;
    }
    return SliverFadeTransition(
      opacity: _opacity,
      sliver: widget.sliver,
    );
  }
}

class FluidCardFeedback extends StatefulWidget {
  const FluidCardFeedback({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressScale = 0.975,
    this.hoverScale = 1.008,
  });

  final Widget child;
  final bool enabled;
  final double pressScale;
  final double hoverScale;

  @override
  State<FluidCardFeedback> createState() => _FluidCardFeedbackState();
}

class _FluidCardFeedbackState extends State<FluidCardFeedback>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _scale = ValueNotifier<double>(1.0);
  AnimationController? _controller;
  CurvedAnimation? _curvedAnim;
  Tween<double> _scaleTween = Tween<double>(begin: 1.0, end: 1.0);
  bool _pressed = false;
  bool _hovered = false;

  void _onAnimTick() {
    final anim = _curvedAnim;
    if (anim != null) {
      _scale.value = _scaleTween.evaluate(anim);
    }
  }

  void _animateToTarget() {
    final targetScale = _pressed
        ? widget.pressScale
        : (_hovered ? widget.hoverScale : 1.0);
    if (!mounted) return;
    final reduced = AppMotion.isReduced(context);
    final duration = AppMotion.duration(AppMotion.instant, context);
    if (reduced || duration <= Duration.zero) {
      _controller?.stop();
      _scale.value = 1.0;
      return;
    }

    if (_controller == null) {
      if ((targetScale - 1.0).abs() < 1e-4) {
        return;
      }
      _controller = AnimationController(vsync: this)..addListener(_onAnimTick);
    }

    final begin = _scale.value;
    if ((begin - targetScale).abs() < 1e-4) {
      return;
    }
    _scaleTween = Tween<double>(begin: begin, end: targetScale);
    _controller!.duration = duration;
    _curvedAnim?.dispose();
    _curvedAnim = CurvedAnimation(
      parent: _controller!,
      curve: _pressed ? AppMotion.exitCurve : AppMotion.fluidCurve,
    );
    _controller!.forward(from: 0.0);
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    _pressed = value;
    _animateToTarget();
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    _hovered = value;
    if (!_pressed) {
      _animateToTarget();
    }
  }

  @override
  void dispose() {
    _curvedAnim?.dispose();
    _controller?.dispose();
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.isReduced(context)) {
      return widget.child;
    }

    return MouseRegion(
      opaque: false,
      onEnter: (_) {
        if (Scrollable.recommendDeferredLoadingForContext(context)) {
          return;
        }
        _setHovered(true);
      },
      onExit: (_) => _setHovered(false),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: ValueListenableBuilder<double>(
          valueListenable: _scale,
          builder: (context, value, child) =>
              Transform.scale(scale: value, child: child),
          child: widget.child,
        ),
      ),
    );
  }
}

class FluidStaggerItem extends StatefulWidget {
  const FluidStaggerItem({
    super.key,
    required this.index,
    required this.generation,
    required this.child,
    this.maxAnimatedCount = 8,
    this.staggerStepMs = 28,
    this.duration,
    this.beginOffset = const Offset(0, 0.04),
  });

  final int index;
  final int generation;
  final Widget child;
  final int maxAnimatedCount;
  final int staggerStepMs;
  final Duration? duration;
  final Offset beginOffset;

  @override
  State<FluidStaggerItem> createState() => _FluidStaggerItemState();
}

class _FluidStaggerItemState extends State<FluidStaggerItem> {
  static const int _maxTrackedGenerations = 64;
  static final LinkedHashMap<int, int> _playedMasks =
      LinkedHashMap<int, int>();

  late bool _bypass;

  static bool _isEligible(int index, int generation, int maxAnimatedCount) =>
      generation != 0 &&
      index >= 0 &&
      index < maxAnimatedCount &&
      index < 30;

  static bool _hasPlayed(int generation, int index) {
    final mask = _playedMasks[generation];
    return mask != null && (mask & (1 << index)) != 0;
  }

  static bool _claimSlot(int generation, int index, int maxAnimatedCount) {
    if (!_isEligible(index, generation, maxAnimatedCount)) {
      return false;
    }
    final mask = _playedMasks.remove(generation) ?? 0;
    final bit = 1 << index;
    final alreadyPlayed = (mask & bit) != 0;
    _playedMasks[generation] = mask | bit;
    while (_playedMasks.length > _maxTrackedGenerations) {
      _playedMasks.remove(_playedMasks.keys.first);
    }
    return !alreadyPlayed;
  }

  bool _computeBypass() {
    if (!_isEligible(widget.index, widget.generation, widget.maxAnimatedCount) ||
        AppMotion.isDisabled()) {
      return true;
    }
    return _hasPlayed(widget.generation, widget.index);
  }

  @override
  void initState() {
    super.initState();
    _bypass = _computeBypass();
  }

  @override
  void didUpdateWidget(covariant FluidStaggerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.generation != oldWidget.generation ||
        widget.index != oldWidget.index) {
      _bypass = _computeBypass();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bypass || AppMotion.isDisabled(context)) {
      return widget.child;
    }
    return _FluidStaggerRunner(
      index: widget.index,
      generation: widget.generation,
      maxAnimatedCount: widget.maxAnimatedCount,
      staggerStepMs: widget.staggerStepMs,
      duration: widget.duration,
      beginOffset: widget.beginOffset,
      child: widget.child,
    );
  }
}

class _FluidStaggerRunner extends StatefulWidget {
  const _FluidStaggerRunner({
    required this.index,
    required this.generation,
    required this.maxAnimatedCount,
    required this.staggerStepMs,
    required this.duration,
    required this.beginOffset,
    required this.child,
  });

  final int index;
  final int generation;
  final int maxAnimatedCount;
  final int staggerStepMs;
  final Duration? duration;
  final Offset beginOffset;
  final Widget child;

  @override
  State<_FluidStaggerRunner> createState() => _FluidStaggerRunnerState();
}

class _FluidStaggerRunnerState extends State<_FluidStaggerRunner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  CurvedAnimation? _curvedAnim;
  late Animation<double> _itemAnimation;
  bool _shouldAnimate = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _itemAnimation = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final claimed = _FluidStaggerItemState._claimSlot(
        widget.generation,
        widget.index,
        widget.maxAnimatedCount,
      );
      if (AppMotion.isDisabled(context) || !claimed) {
        _shouldAnimate = false;
        _controller.value = 1.0;
        _curvedAnim?.dispose();
        _curvedAnim = null;
        _itemAnimation = const AlwaysStoppedAnimation<double>(1.0);
      } else {
        _shouldAnimate = true;
        _configureAndPlay();
      }
    }
  }

  @override
  void didUpdateWidget(covariant _FluidStaggerRunner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.generation != oldWidget.generation ||
        widget.index != oldWidget.index) {
      final claimed = _FluidStaggerItemState._claimSlot(
        widget.generation,
        widget.index,
        widget.maxAnimatedCount,
      );
      if (AppMotion.isDisabled(context) || !claimed) {
        _shouldAnimate = false;
        _controller.value = 1.0;
        _curvedAnim?.dispose();
        _curvedAnim = null;
        _itemAnimation = const AlwaysStoppedAnimation<double>(1.0);
      } else {
        _shouldAnimate = true;
        _configureAndPlay();
      }
    }
  }

  void _configureAndPlay() {
    final baseItemDuration = AppMotion.duration(
      widget.duration ?? AppMotion.standard,
      context,
    );
    if (baseItemDuration <= Duration.zero) {
      _shouldAnimate = false;
      _controller.value = 1.0;
      _curvedAnim?.dispose();
      _curvedAnim = null;
      _itemAnimation = const AlwaysStoppedAnimation<double>(1.0);
      return;
    }
    final delayDuration = AppMotion.duration(
      Duration(milliseconds: widget.index * widget.staggerStepMs),
      context,
    );
    final totalUs =
        delayDuration.inMicroseconds + baseItemDuration.inMicroseconds;
    final totalDuration = Duration(microseconds: math.max(1000, totalUs));
    final start = totalDuration.inMicroseconds == 0
        ? 0.0
        : (delayDuration.inMicroseconds / totalDuration.inMicroseconds).clamp(
            0.0,
            0.95,
          );

    _controller.duration = totalDuration;
    _curvedAnim?.dispose();
    _curvedAnim = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        start,
        1.0,
        curve: AppMotion.curve(AppMotion.enterCurve, context),
      ),
    );
    _itemAnimation = _curvedAnim!;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _curvedAnim?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldAnimate || AppMotion.isDisabled(context)) {
      return widget.child;
    }
    final useSlide =
        widget.beginOffset != Offset.zero && !AppMotion.isReduced(context);
    Widget result = FadeTransition(
      opacity: _itemAnimation,
      child: widget.child,
    );
    if (useSlide) {
      result = SlideTransition(
        position: Tween<Offset>(
          begin: widget.beginOffset,
          end: Offset.zero,
        ).animate(_itemAnimation),
        child: result,
      );
    }
    return result;
  }
}

class FluidDismissibleWrap extends StatelessWidget {
  const FluidDismissibleWrap({
    super.key,
    required this.isDismissed,
    required this.child,
    this.onDismissed,
    this.axis = Axis.vertical,
    this.duration,
  });

  final bool isDismissed;
  final Widget child;
  final VoidCallback? onDismissed;
  final Axis axis;
  final Duration? duration;

  @override
  Widget build(BuildContext context) {
    if (!isDismissed) {
      return child;
    }
    return _FluidDismissAnimator(
      axis: axis,
      duration: duration,
      onDismissed: onDismissed,
      child: child,
    );
  }
}

class _FluidDismissAnimator extends StatefulWidget {
  const _FluidDismissAnimator({
    required this.child,
    required this.onDismissed,
    required this.axis,
    required this.duration,
  });

  final Widget child;
  final VoidCallback? onDismissed;
  final Axis axis;
  final Duration? duration;

  @override
  State<_FluidDismissAnimator> createState() => _FluidDismissAnimatorState();
}

class _FluidDismissAnimatorState extends State<_FluidDismissAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  CurvedAnimation? _sizeCurveAnim;
  CurvedAnimation? _opacityCurveAnim;
  late Animation<double> _sizeCurve;
  late Animation<double> _opacityCurve;
  bool _reported = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: 1.0,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && !_reported) {
        _reported = true;
        widget.onDismissed?.call();
      }
    });
    _sizeCurve = const AlwaysStoppedAnimation<double>(1.0);
    _opacityCurve = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCurves();
    if (!_started) {
      _started = true;
      _triggerDismiss();
    }
  }

  void _syncCurves() {
    final dur = AppMotion.duration(
      widget.duration ?? AppMotion.quick,
      context,
    );
    _controller.duration = dur;
    _sizeCurveAnim?.dispose();
    _sizeCurveAnim = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.curve(AppMotion.collapseCurve, context),
    );
    _sizeCurve = _sizeCurveAnim!;

    _opacityCurveAnim?.dispose();
    _opacityCurveAnim = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        0.35,
        1.0,
        curve: AppMotion.curve(AppMotion.collapseCurve, context),
      ),
    );
    _opacityCurve = _opacityCurveAnim!;
  }

  void _triggerDismiss() {
    if (AppMotion.isDisabled(context)) {
      _controller.value = 0.0;
      if (!_reported) {
        _reported = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onDismissed?.call();
          }
        });
      }
      return;
    }
    _controller.reverse(from: 1.0);
  }

  @override
  void dispose() {
    _sizeCurveAnim?.dispose();
    _opacityCurveAnim?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isDisabled(context)) {
      return const SizedBox.shrink();
    }
    return SizeTransition(
      axis: widget.axis,
      sizeFactor: _sizeCurve,
      alignment: widget.axis == Axis.vertical
          ? Alignment.topCenter
          : Alignment.centerLeft,
      child: FadeTransition(
        opacity: _opacityCurve,
        child: widget.child,
      ),
    );
  }
}

class FluidIconPop extends StatefulWidget {
  const FluidIconPop({
    super.key,
    required this.child,
    this.active = false,
    this.triggerKey,
    this.peakScale = 1.24,
    this.duration,
  });

  final Widget child;
  final bool active;
  final Object? triggerKey;
  final double peakScale;
  final Duration? duration;

  @override
  State<FluidIconPop> createState() => _FluidIconPopState();
}

class _FluidIconPopState extends State<FluidIconPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _scale = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncConfig();
  }

  @override
  void didUpdateWidget(covariant FluidIconPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncConfig();
    final activated = widget.active && !oldWidget.active;
    final keyChanged =
        widget.triggerKey != null && widget.triggerKey != oldWidget.triggerKey;
    if ((activated || keyChanged) && !AppMotion.isReduced(context)) {
      _controller.forward(from: 0.0);
    }
  }

  void _syncConfig() {
    _controller.duration = AppMotion.duration(
      widget.duration ?? AppMotion.standard,
      context,
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: widget.peakScale,
        ).chain(CurveTween(curve: AppMotion.enterCurve)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: widget.peakScale,
          end: 1.0,
        ).chain(CurveTween(curve: AppMotion.fluidCurve)),
        weight: 58,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isReduced(context)) {
      return widget.child;
    }
    return ScaleTransition(
      scale: _scale,
      child: widget.child,
    );
  }
}

class FluidHudVisibility extends StatelessWidget {
  const FluidHudVisibility({
    super.key,
    required this.visible,
    required this.child,
    this.duration,
    this.hiddenScale = 0.94,
    this.ignoringWhenHidden = true,
  });

  final bool visible;
  final Widget child;
  final Duration? duration;
  final double hiddenScale;
  final bool ignoringWhenHidden;

  @override
  Widget build(BuildContext context) {
    final effDuration = AppMotion.isDisabled(context)
        ? Duration.zero
        : AppMotion.duration(duration ?? AppMotion.quick, context);
    final curve = AppMotion.curve(
      visible ? AppMotion.enterCurve : AppMotion.exitCurve,
      context,
    );
    final reduced = AppMotion.isReduced(context);

    Widget result = AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: effDuration,
      curve: curve,
      child: reduced
          ? child
          : AnimatedScale(
              scale: visible ? 1.0 : hiddenScale,
              duration: effDuration,
              curve: curve,
              child: child,
            ),
    );

    if (ignoringWhenHidden) {
      result = IgnorePointer(ignoring: !visible, child: result);
    }
    return result;
  }
}

class FluidTabContentDepth extends StatelessWidget {
  const FluidTabContentDepth({
    super.key,
    required this.active,
    required this.child,
    this.inactiveScale = 0.985,
    this.inactiveOpacity = 0.9,
  });

  final bool active;
  final Widget child;
  final double inactiveScale;
  final double inactiveOpacity;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isDisabled(context)) {
      return child;
    }
    final duration = AppMotion.duration(AppMotion.quick, context);
    final curve = AppMotion.curve(AppMotion.fluidCurve, context);
    final reduced = AppMotion.isReduced(context);

    Widget result = AnimatedOpacity(
      opacity: active ? 1.0 : inactiveOpacity,
      duration: duration,
      curve: curve,
      child: child,
    );
    if (!reduced) {
      result = AnimatedScale(
        scale: active ? 1.0 : inactiveScale,
        duration: duration,
        curve: curve,
        child: result,
      );
    }
    return result;
  }
}

class FluidIndexedStack extends StatefulWidget {
  const FluidIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration,
    this.inactiveScale = 0.985,
  });

  final int index;
  final List<Widget> children;
  final Duration? duration;
  final double inactiveScale;

  @override
  State<FluidIndexedStack> createState() => _FluidIndexedStackState();
}

class _FluidIndexedStackState extends State<FluidIndexedStack> {
  late List<bool> _activated;
  late List<bool> _stayingMountedForExit;

  @override
  void initState() {
    super.initState();
    _initFlags();
  }

  void _initFlags() {
    final len = widget.children.length;
    _activated = List<bool>.generate(len, (i) => i == widget.index);
    _stayingMountedForExit = List<bool>.filled(len, false);
  }

  @override
  void didUpdateWidget(covariant FluidIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length != _activated.length) {
      final oldActivated = _activated;
      final len = widget.children.length;
      _activated = List<bool>.generate(
        len,
        (i) => (i < oldActivated.length && oldActivated[i]) || i == widget.index,
      );
      _stayingMountedForExit = List<bool>.filled(len, false);
    }
    if (widget.index >= 0 && widget.index < _activated.length) {
      _activated[widget.index] = true;
      _stayingMountedForExit[widget.index] = false;
    }
    if (oldWidget.index != widget.index &&
        oldWidget.index >= 0 &&
        oldWidget.index < _stayingMountedForExit.length) {
      _stayingMountedForExit[oldWidget.index] = !AppMotion.isDisabled(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = AppMotion.isDisabled(context);
    final reduced = AppMotion.isReduced(context);
    final duration = disabled
        ? Duration.zero
        : AppMotion.duration(widget.duration ?? AppMotion.quick, context);
    final curve = AppMotion.curve(AppMotion.fluidCurve, context);

    return Stack(
      fit: StackFit.expand,
      children: List<Widget>.generate(widget.children.length, (i) {
        if (!_activated[i]) {
          return const SizedBox.shrink();
        }
        final isActive = i == widget.index;
        final offstage = !isActive && (disabled || !_stayingMountedForExit[i]);

        Widget child = TickerMode(
          enabled: isActive,
          child: HeroMode(
            enabled: isActive,
            child: widget.children[i],
          ),
        );
        if (!reduced) {
          child = AnimatedScale(
            scale: isActive ? 1.0 : widget.inactiveScale,
            duration: duration,
            curve: curve,
            child: child,
          );
        }

        return Offstage(
          offstage: offstage,
          child: ExcludeSemantics(
            excluding: !isActive,
            child: IgnorePointer(
              ignoring: !isActive,
              child: AnimatedOpacity(
                opacity: isActive ? 1.0 : 0.0,
                duration: duration,
                curve: curve,
                onEnd: () {
                  if (!isActive &&
                      i < _stayingMountedForExit.length &&
                      _stayingMountedForExit[i] &&
                      mounted) {
                    setState(() {
                      _stayingMountedForExit[i] = false;
                    });
                  }
                },
                child: child,
              ),
            ),
          ),
        );
      }),
    );
  }
}
