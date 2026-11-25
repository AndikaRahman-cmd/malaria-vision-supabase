import 'package:flutter_test/flutter_test.dart';
import 'package:malaria_vision_lab/screens/setup_required_screen.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Layar setup tampil bila Supabase belum dikonfigurasi', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SetupRequiredScreen()));
    expect(find.text('Supabase belum dikonfigurasi'), findsOneWidget);
  });
}
