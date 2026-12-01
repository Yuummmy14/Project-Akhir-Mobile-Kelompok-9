import 'package:flutter_test/flutter_test.dart';

import 'package:unhaspace/main.dart';

void main() {
  testWidgets('UnhaspaceApp renders foundation screen', (tester) async {
    await tester.pumpWidget(const UnhaspaceApp());

    expect(find.text('UNHASPACE'), findsOneWidget);
    expect(find.text('Fondasi UNHASPACE Siap'), findsOneWidget);
  });
}
