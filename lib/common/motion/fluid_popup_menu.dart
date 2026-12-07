import 'dart:async' show unawaited;
import 'dart:ui' show DisplayFeature;

import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

const Duration _kFluidMenuOpenDuration = Duration(milliseconds: 240);
const Duration _kFluidMenuCloseDuration = Duration(milliseconds: 170);
const double _kMenuMaxWidth = 5.0 * _kMenuWidthStep;
const double _kMenuMinWidth = 2.0 * _kMenuWidthStep;
const double _kMenuWidthStep = 56.0;
const double _kMenuScreenPadding = 8.0;

class _FluidPopupMenuDefaultsM3 extends PopupMenuThemeData {
  _FluidPopupMenuDefaultsM3(this.context) : super(elevation: 3.0);

  final BuildContext context;
  late final ThemeData _theme = Theme.of(context);
  late final ColorScheme _colors = _theme.colorScheme;

  @override
  Color? get color => _colors.surfaceContainer;

  @override
  Color? get shadowColor => _colors.shadow;

  @override
  Color? get surfaceTintColor => Colors.transparent;

  @override
  ShapeBorder? get shape => const RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12.0)),
  );

  @override
  EdgeInsets? get menuPadding => const EdgeInsets.symmetric(vertical: 8.0);
}

class _FluidPopupMenuDefaultsM2 extends PopupMenuThemeData {
  const _FluidPopupMenuDefaultsM2() : super(elevation: 8.0);

  @override
  EdgeInsets? get menuPadding => const EdgeInsets.symmetric(vertical: 8.0);
}

class _FluidMenuItem extends SingleChildRenderObjectWidget {
  const _FluidMenuItem({
    required this.onLayout,
    required super.child,
  });

  final ValueChanged<Size> onLayout;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderFluidMenuItem(onLayout);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderFluidMenuItem renderObject,
  ) {
    renderObject.onLayout = onLayout;
  }
}

class _RenderFluidMenuItem extends RenderShiftedBox {
  _RenderFluidMenuItem(this.onLayout, [RenderBox? child]) : super(child);

  ValueChanged<Size> onLayout;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    return child?.getDryLayout(constraints) ?? Size.zero;
  }

  @override
  void performLayout() {
    if (child == null) {
      size = Size.zero;
    } else {
      child!.layout(constraints, parentUsesSize: true);
      size = constraints.constrain(child!.size);
    }
    onLayout(size);
  }
}

class _FluidPopupMenu<T> extends StatelessWidget {
  const _FluidPopupMenu({
    super.key,
    required this.route,
    required this.itemKeys,
    required this.anchorAlignment,
    required this.opensUpward,
    this.semanticLabel,
    this.constraints,
    required this.clipBehavior,
  });

  final _FluidPopupMenuRoute<T> route;
  final List<GlobalKey> itemKeys;
  final Alignment anchorAlignment;
  final bool opensUpward;
  final String? semanticLabel;
  final BoxConstraints? constraints;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PopupMenuThemeData popupMenuTheme = PopupMenuTheme.of(context);
    final PopupMenuThemeData defaults = theme.useMaterial3
        ? _FluidPopupMenuDefaultsM3(context)
        : const _FluidPopupMenuDefaultsM2();

    final children = <Widget>[];
    for (var i = 0; i < route.items.length; i += 1) {
      Widget item = route.items[i];
      if (route.initialValue != null &&
          route.items[i].represents(route.initialValue)) {
        item = ColoredBox(color: theme.highlightColor, child: item);
      }
      children.add(
        _FluidMenuItem(
          onLayout: (Size size) {
            route.itemSizes[i] = size;
          },
          child: KeyedSubtree(key: itemKeys[i], child: item),
        ),
      );
    }

