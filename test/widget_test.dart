import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newchisan_frontend/main.dart';

void main() {
  testWidgets('NewchisanApp renders schedule home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    expect(find.text('뉴치산'), findsOneWidget);
    expect(find.text('다가오는 일정'), findsOneWidget);
  });
}
