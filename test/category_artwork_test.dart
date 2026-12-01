import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The home category bar shows these pictures; a missing pubspec entry or a
/// renamed file would leave a blank space.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final path in [
    'categories/stay',
    'categories/houseboat',
    'categories/adventure',
    'support/customer_support', // Customer Support page banner
  ]) {
    test('$path artwork is bundled and decodes', () async {
      final data = await rootBundle.load('assets/images/$path.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0));
      expect(frame.image.height, greaterThan(0));
    });
  }
}
