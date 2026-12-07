import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:flutter/widgets.dart' show ScrollController;

extension ScrollControllerExt on ScrollController {
  void animToTop() => animTo(0);

  void animTo(
    double offset, {
    Duration? duration,
  }) {
    if (!hasClients) return;
    if ((offset - this.offset).abs() >= position.viewportDimension * 7) {
      jumpTo(offset);
    } else {
      animateTo(
        offset,
        duration: AppMotion.duration(duration ?? AppMotion.medium),
        curve: AppMotion.fluidCurve,
      );
    }
  }

  void jumpToTop() {
    if (!hasClients) return;
    jumpTo(0);
  }
}
