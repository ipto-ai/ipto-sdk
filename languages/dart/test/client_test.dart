import 'dart:convert';
import 'dart:io';

import '../lib/ipto_network.dart';

const fake = r'''#!/usr/bin/env python3
import json, os, sys
args = sys.argv[1:]
if args == ['request', 'fail']:
    sys.stderr.write('failure' * 4096)
    sys.exit(7)
if args == ['request', 'invalid']:
    print('invalid')
else:
    print(json.dumps([os.getenv('IPTO_NETWORK_ENV'), args]))
''';

Future<void> check(Future<Object?> call, List<String> expected) async {
  if (jsonEncode(await call) != jsonEncode(['offline', expected])) {
    throw StateError('Unexpected environment or arguments for $expected');
  }
}

Future<void> rejects<T extends Object>(Future<Object?> call, String text) async {
  try {
    await call;
  } on T catch (error) {
    final message = error.toString();
    if (message.contains(text) && message.length < 1100) return;
    rethrow;
  }
  throw StateError('Expected $T');
}

Future<void> exercise() async {
  const client = Client();
  for (final entry in {
    'me': client.me,
    'profile': client.profile,
    'listings': client.listings,
    'requests': client.requests,
    'responses': client.responses,
    'drives': client.drives,
    'offers': client.offers,
    'orders': client.orders,
    'logout': client.logout,
  }.entries) {
    await check(entry.value(), [entry.key]);
  }
  const file = r'a b; $(echo injected) & "quoted" --confirm';
  await check(client.request(file), ['request', file]);
  await check(client.draft(file), ['draft', file]);
  await check(client.draft(file, confirm: true), ['draft', file, '--confirm']);
  const submit = ['submit', 'id', '--updated-at', 'time'];
  await check(client.submit('id', 'time'), submit);
  await check(client.submit('id', 'time', confirm: true), [...submit, '--confirm']);
  await check(client.respond('id', file), ['respond', 'id', file]);
  await check(client.respond('id', file, confirm: true),
      ['respond', 'id', file, '--confirm']);
  await rejects<ArgumentError>(client.draft('--confirm'), 'leading dash');
  await rejects<ArgumentError>(client.submit('id', '--confirm'), 'leading dash');
  await rejects<ArgumentError>(client.respond('--confirm', file), 'leading dash');
  await rejects<NetworkException>(client.request('fail'), '7: failure');
  await rejects<NetworkException>(client.request('invalid'), 'Invalid JSON');
}

Future<void> main(List<String> args) async {
  // Dart's current environment is immutable, so run the suite in a child
  // with a private PATH containing only the fake and its interpreter.
  if (args.isNotEmpty && args.single == '--child' &&
      Platform.environment['IPTO_NETWORK_ENV'] == 'offline') {
    await exercise();
    return;
  }
  if (Platform.isWindows) throw UnsupportedError('Tests require POSIX');
  final root = await File.fromUri(Platform.script).parent.createTemp('fake-');
  try {
    final python = await Process.run('python3', ['-c', 'import sys; print(sys.executable)']);
    if (python.exitCode != 0) throw StateError('Python 3 required');
    await Link('${root.path}/python3').create((python.stdout as String).trim());
    final binary = await File('${root.path}/ipto-network').writeAsString(fake);
    final chmod = await Process.run('chmod', ['700', binary.path]);
    if (chmod.exitCode != 0) throw StateError('Cannot install fake');
    final result = await Process.run(
      Platform.resolvedExecutable,
      [Platform.script.toFilePath(), '--child'],
      environment: {'PATH': root.path, 'IPTO_NETWORK_ENV': 'offline'},
    );
    if (result.exitCode != 0) throw StateError('${result.stderr}');
    print('Dart offline tests passed');
  } finally {
    await root.delete(recursive: true);
  }
}
