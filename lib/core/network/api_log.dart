import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Debug console lines for server calls. Search the console for "[API]" or "[DEMO]".
/// Only field names are printed, never values: they include passwords, codes and tokens.
void apiLog(String line) {
  if (kDebugMode) debugPrint('[API] $line');
}

/// A feature that still answers from data on the phone, with no request sent.
void demoLog(String what) {
  if (kDebugMode) debugPrint('[DEMO] $what (no API call)');
}

String describeRequest(http.BaseRequest r, Iterable<String> fields) {
  final files = r is http.MultipartRequest ? r.files : const <http.MultipartFile>[];
  return [
    '${r.method} ${r.url.path}',
    if (fields.isNotEmpty) 'fields: ${fields.join(', ')}',
    if (files.isNotEmpty) 'files: ${[for (final f in files) '${f.field} ${(f.length / 1024).ceil()} KB'].join(', ')}',
  ].join(' | ');
}
