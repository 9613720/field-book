import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:field_book/main.dart';

void main() {
  testWidgets('מסך הקלט נפתח עם נקודה 1', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FieldBookApp());
    await tester.pumpAndSettle();
    expect(find.text('פנקס שדה'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });
}
