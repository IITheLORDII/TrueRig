import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copies [text] and tells the user; says what to do when it fails.
Future<void> copyText(
  BuildContext context,
  String text, {
  required String done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    await Clipboard.setData(ClipboardData(text: text));
    message = done;
  } on PlatformException catch (e) {
    debugPrint('Copy failed: ${e.message}');
    message = 'Kopyalanamadı. Ekran görüntüsü alabilirsin.';
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
