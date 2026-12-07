enum MotionSpeedMode {
  standard('流畅标准', 1.0),
  fast('轻快 (0.75x)', 0.75),
  gentle('柔和 (1.2x)', 1.2),
  reduced('减弱（仅淡入）', 0.65),
  off('关闭', 0.0);

  final String desc;
  final double scale;

  const MotionSpeedMode(this.desc, this.scale);
}
