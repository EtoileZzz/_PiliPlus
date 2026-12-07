import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:material_ui/material_ui.dart';

class FluidFullscreenContainer extends StatelessWidget {
  const FluidFullscreenContainer({
    super.key,
    required this.isTransitioning,
    required this.child,
  });

  final bool isTransitioning;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isDisabled(context)) {
      return child;
    }
    return AnimatedOpacity(
      opacity: isTransitioning ? 0.15 : 1.0,
      duration: AppMotion.duration(
        isTransitioning ? AppMotion.instant : AppMotion.quick,
        context,
      ),
      curve: AppMotion.curve(
        isTransitioning ? AppMotion.exitCurve : AppMotion.enterCurve,
        context,
      ),
      child: child,
    );
  }
}

class FluidFullscreenPlayerBox extends StatefulWidget {
  const FluidFullscreenPlayerBox({
    super.key,
    required this.isFullScreen,
    required this.isPortrait,
    required this.width,
    required this.height,
    required this.builder,
    this.duration,
  });

  final bool isFullScreen;
  final bool isPortrait;
  final double width;
  final double height;
  final Widget Function(double width, double height) builder;
  final Duration? duration;

  @override
  State<FluidFullscreenPlayerBox> createState() =>
      _FluidFullscreenPlayerBoxState();
}

class _FluidFullscreenPlayerBoxState extends State<FluidFullscreenPlayerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Size _beginSize;
  late Size _endSize;
  late Size _currentSize;
  CurvedAnimation? _curvedAnim;
  late Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)..addListener(_onTick);
    _beginSize = Size(widget.width, widget.height);
    _endSize = _beginSize;
    _currentSize = _beginSize;
    _curved = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCurve();
  }

  void _syncCurve() {
    _controller.duration = AppMotion.duration(
      widget.duration ?? AppMotion.medium,
      context,
    );
    _curvedAnim?.dispose();
    _curvedAnim = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.curve(AppMotion.fluidCurve, context),
    );
    _curved = _curvedAnim!;
  }

  void _onTick() {
    final nextSize = Size.lerp(_beginSize, _endSize, _curved.value)!;
    if (nextSize != _currentSize) {
      setState(() {
        _currentSize = nextSize;
      });
    }
  }

  @override
  void didUpdateWidget(covariant FluidFullscreenPlayerBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCurve();

    final target = Size(widget.width, widget.height);
    final orientationChanged = widget.isPortrait != oldWidget.isPortrait;
    final fsChanged = widget.isFullScreen != oldWidget.isFullScreen;

    if (orientationChanged || AppMotion.isDisabled(context)) {
      _controller.stop();
      _beginSize = target;
      _endSize = target;
      _currentSize = target;
      return;
    }

    if (target != _endSize) {
      if (fsChanged && _controller.duration! > Duration.zero) {
        _beginSize = _currentSize;
        _endSize = target;
        _controller.forward(from: 0.0);
      } else if (_controller.isAnimating) {
        _beginSize = _currentSize;
        _endSize = target;
        _controller.forward(from: 0.0);
      } else {
        _beginSize = target;
        _endSize = target;
        _currentSize = target;
      }
    }
  }

  @override
  void dispose() {
    _curvedAnim?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _currentSize.width,
      height: _currentSize.height,
      child: widget.builder(_currentSize.width, _currentSize.height),
    );
  }
}

class FluidFullscreenPanel extends StatefulWidget {
  const FluidFullscreenPanel({
    super.key,
    required this.isFullScreen,
    required this.child,
    this.collapseAxis,
  });

  final bool isFullScreen;
  final Widget child;
  final Axis? collapseAxis;

  @override
  State<FluidFullscreenPanel> createState() => _FluidFullscreenPanelState();
}

class _FluidFullscreenPanelState extends State<FluidFullscreenPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  CurvedAnimation? _sizeAnim;
  CurvedAnimation? _opacityAnim;
  late Animation<double> _sizeFactor;
  late Animation<double> _opacity;
  bool _stayMountedWhileHiding = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: widget.isFullScreen ? 0.0 : 1.0,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed &&
          widget.isFullScreen &&
          _stayMountedWhileHiding &&
          mounted) {
        setState(() {
          _stayMountedWhileHiding = false;
        });
      }
    });
    _sizeFactor = const AlwaysStoppedAnimation<double>(1.0);
    _opacity = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCurves();
  }

  void _syncCurves() {
    _controller.duration = AppMotion.duration(
      widget.collapseAxis != null ? AppMotion.medium : AppMotion.quick,
      context,
    );
    _sizeAnim?.dispose();
    _sizeAnim = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.curve(AppMotion.fluidCurve, context),
    );
    _sizeFactor = _sizeAnim!;

    _opacityAnim?.dispose();
    _opacityAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 1.0, curve: AppMotion.fluidCurve),
    );
    _opacity = _opacityAnim!;
  }

  @override
  void didUpdateWidget(covariant FluidFullscreenPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCurves();
    if (widget.isFullScreen != oldWidget.isFullScreen) {
      if (AppMotion.isDisabled(context)) {
        _stayMountedWhileHiding = false;
        _controller.value = widget.isFullScreen ? 0.0 : 1.0;
      } else if (widget.isFullScreen) {
        _stayMountedWhileHiding = true;
        _controller.reverse();
      } else {
        _stayMountedWhileHiding = false;
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _sizeAnim?.dispose();
    _opacityAnim?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = AppMotion.isDisabled(context);
    final hidden = widget.isFullScreen && (disabled || !_stayMountedWhileHiding);

    if (disabled) {
      return Offstage(
        offstage: widget.isFullScreen,
        child: widget.child,
      );
    }

    Widget result = FadeTransition(
      opacity: _opacity,
      child: widget.child,
    );

    if (widget.collapseAxis case final axis?) {
      result = AnimatedBuilder(
        animation: _sizeFactor,
        builder: (context, inner) {
          final f = _sizeFactor.value;
          return ClipRect(
            child: Align(
              alignment: Alignment.topLeft,
              widthFactor: axis == Axis.horizontal ? f : null,
              heightFactor: axis == Axis.vertical ? f : null,
              child: inner,
            ),
          );
        },
        child: result,
      );
    }

    return Offstage(
      offstage: hidden,
      child: IgnorePointer(
        ignoring: widget.isFullScreen,
        child: result,
      ),
    );
  }
}
