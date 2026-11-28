import 'package:flutter_test/flutter_test.dart';

import 'package:field_book/main.dart';

void main() {
  testWidgets('מסך הקלט נפתח עם נקודה 1', (tester) async {
    await tester.pumpWidget(const FieldBookApp());
    expect(find.text('פנקס שדה'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });
}
