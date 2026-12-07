import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:PiliPlus/common/motion/motion_speed_mode.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() {
    AppMotion.setSpeedMode(MotionSpeedMode.standard);
  });

  test('MotionSpeedMode scales and flags behave as specified', () {
    expect(MotionSpeedMode.standard.scale, 1.0);
    expect(MotionSpeedMode.fast.scale, lessThan(1.0));
    expect(MotionSpeedMode.gentle.scale, greaterThan(1.0));
    expect(MotionSpeedMode.reduced.scale, lessThan(1.0));
    expect(MotionSpeedMode.off.scale, 0.0);
    expect(MotionSpeedMode.values, hasLength(5));
  });

  test('AppMotion scales durations by MotionSpeedMode', () {
    AppMotion.setSpeedMode(MotionSpeedMode.standard);
    expect(
      AppMotion.duration(const Duration(milliseconds: 200)),
      const Duration(milliseconds: 200),
    );

    AppMotion.setSpeedMode(MotionSpeedMode.fast);
    expect(
      AppMotion.duration(const Duration(milliseconds: 200)),
      const Duration(milliseconds: 150),
    );

    AppMotion.setSpeedMode(MotionSpeedMode.gentle);
    expect(
      AppMotion.duration(const Duration(milliseconds: 200)),
      const Duration(milliseconds: 240),
    );

    AppMotion.setSpeedMode(MotionSpeedMode.reduced);
    expect(
      AppMotion.duration(const Duration(milliseconds: 200)),
      const Duration(milliseconds: 130),
    );

    AppMotion.setSpeedMode(MotionSpeedMode.off);
    expect(
      AppMotion.duration(const Duration(milliseconds: 200)),
      Duration.zero,
    );
  });

  testWidgets(
    'AppMotion respects MediaQuery.disableAnimations alongside MotionSpeedMode',
    (tester) async {
      AppMotion.setSpeedMode(MotionSpeedMode.standard);
      late bool systemReduced;
      late bool reducedStandard;
      late Duration scaledWhenDisabledByOS;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              systemReduced = AppMotion.isSystemReduced(context);
              reducedStandard = AppMotion.isReduced(context);
              scaledWhenDisabledByOS = AppMotion.duration(
                const Duration(milliseconds: 300),
                context,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(systemReduced, isTrue);
      expect(reducedStandard, isTrue);
      expect(scaledWhenDisabledByOS, const Duration(milliseconds: 150));

      AppMotion.setSpeedMode(MotionSpeedMode.reduced);
      late bool reducedByMode;
      late bool disabledByMode;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: Builder(
            builder: (context) {
              reducedByMode = AppMotion.isReduced(context);
              disabledByMode = AppMotion.isDisabled(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(reducedByMode, isTrue);
      expect(disabledByMode, isFalse);

      AppMotion.setSpeedMode(MotionSpeedMode.off);
      expect(AppMotion.isDisabled(), isTrue);
      expect(AppMotion.isReduced(), isTrue);
    },
  );

  test('AppMotion curves are strictly nonlinear when active', () {
    AppMotion.setSpeedMode(MotionSpeedMode.standard);
    for (final curve in [
      AppMotion.fluidCurve,
      AppMotion.enterCurve,
      AppMotion.exitCurve,
      AppMotion.standardCurve,
      AppMotion.expandCurve,
      AppMotion.collapseCurve,
    ]) {
      final at25 = curve.transform(0.25);
      final at50 = curve.transform(0.5);
      final at75 = curve.transform(0.75);
      expect(
        (at25 - 0.25).abs() + (at50 - 0.5).abs() + (at75 - 0.75).abs(),
        greaterThan(0.05),
      );
      expect(curve.transform(0.0), closeTo(0.0, 1e-6));
      expect(curve.transform(1.0), closeTo(1.0, 1e-6));
    }
  });

  test('AppMotion springs are critically damped without overshoot', () {
    for (final spring in [
      AppMotion.fluidSpring,
      AppMotion.snappySpring,
      AppMotion.sheetSpring,
      AppMotion.fullscreenSpring,
    ]) {
      final sim = SpringSimulation(spring, 0.0, 1.0, 0.0);
      for (int i = 0; i <= 40; i++) {
        final t = i * 0.025;
        final x = sim.x(t);
        expect(x, lessThanOrEqualTo(1.0005));
        expect(x, greaterThanOrEqualTo(0.0));
      }
      expect(sim.x(1.0), closeTo(1.0, 0.01));
    }
  });
}
