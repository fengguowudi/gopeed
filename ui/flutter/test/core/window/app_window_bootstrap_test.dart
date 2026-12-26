import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:gopeed/api/model/downloader_config.dart';
import 'package:gopeed/core/window/app_window_bootstrap.dart';
import 'package:gopeed/core/window/app_window_payload.dart';
import 'package:gopeed/core/window/app_window_bounds.dart';
import 'package:gopeed/core/window/app_window_platform.dart';

import '../../support/fake_window.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeWindow window;
  late List<String> calls;
  setUp(() {
    window = FakeWindow.install();
    calls = window.calls;
  });

  void expectPlatformShadow(TargetPlatform platform) {
    expect(window.hasShadow, platform != TargetPlatform.linux);
    expect(calls.contains('frameless=true'), platform != TargetPlatform.macOS);
  }

  test('missing host handle cannot bind an unrelated focused window', () async {
    const host = MethodChannel('gopeed/window_host');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(host, (call) async {
      expect(call.method, 'getHandle');
      expect(call.arguments, isNull);
      return 0;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(host, null));
    await expectLater(windowForCurrentEngine(), throwsStateError);
  }, skip: kIsWeb);

  test('left-hand monitor uses logical work area, including a negative origin', () {
    final previous = displayWorkAreas;
    addTearDown(() => displayWorkAreas = previous);
    displayWorkAreas = () => const [Rect.fromLTRB(0, 0, 1600, 1000), Rect.fromLTRB(-1280, -160, 0, 680)];
    final result = fitWindowHeight(const Rect.fromLTWH(-380, 500, 500, 200), preferredHeight: 460, minimumHeight: 280);
    expect(result, const Rect.fromLTWH(-380, 400, 500, 280));
  });

  testWidgets('hidden Windows startup does not restore maximized state', (tester) async {
    final saved = WindowStateConfig(isMaximized: true, width: 1200, height: 800);
    await AppWindowBootstrap.setupMainWindow(hidden: true);
    await tester.pump();
    calls.clear();

    AppWindowBootstrap.restoreMainWindowState(saved, hidden: true);

    expect(calls, containsAllInOrder(['setBounds', 'center']));
    expect(window.frame.size, const Size(1200, 800));
    expect(calls.where((method) => ['maximize', 'show', 'focus'].contains(method)), isEmpty);
    expect(saved.isMaximized, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('normal Windows startup restores maximized state', (tester) async {
    AppWindowBootstrap.restoreMainWindowState(WindowStateConfig(isMaximized: true), hidden: false);

    expect(calls, contains('maximize'));
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets(
    'a hidden start maximizes the window when it is first shown',
    (tester) async {
      AppWindowBootstrap.maximizeOnFirstShow(WindowStateConfig(isMaximized: true));
      window.focus();
      expect(calls, isNot(contains('maximize')));
      AppWindowBootstrap.showMainWindow();
      AppWindowBootstrap.showMainWindow();
      expect(calls.where((method) => method == 'maximize'), hasLength(1));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets('Windows exits through the main HWND before stopping the message loop', (tester) async {
    await AppWindowBootstrap.exitApplication();
    expect(calls, ['close']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a failed startup shows the main window', (tester) async {
    await AppWindowBootstrap.setupMainWindow();
    await tester.pump();
    calls.clear();

    AppWindowBootstrap.showMainWindow();

    expect(calls, containsAllInOrder(['show', 'focus']));
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  for (final platform in [TargetPlatform.linux, TargetPlatform.windows, TargetPlatform.macOS]) {
    for (final subWindow in [false, true]) {
      testWidgets(
        '${platform.name} ${subWindow ? 'child' : 'main'} window setup with supported shadow behavior',
        (tester) async {
          if (subWindow) {
            await AppWindowBootstrap.setupSubWindow(AppWindowType.createTask, localeConfig: 'en');
          } else {
            await AppWindowBootstrap.setupMainWindow();
          }
          await tester.pumpWidget(const SizedBox());
          if (subWindow && platform == TargetPlatform.windows) {
            await tester.pump(const Duration(milliseconds: 180));
          }

          expectPlatformShadow(platform);
          // The Windows and macOS main window waits for the startup setting.
          expect(
            calls,
            subWindow || platform == TargetPlatform.linux
                ? containsAllInOrder(['show', 'focus'])
                : isNot(contains('show')),
          );
        },
        variant: TargetPlatformVariant.only(platform),
      );
    }

    testWidgets('${platform.name} hidden main window stays hidden', (tester) async {
      await AppWindowBootstrap.setupMainWindow(hidden: true);
      await tester.pump();

      expectPlatformShadow(platform);
      expect(calls.where((call) => call == 'show' || call == 'focus'), isEmpty);
    }, variant: TargetPlatformVariant.only(platform));
  }
}
