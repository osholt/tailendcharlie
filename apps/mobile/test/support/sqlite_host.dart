import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Exercise sqflite's real SQL generation and transactions on the host without
// adding a native Flutter plugin dependency. Only the platform channel is a
// stand-in, backed by Python's standard-library in-memory SQLite connection.
Future<void> sqliteHost() async {
  const channel = MethodChannel('com.tekartik.sqflite');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final process = await Process.start('python3', [
    '-u',
    '-c',
    r'''
import json, sqlite3, sys
db = sqlite3.connect(":memory:", isolation_level=None)
for line in sys.stdin:
    method, sql, args = json.loads(line)
    try:
        cur = db.execute(sql, [bytes(v) if isinstance(v, list) else v for v in args])
        result = None
        if method == "query":
            result = {"columns": [c[0] for c in cur.description], "rows": cur.fetchall()}
        elif method == "insert":
            result = cur.lastrowid
        elif method == "update":
            result = cur.rowcount
        print(json.dumps([result, None], default=lambda b: {"blob": list(b)}))
    except Exception as err:
        print(json.dumps([None, str(err)]))
''',
  ]);
  final output = StreamIterator(
    process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
  );
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'openDatabase') return {'id': 1};
    if (call.method == 'closeDatabase') return null;
    final params = call.arguments as Map;
    process.stdin.writeln(
      jsonEncode([call.method, params['sql'], params['arguments'] ?? []]),
    );
    if (!await output.moveNext()) {
      throw StateError(await process.stderr.transform(utf8.decoder).join());
    }
    final result =
        jsonDecode(
              output.current,
              reviver: (_, value) => value is Map && value.containsKey('blob')
                  ? Uint8List.fromList(List<int>.from(value['blob'] as List))
                  : value,
            )
            as List;
    if (result.last != null) {
      throw PlatformException(code: 'sqlite_error', message: result.last);
    }
    return result.first;
  });
  addTearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await process.stdin.close();
    await output.cancel();
    expect(await process.exitCode, 0);
  });
}