    final Widget surface = Material(
      shape: route.shape ?? popupMenuTheme.shape ?? defaults.shape,
      color: route.color ?? popupMenuTheme.color ?? defaults.color,
      clipBehavior: clipBehavior,
      type: MaterialType.card,
      elevation: route.elevation ?? popupMenuTheme.elevation ?? defaults.elevation!,
      shadowColor:
          route.shadowColor ?? popupMenuTheme.shadowColor ?? defaults.shadowColor,
      surfaceTintColor:
          route.surfaceTintColor ??
          popupMenuTheme.surfaceTintColor ??
          defaults.surfaceTintColor,
      child: ConstrainedBox(
        constraints:
            constraints ??
            const BoxConstraints(
              minWidth: _kMenuMinWidth,
              maxWidth: _kMenuMaxWidth,
            ),
        child: IntrinsicWidth(
          stepWidth: _kMenuWidthStep,
          child: Semantics(
            role: SemanticsRole.menu,
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: semanticLabel,
            child: SingleChildScrollView(
              padding:
                  route.menuPadding ??
                  popupMenuTheme.menuPadding ??
                  defaults.menuPadding,
              child: ListBody(children: children),
            ),
          ),
        ),
      ),
    );

    final Animation<double> anim = route.curvedAnimation ?? route.animation!;
    if (route.disabled || route.popUpAnimationStyle == AnimationStyle.noAnimation) {
      return surface;
    }

    final Widget faded = FadeTransition(opacity: anim, child: surface);
    if (route.reduced) {
      return faded;
    }

    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset(0.0, opensUpward ? 0.035 : -0.035),
        end: Offset.zero,
      ).animate(anim),
      child: ScaleTransition(
        alignment: anchorAlignment,
        scale: Tween<double>(begin: 0.88, end: 1.0).animate(anim),
        child: faded,
      ),
    );
  }
}

class _FluidPopupMenuRouteLayout extends SingleChildLayoutDelegate {
  _FluidPopupMenuRouteLayout(
    this.position,
    this.itemSizes,
    this.selectedItemIndex,
    this.textDirection,
    this.padding,
    this.avoidBounds,
  );

  final RelativeRect position;
  List<Size?> itemSizes;
  final int? selectedItemIndex;
  final TextDirection textDirection;
  EdgeInsets padding;
  final Set<Rect> avoidBounds;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints.loose(
      constraints.biggest,
    ).deflate(const EdgeInsets.all(_kMenuScreenPadding) + padding);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final double y = position.top;
    double x;
    if (position.left > position.right) {
      x = size.width - position.right - childSize.width;
    } else if (position.left < position.right) {
      x = position.left;
    } else {
      x = switch (textDirection) {
        TextDirection.rtl => size.width - position.right - childSize.width,
        TextDirection.ltr => position.left,
      };
    }
    final Offset wantedPosition = Offset(x, y);
    final Offset originCenter = position.toRect(Offset.zero & size).center;
    final Iterable<Rect> subScreens = DisplayFeatureSubScreen.subScreensInBounds(
      Offset.zero & size,
      avoidBounds,
    );
    final Rect subScreen = _closestScreen(subScreens, originCenter);
    return _fitInsideScreen(subScreen, childSize, wantedPosition);
  }

  Rect _closestScreen(Iterable<Rect> screens, Offset point) {
    Rect closest = screens.first;
    for (final screen in screens) {
      if ((screen.center - point).distance <
          (closest.center - point).distance) {
        closest = screen;
      }
    }
    return closest;
  }

  Offset _fitInsideScreen(
    Rect screen,
    Size childSize,
    Offset wantedPosition,
  ) {
    double x = wantedPosition.dx;
    double y = wantedPosition.dy;
    if (x < screen.left + _kMenuScreenPadding + padding.left) {
      x = screen.left + _kMenuScreenPadding + padding.left;
    } else if (x + childSize.width >
        screen.right - _kMenuScreenPadding - padding.right) {
      x = screen.right - childSize.width - _kMenuScreenPadding - padding.right;
    }
    if (y < screen.top + _kMenuScreenPadding + padding.top) {
      y = _kMenuScreenPadding + padding.top;
    } else if (y + childSize.height >
        screen.bottom - _kMenuScreenPadding - padding.bottom) {
      y = screen.bottom - childSize.height - _kMenuScreenPadding - padding.bottom;
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_FluidPopupMenuRouteLayout oldDelegate) {
    return position != oldDelegate.position ||
        selectedItemIndex != oldDelegate.selectedItemIndex ||
        textDirection != oldDelegate.textDirection ||
        !listEquals(itemSizes, oldDelegate.itemSizes) ||
        padding != oldDelegate.padding ||
        !setEquals(avoidBounds, oldDelegate.avoidBounds);
  }
}

