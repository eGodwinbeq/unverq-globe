import 'package:flutter_test/flutter_test.dart';
import 'package:globe/main.dart';
import 'package:globe/screens/auth/login_screen.dart';

void main() {
  testWidgets('Login screen loads test', (WidgetTester tester) async {
    await tester.pumpWidget(const GlobeApp());
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
