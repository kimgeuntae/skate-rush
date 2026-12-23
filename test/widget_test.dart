import 'package:material_ui/material_ui.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:skate_rush/main.dart';

void main() {
  testWidgets('start, pause and resume a run', (tester) async {
    await tester.pumpWidget(const SkateRushApp());
    expect(find.text('START RUN'), findsOneWidget);
    await tester.tap(find.text('START RUN'));
    await tester.pump();
    expect(find.text('START RUN'), findsNothing);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(find.text('PAUSED'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
