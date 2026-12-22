// Renders the in-app AppLogo into the Android launcher icons and the native
// launch-screen logo. Run with: flutter test tool/generate_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/ui/shared/logo.dart';

const String _res = 'android/app/src/main/res';

void main() {
  testWidgets('generate launcher icons and splash logo', (tester) async {
    Future<void> render({
      required String path,
      required int pixels,
      required Widget child,
    }) async {
      const box = 256.0;
      tester.view.physicalSize = const Size(256, 256);
      tester.view.devicePixelRatio = 1.0;
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(width: box, height: box, child: child),
            ),
          ),
        ),
      );
      await tester.pump();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: pixels / box);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File(path)..createSync(recursive: true);
        file.writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    // Legacy launcher icon: rounded white tile with the cloud + sun logo.
    const legacy = {
      'mipmap-mdpi': 48,
      'mipmap-hdpi': 72,
      'mipmap-xhdpi': 96,
      'mipmap-xxhdpi': 144,
      'mipmap-xxxhdpi': 192,
    };
    for (final entry in legacy.entries) {
      await render(
        path: '$_res/${entry.key}/ic_launcher.png',
        pixels: entry.value,
        child: const Center(child: AppLogo(size: 214, showTile: true)),
      );
    }

    // Adaptive foreground (108dp canvas, logo inside the 66dp safe zone).
    const foreground = {
      'mipmap-mdpi': 108,
      'mipmap-hdpi': 162,
      'mipmap-xhdpi': 216,
      'mipmap-xxhdpi': 324,
      'mipmap-xxxhdpi': 432,
    };
    for (final entry in foreground.entries) {
      await render(
        path: '$_res/${entry.key}/ic_launcher_foreground.png',
        pixels: entry.value,
        child: const Center(child: AppLogo(size: 138)),
      );
    }

    // Native launch screen logo (180dp in drawable-nodpi).
    await render(
      path: '$_res/drawable-nodpi/splash_logo.png',
      pixels: 180,
      child: const Center(child: AppLogo(size: 180, showTile: true)),
    );

    tester.view.reset();
  });
}
