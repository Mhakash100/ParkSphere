import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:parksphere_frontend/main.dart';
import 'package:parksphere_frontend/providers/auth_provider.dart';

void main() {
  testWidgets('ParkSphere renders login screen when unauthenticated', (WidgetTester tester) async {
    final auth = AuthProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const ParkSphereApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your workspace'), findsOneWidget);
  });
}
