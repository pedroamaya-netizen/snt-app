import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/idle_warning_sheet.dart';

void main() {
  testWidgets('fits 320 px at 160 % with the error showing', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.6,
          maxScaleFactor: 1.6,
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showIdleWarningSheet(
                context,
                remaining: () => const Duration(seconds: 95),
                stillWarning: () => true,
                changes: ChangeNotifier(),
                onStay: () async => false,
                onLeave: () {},
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1:35'), findsOneWidget);
    await tester.tap(find.byKey(IdleWarningSheet.stayKey));
    await tester.pumpAndSettle();
    expect(find.text(IdleWarningSheet.stayFailedMessage), findsOneWidget);

    final leave = find.byKey(IdleWarningSheet.leaveKey);
    await tester.ensureVisible(leave);
    await tester.pumpAndSettle();
    expect(leave.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
