import 'dart:math' as math;

import 'package:PiliPlus/common/motion/motion_speed_mode.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static MotionSpeedMode speedMode = MotionSpeedMode.standard;

  // Base duration ladder
  static const Duration instant = Duration(milliseconds: 110);
  static const Duration quick = Duration(milliseconds: 190);
  static const Duration standard = Duration(milliseconds: 280);
  static const Duration medium = Duration(milliseconds: 340);
  static const Duration slow = Duration(milliseconds: 420);

  // Apple / fluid nonlinear curves (zero Curves.linear for UI transitions)
  static const Curve fluidCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve enterCurve = Cubic(0.16, 1.0, 0.3, 1.0);
  static const Curve exitCurve = Cubic(0.32, 0.0, 0.67, 0.0);
  static const Curve standardCurve = Cubic(0.25, 0.1, 0.25, 1.0);
  static const Curve expandCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve collapseCurve = Cubic(0.30, 0.0, 0.20, 1.0);

  // Critically damped springs (dampingRatio = 1.0 -> zero overshoot)
  static final SpringDescription fluidSpring = SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 320.0,
    ratio: 1.0,
  );
  static final SpringDescription snappySpring =
      SpringDescription.withDampingRatio(
        mass: 1.0,
        stiffness: 460.0,
        ratio: 1.0,
      );
  static final SpringDescription sheetSpring = SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 360.0,
    ratio: 1.0,
  );
  static final SpringDescription fullscreenSpring =
      SpringDescription.withDampingRatio(
        mass: 1.0,
        stiffness: 300.0,
        ratio: 1.0,
      );

  static bool isDisabled([BuildContext? context]) {
    return speedMode == MotionSpeedMode.off;
  }

  static bool isSystemReduced(BuildContext? context) {
    if (context == null) return false;
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  static bool isReduced([BuildContext? context]) {
    return speedMode == MotionSpeedMode.reduced ||
        speedMode == MotionSpeedMode.off ||
        isSystemReduced(context);
  }

  static Duration duration(Duration base, [BuildContext? context]) {
    if (speedMode == MotionSpeedMode.off || base <= Duration.zero) {
      return Duration.zero;
    }
    if (isSystemReduced(context)) {
      final halfUs = (base.inMicroseconds * 0.5).round();
      return Duration(microseconds: math.min(halfUs, 160000));
    }
    final scaledUs = (base.inMicroseconds * speedMode.scale).round();
    return Duration(microseconds: math.max(1000, scaledUs));
  }

  static Curve curve(Curve base, [BuildContext? context]) {
    return isReduced(context) ? standardCurve : base;
  }

  static AnimationStyle get expansionAnimationStyle => isDisabled()
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          curve: isReduced() ? standardCurve : expandCurve,
          reverseCurve: isReduced() ? standardCurve : collapseCurve,
          duration: duration(standard),
          reverseDuration: duration(quick),
        );

  static AnimationStyle get bottomSheetAnimationStyle => isDisabled()
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          curve: isReduced() ? standardCurve : fluidCurve,
          reverseCurve: isReduced() ? standardCurve : exitCurve,
          duration: duration(medium),
          reverseDuration: duration(quick),
        );

  static AnimationStyle get popupMenuAnimationStyle => isDisabled()
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          curve: isReduced() ? standardCurve : expandCurve,
          reverseCurve: isReduced() ? standardCurve : collapseCurve,
          duration: duration(const Duration(milliseconds: 240)),
          reverseDuration: duration(const Duration(milliseconds: 170)),
        );

  static void setSpeedMode(MotionSpeedMode mode) {
    speedMode = mode;
    syncSmartDialogConfig();
  }

  static void syncSmartDialogConfig() {
    final useAnim = speedMode != MotionSpeedMode.off;
    final toastDuration = useAnim ? duration(quick) : Duration.zero;
    final dialogDuration = useAnim ? duration(standard) : Duration.zero;
    final reduced = isReduced();

    SmartDialog.config
      ..toast = SmartConfigToast(
        displayType: SmartToastType.onlyRefresh,
        animationType: SmartAnimationType.fade,
        animationTime: toastDuration,
        useAnimation: useAnim,
      )
      ..loading = SmartConfigLoading(
        animationType: SmartAnimationType.fade,
        animationTime: toastDuration,
        useAnimation: useAnim,
      )
      ..notify = SmartConfigNotify(
        animationType: SmartAnimationType.fade,
        animationTime: toastDuration,
        useAnimation: useAnim,
      )
      ..custom = SmartConfigCustom(
        animationType: reduced
            ? SmartAnimationType.fade
            : SmartAnimationType.centerScale_otherSlide,
        animationTime: dialogDuration,
        useAnimation: useAnim,
      );
  }
}
