import 'package:flutter_test/flutter_test.dart';
import 'package:ruangwarga/main.dart';

void main() {
  testWidgets('RuangWarga berhasil ditampilkan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RuangWargaApp());

    expect(find.text('RuangWarga'), findsOneWidget);
    expect(find.text('Layanan Utama'), findsOneWidget);
    expect(find.text('RuangWarga AI'), findsOneWidget);
  });
}