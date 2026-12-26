import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencam/alerts_page.dart';
import 'package:opencam/grid_page.dart';
import 'package:opencam/page_route.dart';
import 'package:opencam/settings_page.dart';

Future<void> pressEscape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('Escape leaves Alerts and Settings before any in-page click', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GridPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Alerts'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertsPage), findsOneWidget);
    await pressEscape(tester);
    expect(find.byType(AlertsPage), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await pressEscape(tester);
    expect(find.byType(SettingsPage), findsNothing);

    await pressEscape(tester);
    expect(find.byType(GridPage), findsOneWidget);
  });

  testWidgets('Escape dismisses the Settings dialog before leaving Settings', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GridPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Which events notify you'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await pressEscape(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);

    await pressEscape(tester);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(GridPage), findsOneWidget);
  });

  testWidgets('Escape dismisses a popup before leaving its page', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Scaffold()),
    );
    navigator.currentState!.push(
      openCamPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Page')),
          body: PopupMenuButton<int>(
            tooltip: 'Options',
            itemBuilder: (_) => [
              const PopupMenuItem(value: 1, child: Text('Option')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Option'), findsOneWidget);

    await pressEscape(tester);
    expect(find.text('Option'), findsNothing);
    expect(find.text('Page'), findsOneWidget);

    await pressEscape(tester);
    expect(find.text('Page'), findsNothing);
  });

  testWidgets('Holding Escape pops only one pushed page', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Scaffold()),
    );
    for (final title in ['First page', 'Second page']) {
      navigator.currentState!.push(
        openCamPageRoute<void>(
          builder: (_) => Scaffold(appBar: AppBar(title: Text(title))),
        ),
      );
      await tester.pumpAndSettle();
    }

    const escape = LogicalKeyboardKey.escape;
    await tester.sendKeyDownEvent(escape);
    await tester.pumpAndSettle();
    expect(find.text('Second page'), findsNothing);
    expect(find.text('First page'), findsOneWidget);

    await tester.sendKeyRepeatEvent(escape);
    await tester.pumpAndSettle();
    expect(find.text('First page'), findsOneWidget);

    await tester.sendKeyUpEvent(escape);
    await pressEscape(tester);
    expect(find.text('First page'), findsNothing);
  });
}
