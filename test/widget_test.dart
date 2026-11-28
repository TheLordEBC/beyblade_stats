import 'package:beyblade_stats/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BeybladeStatsApp renders navigation shell smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: BeybladeStatsApp(),
      ),
    );

    expect(find.text('Garaje Beyblade X'), findsOneWidget);
    expect(find.text('Garaje'), findsOneWidget);
    expect(find.text('Estadio'), findsOneWidget);
    expect(find.text('Comparar'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
  });
}