class _FluidPopupMenuRoute<T> extends PopupRoute<T> {
  _FluidPopupMenuRoute({
    this.position,
    this.positionBuilder,
    required this.items,
    required this.itemKeys,
    this.initialValue,
    this.elevation,
    this.surfaceTintColor,
    this.shadowColor,
    required this.barrierLabel,
    this.semanticLabel,
    this.shape,
    this.menuPadding,
    this.color,
    required this.capturedThemes,
    this.constraints,
    required this.clipBehavior,
    super.settings,
    super.requestFocus,
    this.popUpAnimationStyle,
    required this.disabled,
    required this.reduced,
    required this.openDuration,
    required this.closeDuration,
    required this.openCurve,
    required this.closeCurve,
  }) : assert(
         (position != null) != (positionBuilder != null),
         'Either position or positionBuilder must be provided.',
       ),
       itemSizes = List<Size?>.filled(items.length, null),
       super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  final RelativeRect? position;
  final PopupMenuPositionBuilder? positionBuilder;
  final List<PopupMenuEntry<T>> items;
  final List<GlobalKey> itemKeys;
  final List<Size?> itemSizes;
  final T? initialValue;
  final double? elevation;
  final Color? surfaceTintColor;
  final Color? shadowColor;
  final String? semanticLabel;
  final ShapeBorder? shape;
  final EdgeInsetsGeometry? menuPadding;
  final Color? color;
  final CapturedThemes capturedThemes;
  final BoxConstraints? constraints;
  final Clip clipBehavior;
  final AnimationStyle? popUpAnimationStyle;
  final bool disabled;
  final bool reduced;
  final Duration openDuration;
  final Duration closeDuration;
  final Curve openCurve;
  final Curve closeCurve;

  CurvedAnimation? curvedAnimation;

  @override
  Animation<double> createAnimation() {
    final parent = super.createAnimation();
    if (disabled || popUpAnimationStyle == AnimationStyle.noAnimation) {
      return parent;
    }
    return curvedAnimation ??= CurvedAnimation(
      parent: parent,
      curve: popUpAnimationStyle?.curve ?? openCurve,
      reverseCurve: popUpAnimationStyle?.reverseCurve ?? closeCurve,
    );
  }

