import 'package:beyblade_stats/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BeybladeStatsApp renders navigation shell with Stadium first',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: BeybladeStatsApp(),
      ),
    );

    expect(find.text('Estadio Beyblade'), findsOneWidget);
    expect(find.text('Estadio'), findsOneWidget);
    expect(find.text('Garaje'), findsOneWidget);
    expect(find.text('Comparar'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
  });
}
