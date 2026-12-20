import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trash_cv/features/detector/waste_detector_page.dart';

void main() {
  testWidgets('shows the image preview and analysis action', (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: WasteDetectorPage()));

    expect(find.text('Pilah Sampah'), findsOneWidget);
    expect(find.text('Foto sampah tampil di sini'), findsOneWidget);
    expect(find.text('Analisis sampah'), findsOneWidget);
  });

  testWidgets('offers camera and gallery as image sources', (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: WasteDetectorPage()));

    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();

    expect(find.text('Ambil foto'), findsOneWidget);
    expect(find.text('Pilih dari galeri'), findsOneWidget);
  });
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(400, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
