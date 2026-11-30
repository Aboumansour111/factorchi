import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:factorchi/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Factorchi dashboard loads in Persian', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FactorchiApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('فاکتورچی'), findsOneWidget);
    expect(find.text('خلاصه کسب‌وکار'), findsOneWidget);
  });
}
