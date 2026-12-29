import 'dart:convert';
import 'dart:io';

/// The CLI could not start, failed, or returned invalid JSON.
final class NetworkException implements Exception {
  final String message;
  final int? exitCode;

  const NetworkException(this.message, {this.exitCode});

  @override
  String toString() => 'NetworkException: $message';
}

/// Uses the local session established by `ipto-network login`.
final class Client {
  const Client();

  Future<Object?> me() => _run(['me']);
  Future<Object?> profile() => _run(['profile']);
  Future<Object?> listings() => _run(['listings']);
  Future<Object?> requests() => _run(['requests']);
  Future<Object?> request(String id) async => _run(['request', _value(id)]);
  Future<Object?> responses() => _run(['responses']);
  Future<Object?> drives() => _run(['drives']);
  Future<Object?> offers() => _run(['offers']);
  Future<Object?> orders() => _run(['orders']);

  /// Preview metadata locally, or save a private draft with `confirm: true`.
  Future<Object?> draft(String file, {bool confirm = false}) async =>
      _run(['draft', _value(file)], confirm: confirm);

  /// Supply the exact `updated_at` from [listings]. Defaults to preview.
  Future<Object?> submit(String id, String updatedAt,
          {bool confirm = false}) async =>
      _run(['submit', _value(id), '--updated-at', _value(updatedAt)],
          confirm: confirm);

  /// Preview a response locally, or send it with `confirm: true`.
  Future<Object?> respond(String id, String file, {bool confirm = false}) async =>
      _run(['respond', _value(id), _value(file)], confirm: confirm);

  /// Immediately revoke the shared CLI session.
  Future<Object?> logout() => _run(['logout']);

  static String _value(String input) {
    if (input.isEmpty || input.startsWith('-') || input.contains('\x00')) {
      throw ArgumentError('Expected a nonempty string without NUL or a leading dash');
    }
    return input;
  }

  static Future<Object?> _run(List<String> args, {bool confirm = false}) async {
    final ProcessResult result;
    try {
      result = await Process.run(
        Platform.isWindows ? 'ipto-network.exe' : 'ipto-network',
        [...args, if (confirm) '--confirm'],
        runInShell: false,
        stdoutEncoding: null,
        stderrEncoding: null,
      );
    } on ProcessException {
      throw const NetworkException('Cannot start ipto-network; check PATH');
    }
    if (result.exitCode != 0) {
      final bytes = result.stderr as List<int>;
      final detail = utf8.decode(bytes.take(1024).toList(), allowMalformed: true);
      throw NetworkException(
        'ipto-network exited with ${result.exitCode}: ${detail.trim()}',
        exitCode: result.exitCode,
      );
    }
    try {
      return jsonDecode(utf8.decode(result.stdout as List<int>));
    } on FormatException {
      throw const NetworkException('Invalid JSON from ipto-network');
    }
  }
}
