import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

enum AppRouteTransitionType {
  parallax,
  media,
  search,
  modalSheet,
}

class SemanticGetPageRoute<T> extends GetPageRoute<T> {
  SemanticGetPageRoute({
    super.settings,
    super.parameter,
    super.barrierDismissible = false,
    super.barrierColor,
    super.binding,
    super.bindings,
    super.routeName,
    super.page,
    super.barrierLabel,
    super.maintainState = true,
    super.middlewares,
    this.transitionType = AppRouteTransitionType.parallax,
    this.useSemantic,
  });

  final AppRouteTransitionType transitionType;
  final bool? useSemantic;

  bool get _useSemantic => useSemantic ?? Pref.useSemanticTransition;

  @override
  Duration get transitionDuration {
    if (!_useSemantic) {
      return super.transitionDuration;
    }
    return switch (transitionType) {
      AppRouteTransitionType.parallax => AppMotion.duration(AppMotion.standard),
      AppRouteTransitionType.media => AppMotion.duration(AppMotion.medium),
      AppRouteTransitionType.search => AppMotion.duration(AppMotion.quick),
      AppRouteTransitionType.modalSheet => AppMotion.duration(AppMotion.medium),
    };
  }

  @override
  Duration get reverseTransitionDuration {
    if (!_useSemantic) {
      return super.reverseTransitionDuration;
    }
    return switch (transitionType) {
      AppRouteTransitionType.parallax => AppMotion.duration(AppMotion.quick),
      AppRouteTransitionType.media => AppMotion.duration(AppMotion.standard),
      AppRouteTransitionType.search => AppMotion.duration(AppMotion.instant),
      AppRouteTransitionType.modalSheet => AppMotion.duration(AppMotion.quick),
    };
  }

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) {
    if (!_useSemantic) {
      return super.canTransitionTo(nextRoute);
    }
    if (nextRoute is PageRoute && nextRoute.fullscreenDialog) {
      return false;
    }
    return nextRoute is SemanticGetPageRoute || super.canTransitionTo(nextRoute);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!_useSemantic) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    if (AppMotion.isDisabled(context)) {
      return child;
    }
    if (AppMotion.isReduced(context)) {
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: AppMotion.standardCurve)),
        child: child,
      );
    }

    switch (transitionType) {
      case AppRouteTransitionType.parallax:
        final canEdgeSwipe =
            PlatformUtils.isMobile &&
            !isFirst &&
            !fullscreenDialog &&
            popDisposition == RoutePopDisposition.pop &&
            controller != null;
        final wrappedChild = canEdgeSwipe
            ? _ParallaxEdgeSwipeBack(
                route: this,
                animationController: controller!,
                child: child,
              )
            : child;
        return buildFluidParallaxTransition(
          context: context,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          linearTransition: popGestureInProgress,
          child: wrappedChild,
        );

      case AppRouteTransitionType.media:
        final hasCoverHero =
            settings.arguments is Map &&
            (settings.arguments as Map)['coverHeroTag'] != null;
        final enterFade = animation.drive(
          CurveTween(
            curve: const Interval(0.0, 0.78, curve: AppMotion.enterCurve),
          ),
        );
        final secScale = Tween<double>(begin: 1.0, end: 0.965)
            .chain(CurveTween(curve: AppMotion.fluidCurve))
            .animate(secondaryAnimation);
        if (hasCoverHero) {
          return ScaleTransition(
            scale: secScale,
            child: FadeTransition(
              opacity: enterFade,
              child: child,
            ),
          );
        }
        final enterScale = Tween<double>(begin: 0.96, end: 1.0)
            .chain(CurveTween(curve: AppMotion.enterCurve))
            .animate(animation);
        return ScaleTransition(
          scale: secScale,
          child: FadeTransition(
            opacity: enterFade,
            child: ScaleTransition(
              scale: enterScale,
              child: child,
            ),
          ),
        );

      case AppRouteTransitionType.search:
        final fadeAnim = animation.drive(
          CurveTween(curve: AppMotion.enterCurve),
        );
        final slideAnim = Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).chain(CurveTween(curve: AppMotion.enterCurve)).animate(animation);
        return FadeTransition(
          opacity: fadeAnim,
          child: SlideTransition(
            position: slideAnim,
            child: child,
          ),
        );

      case AppRouteTransitionType.modalSheet:
        final slideAnim = Tween<Offset>(
          begin: const Offset(0, 1.0),
          end: Offset.zero,
        ).chain(CurveTween(curve: AppMotion.fluidCurve)).animate(animation);
        final secScale = Tween<double>(begin: 1.0, end: 0.965)
            .chain(CurveTween(curve: AppMotion.fluidCurve))
            .animate(secondaryAnimation);
        return ScaleTransition(
          scale: secScale,
          child: SlideTransition(
            position: slideAnim,
            child: child,
          ),
        );
    }
  }
}

