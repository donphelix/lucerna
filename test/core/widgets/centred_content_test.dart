import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/widgets/centred_content.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<EdgeInsets> paddingInWindow(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    EdgeInsets padding = EdgeInsets.zero;
    await tester.pumpWidget(
      CentredContent(
        maximumWidth: 600,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        builder: (context, contentPadding) {
          padding = contentPadding;
          return const SizedBox.expand();
        },
      ),
    );
    return padding;
  }

  testWidgets('shares the spare width between both sides', (tester) async {
    expect(
      await paddingInWindow(tester, const Size(1000, 800)),
      const EdgeInsets.fromLTRB(200, 8, 200, 16),
    );
  });

  testWidgets('keeps the usual padding in a narrow window', (tester) async {
    expect(
      await paddingInWindow(tester, const Size(400, 800)),
      const EdgeInsets.fromLTRB(20, 8, 20, 16),
    );
  });
}
