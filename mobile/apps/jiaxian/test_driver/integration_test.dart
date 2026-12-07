import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final outDir =
      Platform.environment['AUDIT_OUT_DIR'] ?? 'build/xiaojia_audit';
  await Directory(outDir).create(recursive: true);

  await integrationDriver(
    onScreenshot: (
      String screenshotName,
      List<int> screenshotBytes, [
      Map<String, Object?>? args,
    ]) async {
      final file = File('$outDir/$screenshotName.png');
      await file.writeAsBytes(screenshotBytes);
      stdout.writeln('SCREENSHOT_SAVED: ${file.path} (${screenshotBytes.length} bytes)');
      return true;
    },
  );
}