  void _scrollTo(int selectedItemIndex) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final ctx = itemKeys[selectedItemIndex].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx);
      }
    });
  }

  @override
  Duration get transitionDuration =>
      disabled ? Duration.zero : (popUpAnimationStyle?.duration ?? openDuration);

  @override
  Duration get reverseTransitionDuration => disabled
      ? Duration.zero
      : (popUpAnimationStyle?.reverseDuration ?? closeDuration);

  @override
  bool get barrierDismissible => true;

  @override
  Color? get barrierColor => null;

  @override
  final String barrierLabel;

  @override
  bool get isMenu => true;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    int? selectedItemIndex;
    if (initialValue != null) {
      for (var index = 0;
          selectedItemIndex == null && index < items.length;
          index += 1) {
        if (items[index].represents(initialValue)) {
          selectedItemIndex = index;
        }
      }
    }
    if (selectedItemIndex != null) {
      _scrollTo(selectedItemIndex);
    }

    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final TextDirection textDirection = Directionality.of(context);
    final double estimatedHeight =
        items.fold<double>(16.0, (sum, entry) => sum + entry.height);

    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      removeLeft: true,
      removeRight: true,
      child: LayoutBuilder(
        builder: (BuildContext layoutContext, BoxConstraints boxConstraints) {
          final RelativeRect resolvedPosition =
              positionBuilder?.call(layoutContext, boxConstraints) ?? position!;
          final double alignX;
          if (resolvedPosition.left > resolvedPosition.right) {
            alignX = 1.0;
          } else if (resolvedPosition.left < resolvedPosition.right) {
            alignX = -1.0;
          } else {
            alignX = textDirection == TextDirection.rtl ? 1.0 : -1.0;
          }

          final double availableBelow =
              boxConstraints.maxHeight -
              resolvedPosition.top -
              _kMenuScreenPadding -
              mediaQuery.padding.bottom;
          final bool opensUpward =
              estimatedHeight > availableBelow &&
              resolvedPosition.top > boxConstraints.maxHeight * 0.5;
          final double alignY = opensUpward ? 1.0 : -1.0;

          final Widget menu = _FluidPopupMenu<T>(
            route: this,
            itemKeys: itemKeys,
            anchorAlignment: Alignment(alignX, alignY),
            opensUpward: opensUpward,
            semanticLabel: semanticLabel,
            constraints: constraints,
            clipBehavior: clipBehavior,
          );

          return CustomSingleChildLayout(
            delegate: _FluidPopupMenuRouteLayout(
              resolvedPosition,
              itemSizes,
              selectedItemIndex,
              textDirection,
              mediaQuery.padding,
              _avoidBounds(mediaQuery),
            ),
            child: capturedThemes.wrap(menu),
          );
        },
      ),
    );
  }

  Set<Rect> _avoidBounds(MediaQueryData mediaQuery) {
    final Set<Rect> bounds = <Rect>{};
    for (final DisplayFeature feature in mediaQuery.displayFeatures) {
      if (feature.bounds.shortestSide > 0) {
        bounds.add(feature.bounds);
      }
    }
    return bounds;
  }

  @override
  void dispose() {
    curvedAnimation?.dispose();
    super.dispose();
  }
}

@awaitNotRequired
Future<T?> showFluidMenu<T>({
  required BuildContext context,
  RelativeRect? position,
  PopupMenuPositionBuilder? positionBuilder,
  required List<PopupMenuEntry<T>> items,
  T? initialValue,
  double? elevation,
  Color? shadowColor,
  Color? surfaceTintColor,
  String? semanticLabel,
  ShapeBorder? shape,
  EdgeInsetsGeometry? menuPadding,
  Color? color,
  bool useRootNavigator = false,
  BoxConstraints? constraints,
  Clip clipBehavior = Clip.none,
  RouteSettings? routeSettings,
  AnimationStyle? popUpAnimationStyle,
  bool? requestFocus,
}) {
  assert(items.isNotEmpty);
  assert(debugCheckHasMaterialLocalizations(context));
  assert(
    (position != null) != (positionBuilder != null),
    'Either position or positionBuilder must be provided.',
  );

  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      break;
    case TargetPlatform.android:
    case TargetPlatform.fuchsia:
    case TargetPlatform.linux:
    case TargetPlatform.windows:
      semanticLabel ??= MaterialLocalizations.of(context).popupMenuLabel;
  }

  final disabled = AppMotion.isDisabled(context);
  final reduced = AppMotion.isReduced(context);
  final openDuration = disabled
      ? Duration.zero
      : AppMotion.duration(_kFluidMenuOpenDuration, context);
  final closeDuration = disabled
      ? Duration.zero
      : AppMotion.duration(_kFluidMenuCloseDuration, context);
  final openCurve = AppMotion.curve(AppMotion.expandCurve, context);
  final closeCurve = AppMotion.curve(AppMotion.exitCurve, context);

  final menuItemKeys = List<GlobalKey>.generate(items.length, (_) => GlobalKey());
  final NavigatorState navigator = Navigator.of(
    context,
    rootNavigator: useRootNavigator,
  );
  return navigator.push(
    _FluidPopupMenuRoute<T>(
      position: position,
      positionBuilder: positionBuilder,
      items: items,
      itemKeys: menuItemKeys,
      initialValue: initialValue,
      elevation: elevation,
      shadowColor: shadowColor,
      surfaceTintColor: surfaceTintColor,
      semanticLabel: semanticLabel,
      barrierLabel: MaterialLocalizations.of(context).menuDismissLabel,
      shape: shape,
      menuPadding: menuPadding,
      color: color,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      constraints: constraints,
      clipBehavior: clipBehavior,
      settings: routeSettings,
      popUpAnimationStyle: popUpAnimationStyle,
      requestFocus: requestFocus,
      disabled: disabled,
      reduced: reduced,
      openDuration: openDuration,
      closeDuration: closeDuration,
      openCurve: openCurve,
      closeCurve: closeCurve,
    ),
  );
}

