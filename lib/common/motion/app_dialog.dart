import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:material_ui/material_ui.dart';

Future<T?> showFluidDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  TraversalEdgeBehavior? traversalEdgeBehavior,
}) {
  final disabled = AppMotion.isDisabled(context);
  final reduced = AppMotion.isReduced(context);
  final transitionDuration = disabled
      ? Duration.zero
      : AppMotion.duration(AppMotion.standard, context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor ?? Colors.black54,
    barrierLabel:
        barrierLabel ??
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    anchorPoint: anchorPoint,
    transitionDuration: transitionDuration,
    pageBuilder: (dialogContext, _, _) {
      Widget child = Builder(builder: builder);
      if (useSafeArea) {
        child = SafeArea(child: child);
      }
      if (traversalEdgeBehavior != null) {
        child = FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: child,
        );
      }
      return child;
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (disabled) {
        return child;
      }
      final isReverse = animation.status == AnimationStatus.reverse;
      final curved = animation.drive(
        CurveTween(
          curve: AppMotion.curve(
            isReverse ? AppMotion.exitCurve : AppMotion.enterCurve,
            dialogContext,
          ),
        ),
      );
      Widget result = FadeTransition(opacity: curved, child: child);
      if (!reduced) {
        result = SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
            child: result,
          ),
        );
      }
      return result;
    },
  );
}

Future<T?> showFluidBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  String? barrierLabel,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  Color? barrierColor,
  bool isScrollControlled = false,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  AnimationStyle? sheetAnimationStyle,
}) {
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    backgroundColor: backgroundColor,
    barrierLabel: barrierLabel,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    barrierColor: barrierColor,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    useSafeArea: useSafeArea,
    routeSettings: routeSettings,
    anchorPoint: anchorPoint,
    sheetAnimationStyle:
        sheetAnimationStyle ??
        (AppMotion.isDisabled(context)
            ? AnimationStyle.noAnimation
            : AppMotion.bottomSheetAnimationStyle),
  );
}
