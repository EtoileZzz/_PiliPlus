import 'package:PiliPlus/common/motion/app_dialog.dart';
import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:PiliPlus/common/motion/motion_speed_mode.dart';
import 'package:PiliPlus/common/motion/motion_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() {
    AppMotion.setSpeedMode(MotionSpeedMode.standard);
  });

  testWidgets('FluidAnimatedSwitcher swaps children and settles cleanly', (
    tester,
  ) async {
    Widget buildApp(int count) => MaterialApp(
      home: FluidAnimatedSwitcher(
        enableScale: true,
        slideOffset: const Offset(0.05, 0),
        child: Text('item_$count', key: ValueKey(count)),
      ),
    );

    await tester.pumpWidget(buildApp(1));
    expect(find.text('item_1'), findsOneWidget);

    await tester.pumpWidget(buildApp(2));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('item_2'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('item_2'), findsOneWidget);
    expect(find.text('item_1'), findsNothing);
  });

  testWidgets('FluidFadeIn animates and settles cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FluidFadeIn(
          beginOffset: Offset(0, 0.04),
          child: Text('fade_target'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('fade_target'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('fade_target'), findsOneWidget);
  });

  testWidgets('SliverFluidFadeIn transitions inside CustomScrollView', (
    tester,
  ) async {
    Widget buildScroll(Object stateKey, String label) => MaterialApp(
      home: CustomScrollView(
        slivers: [
          SliverFluidFadeIn(
            stateKey: stateKey,
            animateOnInit: true,
            sliver: SliverToBoxAdapter(child: Text(label)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(buildScroll(const ValueKey('s1'), 'first_state'));
    await tester.pumpAndSettle();
    expect(find.text('first_state'), findsOneWidget);

    await tester.pumpWidget(buildScroll(const ValueKey('s2'), 'second_state'));
    await tester.pumpAndSettle();
    expect(find.text('second_state'), findsOneWidget);
  });

  testWidgets('FluidStaggerItem plays staggered entrance once per generation', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            FluidStaggerItem(
              index: 0,
              generation: 101,
              child: Text('row_0'),
            ),
            FluidStaggerItem(
              index: 1,
              generation: 101,
              child: Text('row_1'),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text('row_0'), findsOneWidget);
    expect(find.text('row_1'), findsOneWidget);
  });

  testWidgets(
    'FluidDismissibleWrap fires onDismissed in both standard and off modes',
    (tester) async {
      bool dismissedStandard = false;
      await tester.pumpWidget(
        MaterialApp(
          home: FluidDismissibleWrap(
            isDismissed: false,
            onDismissed: () => dismissedStandard = true,
            child: const SizedBox(height: 40, child: Text('card_a')),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: FluidDismissibleWrap(
            isDismissed: true,
            onDismissed: () => dismissedStandard = true,
            child: const SizedBox(height: 40, child: Text('card_a')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(dismissedStandard, isTrue);

      AppMotion.setSpeedMode(MotionSpeedMode.off);
      bool dismissedOff = false;
      await tester.pumpWidget(
        MaterialApp(
          home: FluidDismissibleWrap(
            isDismissed: false,
            onDismissed: () => dismissedOff = true,
            child: const SizedBox(height: 40, child: Text('card_b')),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: FluidDismissibleWrap(
            isDismissed: true,
            onDismissed: () => dismissedOff = true,
            child: const SizedBox(height: 40, child: Text('card_b')),
          ),
        ),
      );
      await tester.pump();
      expect(dismissedOff, isTrue);
    },
  );

  testWidgets('FluidHudVisibility toggles visibility and pointer ignoring', (
    tester,
  ) async {
    int taps = 0;
    Widget buildHud(bool visible) => MaterialApp(
      home: FluidHudVisibility(
        visible: visible,
        child: GestureDetector(
          onTap: () => taps++,
          child: const Text('hud_btn'),
        ),
      ),
    );

    await tester.pumpWidget(buildHud(false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('hud_btn'), warnIfMissed: false);
    expect(taps, 0);

    await tester.pumpWidget(buildHud(true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('hud_btn'));
    expect(taps, 1);
  });

  testWidgets(
    'FluidIndexedStack keeps non-active tabs non-interactive and clears exiting tab',
    (tester) async {
      int tab0Taps = 0;
      int tab1Taps = 0;

      Widget buildStack(int index) => MaterialApp(
        home: SizedBox(
          width: 300,
          height: 300,
          child: FluidIndexedStack(
            index: index,
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => tab0Taps++,
                    child: const Center(child: Text('tab_0')),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => tab1Taps++,
                    child: const Center(child: Text('tab_1')),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(buildStack(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('tab_0'));
      expect(tab0Taps, 1);

      await tester.pumpWidget(buildStack(1));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.text('tab_0'), warnIfMissed: false);
      expect(tab0Taps, 1);
      expect(tab1Taps, 0);

      await tester.pumpAndSettle();
      await tester.tap(find.text('tab_1'));
      expect(tab1Taps, 1);
    },
  );

  testWidgets('showFluidDialog opens and dismisses without leaking animations', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showFluidDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(
                  title: Text('fluid_dialog_title'),
                ),
              );
            },
            child: const Text('open_dialog'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open_dialog'));
    await tester.pumpAndSettle();
    expect(find.text('fluid_dialog_title'), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('fluid_dialog_title'), findsNothing);
  });
}