class FluidPopupMenuButton<T> extends StatefulWidget {
  const FluidPopupMenuButton({
    super.key,
    required this.itemBuilder,
    this.initialValue,
    this.onOpened,
    this.onSelected,
    this.onCanceled,
    this.tooltip,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.padding = const EdgeInsets.all(8.0),
    this.menuPadding,
    this.child,
    this.borderRadius,
    this.splashRadius,
    this.icon,
    this.iconSize,
    this.offset = Offset.zero,
    this.enabled = true,
    this.shape,
    this.color,
    this.iconColor,
    this.enableFeedback,
    this.constraints,
    this.position,
    this.clipBehavior = Clip.none,
    this.useRootNavigator = false,
    this.popUpAnimationStyle,
    this.routeSettings,
    this.style,
    this.requestFocus,
  }) : assert(
         !(child != null && icon != null),
         'You can only pass [child] or [icon], not both.',
       );

  final PopupMenuItemBuilder<T> itemBuilder;
  final T? initialValue;
  final VoidCallback? onOpened;
  final PopupMenuItemSelected<T>? onSelected;
  final PopupMenuCanceled? onCanceled;
  final String? tooltip;
  final double? elevation;
  final Color? shadowColor;
  final Color? surfaceTintColor;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? menuPadding;
  final Widget? child;
  final BorderRadius? borderRadius;
  final double? splashRadius;
  final Widget? icon;
  final Offset offset;
  final bool enabled;
  final ShapeBorder? shape;
  final Color? color;
  final Color? iconColor;
  final bool? enableFeedback;
  final double? iconSize;
  final BoxConstraints? constraints;
  final PopupMenuPosition? position;
  final Clip clipBehavior;
  final bool useRootNavigator;
  final AnimationStyle? popUpAnimationStyle;
  final RouteSettings? routeSettings;
  final ButtonStyle? style;
  final bool? requestFocus;

  @override
  FluidPopupMenuButtonState<T> createState() => FluidPopupMenuButtonState<T>();
}

