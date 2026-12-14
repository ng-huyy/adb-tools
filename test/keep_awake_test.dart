import 'dart:convert';
import 'dart:io';

import '../main.dart' as app;

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Future<void> main() async {
  final calls = <List<String>>[];
  var value = '0';
  var failRead = false;
  var failWrite = false;
  Future<ProcessResult> adb(List<String> arguments) async {
    calls.add(arguments);
    final reading = arguments[4] == 'get';
    if (reading ? failRead : failWrite) {
      return ProcessResult(0, 1, '', 'device offline');
    }
    if (reading) return ProcessResult(0, 0, '$value\r\n', '');
    value = arguments.last;
    return ProcessResult(0, 0, '', '');
  }

  app.appConfig = {
    'stay-awake': true,
    'devices': [
      {'id': 'phone-a', 'stay-awake': true},
    ],
  };
  final originalConfig = jsonEncode(app.appConfig);
  check(
    !await app.keepAwakeEnabled('phone-a', adb: adb),
    'Read device, not JSON',
  );
  check(
    calls.single.join(' ') ==
        '-s phone-a shell settings get global stay_on_while_plugged_in',
    'Read the selected device',
  );
  await app.toggleKeepAwake('phone-a', adb: adb);
  check(value == '7', 'Enable with value 7');
  check(calls.last[1] == 'phone-a', 'Write to the selected device');
  for (final activeValue in ['1', '2', '3', '4', '7']) {
    value = activeValue;
    check(await app.keepAwakeEnabled('phone-a', adb: adb), 'Recognize $value');
    await app.toggleKeepAwake('phone-a', adb: adb);
    check(value == '0', 'Disable with value 0');
  }
  value = 'null';
  check(
    !await app.keepAwakeEnabled('phone-a', adb: adb),
    'Unset means disabled',
  );
  for (final invalidValue in ['garbage', '', '-1']) {
    value = invalidValue;
    final before = calls.length;
    var failed = false;
    try {
      await app.toggleKeepAwake('phone-a', adb: adb);
    } on ProcessException {
      failed = true;
    }
    check(
      failed && calls.length == before + 1,
      'Do not write after invalid read',
    );
  }
  failRead = true;
  final before = calls.length;
  try {
    await app.toggleKeepAwake('phone-a', adb: adb);
    throw StateError('Expected read failure');
  } on ProcessException {
    check(calls.length == before + 1, 'Do not write after read failure');
  }
  failRead = false;
  failWrite = true;
  value = '0';
  try {
    await app.toggleKeepAwake('phone-a', adb: adb);
    throw StateError('Expected write failure');
  } on ProcessException {
    check(value == '0', 'Surface write failure');
  }
  check(jsonEncode(app.appConfig) == originalConfig, 'Never change JSON state');
  stdout.writeln('Keep awake checks passed.');
}
