import 'package:flutter_test/flutter_test.dart';
import 'package:factorchi/main.dart';

void main() {
  testWidgets('Factorchi dashboard loads in Persian', (tester) async {
    await tester.pumpWidget(const FactorchiApp());
    await tester.pumpAndSettle();
    expect(find.text('فاکتورچی'), findsOneWidget);
    expect(find.text('خلاصه کسب‌وکار'), findsOneWidget);
  });
}
