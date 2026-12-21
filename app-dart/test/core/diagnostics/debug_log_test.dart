import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';

void main() {
  test('escribe el scope y el mensaje en la consola de Flutter', () {
    final messages = <String>[];
    final originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => messages.add(message ?? '');
    addTearDown(() => debugPrint = originalDebugPrint);

    debugLog('identity.flow', 'inicio del flujo');

    expect(messages, ['[identity.flow] inicio del flujo']);
  });
}
