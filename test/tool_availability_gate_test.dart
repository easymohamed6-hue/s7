import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tcord/tool_availability_gate.dart';

void main() {
  testWidgets('keeps a closed tool unavailable until Supabase opens it', (
    tester,
  ) async {
    var isOpen = false;
    var toolKey = '';
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ToolAvailabilityGate(
            toolKey: 'bot_servers',
            toolName: 'تهكير سيرفرات',
            checkStatus: (key) async {
              toolKey = key;
              return isOpen;
            },
            child: TextButton(
              key: const ValueKey<String>('open-tool'),
              onPressed: () => taps++,
              child: const Text('استخدام'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(toolKey, 'bot_servers');
    expect(find.text('الأداة مغلقة مؤقتًا.'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('open-tool')), findsNothing);

    isOpen = true;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('open-tool')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('open-tool')));
    expect(taps, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