Widget buildFluidParallaxTransition({
  required BuildContext context,
  required Animation<double> animation,
  required Animation<double> secondaryAnimation,
  required bool linearTransition,
  required Widget child,
}) {
  final primaryTween = Tween<Offset>(
    begin: const Offset(1.0, 0.0),
    end: Offset.zero,
  );
  final primarySlide = linearTransition
      ? primaryTween.animate(animation)
      : primaryTween
          .chain(CurveTween(curve: AppMotion.fluidCurve))
          .animate(animation);

  final secondarySlide = Tween<Offset>(
    begin: Offset.zero,
    end: const Offset(-0.22, 0.0),
  )
      .chain(CurveTween(curve: AppMotion.fluidCurve))
      .animate(secondaryAnimation);

  return SlideTransition(
    position: secondarySlide,
    child: SlideTransition(
      position: primarySlide,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          child,
          PositionedDirectional(
            start: -16,
            top: 0,
            bottom: 0,
            width: 16,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: animation,
                builder: (context, edge) {
                  final v = animation.value;
                  final opacity = (v > 0.0 && v < 1.0)
                      ? (1.0 - v * 0.35).clamp(0.0, 1.0)
                      : 0.0;
                  return Opacity(opacity: opacity, child: edge);
                },
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.centerStart,
                      end: AlignmentDirectional.centerEnd,
                      colors: [
                        Color(0x00000000),
                        Color(0x24000000),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: secondaryAnimation.drive(
                  Tween<double>(begin: 0.0, end: 0.14).chain(
                    CurveTween(curve: AppMotion.fluidCurve),
                  ),
                ),
                child: const ColoredBox(color: Colors.black),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ParallaxEdgeSwipeBack extends StatefulWidget {
  const _ParallaxEdgeSwipeBack({
    required this.route,
    required this.animationController,
    required this.child,
  });

  final PageRoute<dynamic> route;
  final AnimationController animationController;
  final Widget child;

  @override
  State<_ParallaxEdgeSwipeBack> createState() => _ParallaxEdgeSwipeBackState();
}

class _ParallaxEdgeSwipeBackState extends State<_ParallaxEdgeSwipeBack> {
  bool _dragging = false;

  void _handleDragStart(DragStartDetails details) {
    final navigator = widget.route.navigator;
    if (navigator == null || navigator.userGestureInProgress) {
      return;
    }
    _dragging = true;
    navigator.didStartUserGesture();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 0) return;
    final delta = (details.primaryDelta ?? 0.0) / width;
    widget.animationController.value =
        (widget.animationController.value - delta).clamp(0.0, 1.0);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final navigator = widget.route.navigator;
    if (navigator == null) return;

    final velocity = details.velocity.pixelsPerSecond.dx;
    final shouldPop =
        velocity > 350.0 || widget.animationController.value < 0.5;
    navigator.didStopUserGesture();

    if (shouldPop) {
      navigator.maybePop();
    } else {
      widget.animationController.animateTo(
        1.0,
        duration: AppMotion.duration(AppMotion.quick, context),
        curve: AppMotion.curve(AppMotion.fluidCurve, context),
      );
    }
  }

  void _handleDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    widget.route.navigator?.didStopUserGesture();
    widget.animationController.animateTo(
      1.0,
      duration: AppMotion.duration(AppMotion.quick, context),
      curve: AppMotion.curve(AppMotion.fluidCurve, context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: 24,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            onHorizontalDragCancel: _handleDragCancel,
          ),
        ),
      ],
    );
  }
}

class FluidPageTransitionsBuilder extends PageTransitionsBuilder {
  const FluidPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.isDisabled(context)) {
      return child;
    }
    if (AppMotion.isReduced(context)) {
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: AppMotion.standardCurve)),
        child: child,
      );
    }
    return buildFluidParallaxTransition(
      context: context,
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      linearTransition: route.popGestureInProgress,
      child: child,
    );
  }
}

