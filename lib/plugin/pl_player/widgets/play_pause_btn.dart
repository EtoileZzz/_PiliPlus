import 'dart:async';

import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:PiliPlus/common/motion/motion_widgets.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

class PlayOrPauseButton extends StatefulWidget {
  final PlPlayerController plPlayerController;

  const PlayOrPauseButton({
    super.key,
    required this.plPlayerController,
  });

  @override
  PlayOrPauseButtonState createState() => PlayOrPauseButtonState();
}

class PlayOrPauseButtonState extends State<PlayOrPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final StreamSubscription<bool> subscription;
  late Player player;
  late bool _isPlaying;

  @override
  void initState() {
    super.initState();
    player = widget.plPlayerController.videoPlayerController!;
    _isPlaying = player.state.playing;
    controller = AnimationController(
      vsync: this,
      value: _isPlaying ? 1 : 0,
      duration: AppMotion.duration(AppMotion.quick),
    );
    subscription = player.stream.playing.listen((playing) {
      if (_isPlaying != playing && mounted) {
        setState(() => _isPlaying = playing);
      }
      if (playing) {
        controller.forward();
      } else {
        controller.reverse();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    controller.duration = AppMotion.duration(AppMotion.quick, context);
  }

  @override
  void dispose() {
    subscription.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = controller.drive(
      CurveTween(curve: AppMotion.curve(AppMotion.fluidCurve, context)),
    );
    return SizedBox(
      width: 42,
      height: 34,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.plPlayerController.onDoubleTapCenter,
        child: Center(
          child: FluidIconPop(
            active: _isPlaying,
            peakScale: 1.15,
            child: AnimatedIcon(
              semanticLabel: _isPlaying ? '暂停' : '播放',
              progress: progress,
              icon: AnimatedIcons.play_pause,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
