import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tcord/startup_gate.dart';
import 'package:tcord/supabase_status_service.dart';

void main() {
  testWidgets('shows the support screen when Supabase marks the app closed', (
    tester,
  ) async {
    Uri? openedUri;
    await tester.pumpWidget(
      MaterialApp(
        home: StartupGate(
          homeBuilder: (_) => const Text('normal app'),
          checkStatus: () async => false,
          openSupportLink: (uri) async {
            openedUri = uri;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حدث خطأ'), findsOneWidget);
    expect(find.text('يرجى التواصل مع الدعم الفني.'), findsOneWidget);
    expect(find.text('normal app'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('support-discord-button')));
    expect(openedUri.toString(), 'https://discord.gg/KHWHQqR4cQ');
  });

  testWidgets('opens the normal app when Supabase status is open', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StartupGate(
          homeBuilder: (_) => const Text('normal app'),
          checkStatus: () async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('normal app'), findsOneWidget);
    expect(find.text('حدث خطأ'), findsNothing);
  });

  testWidgets('rechecks status while the app remains open', (tester) async {
    var isOpen = true;
    var checks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StartupGate(
          homeBuilder: (_) => const Text('normal app'),
          checkStatus: () async {
            checks++;
            return isOpen;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(checks, 1);
    expect(find.text('normal app'), findsOneWidget);

    isOpen = false;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();

    expect(checks, 2);
    expect(find.text('حدث خطأ'), findsOneWidget);
    expect(find.text('normal app'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('shows retry after a status error and opens when retried', (
    tester,
  ) async {
    var checks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StartupGate(
          homeBuilder: (_) => const Text('normal app'),
          checkStatus: () async {
            checks++;
            if (checks == 1) {
              throw const SupabaseStatusException('unavailable');
            }
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('تعذر التحقق من حالة التطبيق. حاول مجددًا.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('retry-status-button')));
    await tester.pumpAndSettle();

    expect(checks, 2);
    expect(find.text('normal app'), findsOneWidget);
  });
}
