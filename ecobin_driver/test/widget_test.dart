import 'package:flutter_test/flutter_test.dart';

import 'package:ecobin_driver/main.dart';

void main() {
  testWidgets('menampilkan panduan konfigurasi Supabase', (tester) async {
    await tester.pumpWidget(const EcoBinApp());

    expect(find.text('Supabase belum dikonfigurasi'), findsOneWidget);
  });
}
