import 'dart:convert';
import 'dart:io';

import 'package:saran_portfolio/features/assistant/data/assistant_catalog.dart';

void main(List<String> args) {
  final file = File('worker/src/catalog.json');
  final generated =
      '${const JsonEncoder.withIndent('  ').convert(exportAssistantCatalog())}\n';
  if (args.contains('--check')) {
    if (!file.existsSync() ||
        file.readAsStringSync().replaceAll('\r\n', '\n') != generated) {
      stderr.writeln(
        'Assistant catalog is stale. Run dart run tool/export_assistant_catalog.dart.',
      );
      exitCode = 1;
    }
    return;
  }
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(generated);
}
