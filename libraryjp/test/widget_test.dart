import 'package:flutter_test/flutter_test.dart';
import 'package:libraryjp/main.dart';

void main() {
  testWidgets('shows startup error screen when initialization fails', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const BookLibraryApp(initializationError: 'Missing Firebase config'),
    );

    expect(find.text('Firebase could not be initialized.'), findsOneWidget);
    expect(find.text('Missing Firebase config'), findsOneWidget);
  });
}