class FluidCoverHero extends StatelessWidget {
  const FluidCoverHero({
    super.key,
    required this.tag,
    required this.child,
    this.borderRadius = BorderRadius.zero,
  });

  final Object? tag;
  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    if (tag == null) {
      return borderRadius == BorderRadius.zero
          ? child
          : ClipRRect(borderRadius: borderRadius, child: child);
    }
    final enabled = !AppMotion.isReduced(context);
    Widget hero = HeroMode(
      enabled: enabled,
      child: Hero(
        tag: tag!,
        createRectTween: (begin, end) =>
            MaterialRectArcTween(begin: begin, end: end),
        placeholderBuilder: (context, heroSize, child) =>
            SizedBox.fromSize(size: heroSize),
        flightShuttleBuilder:
            (
              flightContext,
              animation,
              flightDirection,
              fromHeroContext,
              toHeroContext,
            ) {
              final fromHero = fromHeroContext.widget as Hero;
              final toHero = toHeroContext.widget as Hero;
              final pushing = flightDirection == HeroFlightDirection.push;
              final fromFluid = fromHeroContext
                  .findAncestorWidgetOfExactType<FluidCoverHero>();
              final toFluid = toHeroContext
                  .findAncestorWidgetOfExactType<FluidCoverHero>();
              final fromR = fromFluid?.borderRadius ?? BorderRadius.zero;
              final toR = toFluid?.borderRadius ?? BorderRadius.zero;
              final lowerR = pushing ? fromR : toR;
              final upperR = pushing ? toR : fromR;
              // Prefer the card bitmap (fromHero on push, toHero on pop) so
              // flight never flashes an uncached loading placeholder.
              final shuttleContent = SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: pushing ? fromHero.child : toHero.child,
                ),
              );

              return AnimatedBuilder(
                animation: animation,
                builder: (context, inner) {
                  final radius = BorderRadius.lerp(
                    lowerR,
                    upperR,
                    AppMotion.fluidCurve.transform(
                      animation.value.clamp(0.0, 1.0),
                    ),
                  )!;
                  return ClipRRect(
                    borderRadius: radius,
                    child: inner,
                  );
                },
                child: shuttleContent,
              );
            },
        child: child,
      ),
    );
    if (borderRadius != BorderRadius.zero) {
      hero = ClipRRect(borderRadius: borderRadius, child: hero);
    }
    return hero;
  }
}

class FluidRouteEntrance extends StatelessWidget {
  const FluidRouteEntrance({
    super.key,
    required this.child,
    this.beginOffset = const Offset(0, 0.04),
  });

  final Widget child;
  final Offset beginOffset;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isDisabled(context)) {
      return child;
    }
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null) {
      return child;
    }
    final curved = animation.drive(
      CurveTween(
        curve: const Interval(0.18, 0.92, curve: AppMotion.enterCurve),
      ),
    );
    Widget result = FadeTransition(opacity: curved, child: child);
    if (!AppMotion.isReduced(context) && beginOffset != Offset.zero) {
      result = SlideTransition(
        position: Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(curved),
        child: result,
      );
    }
    return result;
  }
}
