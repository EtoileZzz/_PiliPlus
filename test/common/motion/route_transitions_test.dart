import 'package:PiliPlus/common/motion/app_motion.dart';
import 'package:PiliPlus/common/motion/fluid_popup_menu.dart';
import 'package:PiliPlus/common/motion/motion_speed_mode.dart';
import 'package:PiliPlus/common/motion/motion_widgets.dart';
import 'package:PiliPlus/common/motion/route_transitions.dart';
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({
    required this.onInit,
    required this.onDispose,
    required this.child,
  });

  final VoidCallback onInit;
  final VoidCallback onDispose;
  final Widget child;

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  tearDown(() {
    AppMotion.setSpeedMode(MotionSpeedMode.standard);
  });

  testWidgets(
    'Root parallax route never unmounts during media Hero push and pop',
    (tester) async {
      int rootInits = 0;
      int rootDisposes = 0;
      int videoInits = 0;
      int videoDisposes = 0;

      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          onGenerateRoute: (_) => null,
          onGenerateInitialRoutes: (_) => [
            SemanticGetPageRoute<void>(
              useSemantic: true,
              transitionType: AppRouteTransitionType.parallax,
              settings: const RouteSettings(name: '/'),
              page: () => _LifecycleProbe(
                onInit: () => rootInits++,
                onDispose: () => rootDisposes++,
                child: const Scaffold(
                  body: Align(
                    alignment: Alignment.topLeft,
                    child: FluidCoverHero(
                      tag: 'hero_cover_1',
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                      child: SizedBox(
                        key: ValueKey('card_cover'),
                        width: 160,
                        height: 100,
                        child: ColoredBox(color: Colors.red),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(rootInits, 1);
      expect(rootDisposes, 0);

      navKey.currentState!.push(
        SemanticGetPageRoute<void>(
          useSemantic: true,
          transitionType: AppRouteTransitionType.media,
          settings: const RouteSettings(
            name: '/videoV',
            arguments: {'coverHeroTag': 'hero_cover_1'},
          ),
          page: () => _LifecycleProbe(
            onInit: () => videoInits++,
            onDispose: () => videoDisposes++,
            child: const Scaffold(
              body: Column(
                children: [
                  FluidCoverHero(
                    tag: 'hero_cover_1',
                    child: SizedBox(
                      key: ValueKey('player_cover'),
                      width: 320,
                      height: 180,
                      child: ColoredBox(color: Colors.blue),
                    ),
                  ),
                  Expanded(
                    child: FluidRouteEntrance(
                      child: Text('video_detail_body'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Step through frames across push transition to ensure zero unmount glitches.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 80));
      // During push flight, shuttle uses the already-cached card cover bitmap.
      expect(find.byKey(const ValueKey('card_cover')), findsOneWidget);
      expect(rootInits, 1);
      expect(rootDisposes, 0);
      expect(videoInits, 1);
      expect(videoDisposes, 0);

      await tester.pumpAndSettle();
      expect(find.text('video_detail_body'), findsOneWidget);
      expect(rootInits, 1);
      expect(rootDisposes, 0);

      // Pop back and step through frames.
      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(rootInits, 1);
      expect(rootDisposes, 0);

      await tester.pumpAndSettle();
      expect(rootInits, 1);
      expect(rootDisposes, 0);
      expect(videoDisposes, 1);
    },
  );

  testWidgets(
    'Root parallax route never unmounts during parallax push and pop',
    (tester) async {
      int rootInits = 0;
      int rootDisposes = 0;
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          onGenerateRoute: (_) => null,
          onGenerateInitialRoutes: (_) => [
            SemanticGetPageRoute<void>(
              useSemantic: true,
              transitionType: AppRouteTransitionType.parallax,
              settings: const RouteSettings(name: '/'),
              page: () => _LifecycleProbe(
                onInit: () => rootInits++,
                onDispose: () => rootDisposes++,
                child: const Scaffold(body: Text('home_page')),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      navKey.currentState!.push(
        SemanticGetPageRoute<void>(
          useSemantic: true,
          transitionType: AppRouteTransitionType.parallax,
          settings: const RouteSettings(name: '/sub'),
          page: () => const Scaffold(body: Text('sub_page')),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(rootInits, 1);
      expect(rootDisposes, 0);

      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(rootInits, 1);
      expect(rootDisposes, 0);
    },
  );

  testWidgets('MiniScaffold keeps body mounted when bottom sheet opens and closes', (
    tester,
  ) async {
    int bodyInits = 0;
    int bodyDisposes = 0;
    final scaffoldKey = GlobalKey<MiniScaffoldState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MiniScaffold(
            key: scaffoldKey,
            body: _LifecycleProbe(
              onInit: () => bodyInits++,
              onDispose: () => bodyDisposes++,
              child: const Center(child: Text('mini_body')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(bodyInits, 1);
    expect(bodyDisposes, 0);

    final controller = scaffoldKey.currentState!.showBottomSheet(
      (_) => const SizedBox(height: 140, child: Center(child: Text('mini_sheet'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('mini_sheet'), findsOneWidget);
    expect(bodyInits, 1);
    expect(bodyDisposes, 0);

    controller.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
    expect(find.text('mini_sheet'), findsNothing);
    expect(bodyInits, 1);
    expect(bodyDisposes, 0);
  });

  testWidgets(
    'FluidPopupMenuButton opens from anchor alignment, selects items, and dismisses cleanly',
    (tester) async {
      String? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: FluidPopupMenuButton<String>(
                    key: const ValueKey('menu_top_left'),
                    onSelected: (v) => selected = v,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'opt_a', child: Text('Option A')),
                      PopupMenuItem(value: 'opt_b', child: Text('Option B')),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: FluidPopupMenuButton<String>(
                    key: const ValueKey('menu_bottom_right'),
                    onSelected: (v) => selected = v,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'bot_1', child: Text('Bottom 1')),
                      PopupMenuItem(value: 'bot_2', child: Text('Bottom 2')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Open top-left menu.
      await tester.tap(find.byKey(const ValueKey('menu_top_left')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final topLeftScale = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.text('Option A'),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      expect(topLeftScale.alignment, Alignment.topLeft);

      await tester.pumpAndSettle();
      await tester.tap(find.text('Option B'));
      await tester.pumpAndSettle();
      expect(selected, 'opt_b');

      // Open bottom-right menu -> anchors at bottomRight.
      await tester.tap(find.byKey(const ValueKey('menu_bottom_right')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final bottomRightScale = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.text('Bottom 1'),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      expect(bottomRightScale.alignment, Alignment.bottomRight);

      await tester.pumpAndSettle();
      // Dismiss by tapping outside barrier.
      await tester.tapAt(const Offset(10, 300));
      await tester.pumpAndSettle();
      expect(find.text('Bottom 1'), findsNothing);
    },
  );

  testWidgets('Performance wrappers allocate zero transitions when bypassed/idle', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            FluidStaggerItem(
              index: 12,
              generation: 555,
              maxAnimatedCount: 8,
              child: Text('beyond_limit'),
            ),
            FluidDismissibleWrap(
              isDismissed: false,
              child: Text('not_dismissed'),
            ),
            FluidCardFeedback(
              child: SizedBox(width: 100, height: 60, child: Text('idle_card')),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(FluidStaggerItem),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(FluidDismissibleWrap),
        matching: find.byType(SizeTransition),
      ),
      findsNothing,
    );
    expect(find.text('beyond_limit'), findsOneWidget);
    expect(find.text('not_dismissed'), findsOneWidget);
    expect(find.text('idle_card'), findsOneWidget);

    // Press and release card cleanly without leaking tickers.
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('idle_card')),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pumpAndSettle();
  });
}
