
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_vision/main.dart';

void main() {
  testWidgets('PetVision app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PetVisionApp());

    // Verify that the PetVision app starts.
    expect(find.byType(PetVisionApp), findsOneWidget);
  });
}
