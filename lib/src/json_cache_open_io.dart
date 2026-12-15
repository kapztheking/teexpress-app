import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'json_cache.dart';

Future<JsonCache> openJsonCache() async {
  final support = await getApplicationSupportDirectory();
  final folder = Directory('${support.path}/catalog');
  await folder.create(recursive: true);
  return FileJsonCache(folder);
}

class FileJsonCache implements JsonCache {
  FileJsonCache(this.directory);

  final Directory directory;

  File _file(String key) {
    final safe = base64Url.encode(utf8.encode(key)).replaceAll('=', '');
    return File('${directory.path}/$safe.json');
  }

  @override
  Future<String?> read(String key) async {
    final file = _file(key);
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  @override
  Future<void> write(String key, String value) async {
    await _file(key).writeAsString(value);
  }
}
