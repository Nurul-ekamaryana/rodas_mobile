import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_rodas/pages/tabs/laporan_tab.dart';

void main() {
  testWidgets('opens a separate report detail page when a report is tapped',
      (tester) async {
    int? deletedReportId;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LaporanTab(
            items: const [
              {
                'id': 42,
                'condition': 'rusak_berat',
                'damage_type': 'Jalan Berlubang',
                'severity': 'berat',
                'description': 'Lubang pada lajur kiri.',
                'latitude': -6.5,
                'longitude': 107.5,
                'verification_status': 'pending',
                'road_segment': {
                  'road_name': 'Jalan Uji',
                  'road_number': 'RUAS-42',
                },
                'assignment': {
                  'status': 'in_progress',
                  'instruction': 'Periksa kondisi jalan.',
                },
              },
            ],
            isLoading: false,
            onRefresh: () async {},
            onDeleteReport: (id) async {
              deletedReportId = id;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.textContaining('#42'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Laporan'), findsOneWidget);
    expect(find.text('Jalan Berlubang'), findsNWidgets(2));
    expect(find.text('Jalan Uji'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Periksa kondisi jalan.'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Periksa kondisi jalan.'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus laporan?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(deletedReportId, 42);
    expect(find.text('Detail Laporan'), findsNothing);
  });
}