class FluidPopupMenuButtonState<T> extends State<FluidPopupMenuButton<T>> {
  bool _isMenuExpanded = false;
  RelativeRect? _lastPosition;
  late PopupMenuThemeData _popupMenuTheme;
  RenderBox? _cachedButtonRenderBox;
  RenderBox? _cachedOverlayRenderBox;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateCachedObjects();
  }

  void _updateCachedObjects() {
    if (!mounted) return;
    _popupMenuTheme = PopupMenuTheme.of(context);

    final RenderObject? buttonRenderObject = context.findRenderObject();
    if (buttonRenderObject is RenderBox) {
      _cachedButtonRenderBox = buttonRenderObject;
    }
    try {
      final NavigatorState navigator = Navigator.of(
        context,
        rootNavigator: widget.useRootNavigator,
      );
      final RenderObject? overlayRenderObject = navigator.overlay?.context
          .findRenderObject();
      if (overlayRenderObject is RenderBox) {
        _cachedOverlayRenderBox = overlayRenderObject;
      }
    } catch (_) {
      _cachedButtonRenderBox = null;
      _cachedOverlayRenderBox = null;
    }
  }

  RelativeRect _getDefaultPosition(BoxConstraints constraints) {
    return _lastPosition ??
        RelativeRect.fromSize(Rect.zero, constraints.biggest);
  }

  RelativeRect _positionBuilder(BuildContext _, BoxConstraints constraints) {
    if (!mounted) {
      return _getDefaultPosition(constraints);
    }

    final PopupMenuThemeData popupMenuTheme = _popupMenuTheme;
    final RenderBox? button = _cachedButtonRenderBox;
    final RenderBox? overlay = _cachedOverlayRenderBox;

    if (button == null ||
        overlay == null ||
        !button.attached ||
        !overlay.attached) {
      return _getDefaultPosition(constraints);
    }
    final PopupMenuPosition popupMenuPosition =
        widget.position ?? popupMenuTheme.position ?? PopupMenuPosition.over;
    late Offset offset;
    switch (popupMenuPosition) {
      case PopupMenuPosition.over:
        offset = widget.offset;
      case PopupMenuPosition.under:
        offset = Offset(0.0, button.size.height) + widget.offset;
        if (widget.child == null) {
          offset -= Offset(0.0, widget.padding.vertical / 2);
        }
    }
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(offset, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero) + offset,
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    return _lastPosition = position;
  }

  void showButtonMenu() {
    _updateCachedObjects();
    final List<PopupMenuEntry<T>> items = widget.itemBuilder(context);
    if (items.isNotEmpty) {
      widget.onOpened?.call();
      setState(() {
        _isMenuExpanded = true;
      });
      unawaited(
        showFluidMenu<T?>(
          context: context,
          elevation: widget.elevation,
          shadowColor: widget.shadowColor,
          surfaceTintColor: widget.surfaceTintColor,
          items: items,
          initialValue: widget.initialValue,
          positionBuilder: _positionBuilder,
          shape: widget.shape,
          menuPadding: widget.menuPadding,
          color: widget.color,
          constraints: widget.constraints,
          clipBehavior: widget.clipBehavior,
          useRootNavigator: widget.useRootNavigator,
          popUpAnimationStyle: widget.popUpAnimationStyle,
          routeSettings: widget.routeSettings,
          requestFocus: widget.requestFocus,
        ).then<void>((T? newValue) {
          if (!mounted) {
            return;
          }
          setState(() {
            _isMenuExpanded = false;
          });
          if (newValue == null) {
            widget.onCanceled?.call();
            return;
          }
          widget.onSelected?.call(newValue);
        }),
      );
    }
  }

  bool get _canRequestFocus {
    final NavigationMode mode =
        MediaQuery.maybeNavigationModeOf(context) ?? NavigationMode.traditional;
    return switch (mode) {
      NavigationMode.traditional => widget.enabled,
      NavigationMode.directional => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final IconThemeData iconTheme = IconTheme.of(context);
    final PopupMenuThemeData popupMenuTheme = PopupMenuTheme.of(context);
    final bool enableFeedback =
        widget.enableFeedback ?? popupMenuTheme.enableFeedback ?? true;

    assert(debugCheckHasMaterialLocalizations(context));

    if (widget.child != null) {
      final Widget child = Tooltip(
        message:
            widget.tooltip ?? MaterialLocalizations.of(context).showMenuTooltip,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.enabled ? showButtonMenu : null,
          canRequestFocus: _canRequestFocus,
          radius: widget.splashRadius,
          enableFeedback: enableFeedback,
          child: widget.child,
        ),
      );
      final MaterialTapTargetSize tapTargetSize =
          widget.style?.tapTargetSize ?? MaterialTapTargetSize.shrinkWrap;
      final Widget result = tapTargetSize == MaterialTapTargetSize.padded
          ? ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: kMinInteractiveDimension,
                minHeight: kMinInteractiveDimension,
              ),
              child: child,
            )
          : child;
      return Semantics(
        button: true,
        enabled: widget.enabled,
        expanded: _isMenuExpanded,
        child: result,
      );
    }

    return Semantics(
      child: IconButton(
        key: StandardComponentType.moreButton.key,
        icon: Semantics(
          expanded: _isMenuExpanded,
          child: widget.icon ?? Icon(Icons.adaptive.more),
        ),
        padding: widget.padding,
        splashRadius: widget.splashRadius,
        iconSize: widget.iconSize ?? popupMenuTheme.iconSize ?? iconTheme.size,
        color: widget.iconColor ?? popupMenuTheme.iconColor ?? iconTheme.color,
        tooltip:
            widget.tooltip ?? MaterialLocalizations.of(context).showMenuTooltip,
        onPressed: widget.enabled ? showButtonMenu : null,
        enableFeedback: enableFeedback,
        style: widget.style,
      ),
    );
  }
}
