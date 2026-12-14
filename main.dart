import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'lang.dart';
import 'wifi.dart';

Map<String, dynamic> appConfig = {};
final Map<String, Future<int>> extraScrcpySessions = {};
File get configFile => File.fromUri(Platform.script.resolve('config.json'));

String deviceLabel(String id) {
  final devices = appConfig['devices'];
  if (devices is List) {
    for (final entry in devices) {
      if (entry is Map && entry['id'] == id) {
        final name = entry['name'];
        if (name is String && name.trim().isNotEmpty) return '$name | $id';
      }
    }
  }
  return id;
}

void updateDeviceConfig(
  String id,
  Map<String, dynamic> changes, {
  File? destination,
}) {
  final file = destination ?? configFile;
  final latest = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final entries = latest['devices'];
  if (entries != null && entries is! List) {
    throw FormatException(tr('devicesArray'));
  }
  final devices = List<dynamic>.from(entries as List? ?? []);
  final index = devices.indexWhere(
    (entry) => entry is Map && entry['id'] == id,
  );
  final device = <String, dynamic>{
    if (index >= 0) ...Map<String, dynamic>.from(devices[index] as Map),
    'id': id,
    ...changes,
  };
  device.removeWhere((key, value) => value == null);
  if (index >= 0) {
    devices[index] = device;
  } else {
    devices.add(device);
  }
  latest['devices'] = devices;
  file.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(latest)}\n',
    flush: true,
  );
  appConfig = latest;
}

void saveDeviceName(String id, String name, {File? destination}) {
  updateDeviceConfig(id, {
    'name': name.trim().isEmpty ? null : name.trim(),
  }, destination: destination);
}

Future<bool> keepAwakeEnabled(String id, {AdbRunner adb = runAdb}) async {
  final arguments = [
    '-s',
    id,
    'shell',
    'settings',
    'get',
    'global',
    'stay_on_while_plugged_in',
  ];
  final result = await adb(arguments);
  if (result.exitCode != 0) {
    throw ProcessException(
      'adb',
      arguments,
      '${tr('adbFailed', [result.exitCode])} ${result.stderr}',
    );
  }
  final value = result.stdout.toString().trim();
  if (value == 'null') return false;
  final setting = int.tryParse(value);
  if (setting == null || setting < 0) {
    throw ProcessException('adb', arguments, tr('invalidAwakeState', [value]));
  }
  return setting != 0;
}

Future<void> applyKeepAwake(
  String id,
  bool enabled, {
  AdbRunner adb = runAdb,
}) async {
  final arguments = [
    '-s',
    id,
    'shell',
    'settings',
    'put',
    'global',
    'stay_on_while_plugged_in',
    enabled ? '7' : '0',
  ];
  final result = await adb(arguments);
  if (result.exitCode != 0) {
    throw ProcessException(
      'adb',
      arguments,
      '${tr('adbFailed', [result.exitCode])} ${result.stderr}',
    );
  }
}

Future<void> toggleKeepAwake(String id, {AdbRunner adb = runAdb}) async {
  final enabled = !await keepAwakeEnabled(id, adb: adb);
  await applyKeepAwake(id, enabled, adb: adb);
  stdout.writeln('${enabled ? '[v]' : '[x]'} ${tr('keepAwake')}');
}

void renameDevice(String id, {int Function()? readKey}) {
  stdout.writeln();
  stdout.writeln(tr('rename', [id]));
  stdout.write(tr('name'));
  String? name;
  if (readKey == null) {
    name = stdin.readLineSync();
  } else {
    final units = <int>[];
    while (true) {
      final key = readKey();
      if (key == 27 || key == 3) {
        stdout.writeln();
        return;
      }
      if (key == 13) break;
      if (key == 0 || key == 224) {
        readKey();
      } else if (key == 8) {
        if (units.isNotEmpty) {
          units.removeLast();
          stdout.write('\b \b');
        }
      } else if (key >= 32 && key != 65535) {
        units.add(key);
        stdout.write(String.fromCharCode(key));
      }
    }
    name = String.fromCharCodes(units);
    stdout.writeln();
  }
  if (name == null) return;
  try {
    saveDeviceName(id, name);
    stdout.writeln(tr('saved', [deviceLabel(id)]));
  } on FileSystemException catch (error) {
    stderr.writeln(tr('saveError', [error.message]));
  } on FormatException catch (error) {
    stderr.writeln(tr('saveError', [error.message]));
  }
}

Future<List<String>> readScrcpyOptions() async {
  final file = File.fromUri(Platform.script.resolve('config.json'));
  var createdConfig = false;
  if (!await file.exists()) {
    final sample = File.fromUri(
      Platform.script.resolve('config - sample.json'),
    );
    if (!await sample.exists()) {
      throw FileSystemException(tr('missingConfig'), file.path);
    }
    await sample.copy(file.path);
    createdConfig = true;
  }
  final config = jsonDecode(await file.readAsString());
  if (config is! Map<String, dynamic>) {
    throw FormatException(tr('configObject'));
  }
  appConfig = config;
  setLanguage(config['lang']);
  if (createdConfig) stdout.writeln(tr('createdConfig'));
  if (config['devices'] != null && config['devices'] is! List) {
    throw FormatException(tr('devicesArray'));
  }
  for (final key in ['show_screen', 'no-audio']) {
    if (config.containsKey(key) && config[key] is! bool) {
      throw FormatException(tr('boolValue', [key]));
    }
  }
  return [
    if (config['show_screen'] == false) '--turn-screen-off',
    if (config['no-audio'] == true) '--no-audio',
  ];
}

int Function()? consoleKeyReader() => Platform.isWindows
    ? DynamicLibrary.open('msvcrt.dll')
          .lookupFunction<Uint16 Function(), int Function()>('_getwch')
    : null;

int? chooseMenu(List<String> labels, {int Function()? readKey}) {
  if (labels.isEmpty) return null;
  for (var i = 0; i < labels.length; i++) {
    stdout.writeln('${i + 1}. ${labels[i]}');
  }
  if (readKey == null) {
    while (true) {
      stdout.write(tr('numberPrompt'));
      final input = stdin.readLineSync()?.trim();
      if (input == null || input.toLowerCase() == 'q') return null;
      final index = int.tryParse(input);
      if (index != null && index > 0 && index <= labels.length)
        return index - 1;
      stdout.writeln(tr('invalidNumber'));
    }
  }
  stdout.writeln(tr('menuKeys'));
  var selected = 0;
  var width = 0;
  void render() {
    final line = '> ${labels[selected]}';
    stdout.write('\r${line.padRight(width)}');
    width = line.length;
  }

  try {
    render();
    while (true) {
      final key = readKey();
      if (key == 13) return selected;
      if (key == 27 || key == 3 || key == 113 || key == 81) return null;
      if (key == 0 || key == 224) {
        final arrow = readKey();
        if (arrow == 72) selected = (selected - 1) % labels.length;
        if (arrow == 80) selected = (selected + 1) % labels.length;
        render();
      }
    }
  } finally {
    stdout.writeln();
  }
}

Future<List<String>> connectedDevices() async {
  final result = await runAdb(['devices']);
  if (result.exitCode != 0)
    throw ProcessException('adb', ['devices'], '${result.stderr}');
  return result.stdout
      .toString()
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim().split(RegExp(r'\s+')))
      .where((parts) => parts.length == 2 && parts[1] == 'device')
      .map((parts) => parts[0])
      .toList();
}

Future<bool> deviceMenu(String? id, {int Function()? readKey}) async {
  bool? awake;
  if (id != null) {
    try {
      awake = await keepAwakeEnabled(id);
    } on ProcessException catch (error) {
      stderr.writeln(tr('adbError', [error.message]));
    } on TimeoutException {
      stderr.writeln(tr('adbTimeout'));
    }
  }
  final actions = [
    if (id != null)
      awake == null
          ? '[?] ${tr('keepAwake')}'
          : awake
          ? 'Stop awake'
          : 'Start awake',
    if (id == null) tr('exit'),
    if (id != null) tr('renameAction'),
    tr('wifiConnect'),
    tr('wifiPair'),
  ];
  final choice = chooseMenu(actions, readKey: readKey);
  if (choice == null) return false;
  if (id == null && choice == 0) return false;
  if (id != null && choice == 1) {
    renameDevice(id, readKey: readKey);
    return true;
  }
  try {
    if (id != null && choice == 0) {
      await toggleKeepAwake(id);
      return true;
    }
    await wifiMenu(
      pair: choice == (id == null ? 2 : 3),
      readKey: readKey,
      keyAvailable: readKey == null
          ? null
          : () =>
                DynamicLibrary.open('msvcrt.dll')
                    .lookupFunction<Int32 Function(), int Function()>(
                      '_kbhit',
                    )() !=
                0,
      choose: (labels) => chooseMenu(labels, readKey: readKey),
      onConnected: (endpoint) async {
        final options = await readScrcpyOptions();
        await openExtraScrcpy(endpoint, options);
      },
    );
  } on ProcessException catch (error) {
    stderr.writeln(tr('adbError', [error.message]));
  } on TimeoutException {
    stderr.writeln(tr('adbTimeout'));
  } on FileSystemException catch (error) {
    stderr.writeln(tr('readError', [error.message]));
  } on FormatException catch (error) {
    stderr.writeln(tr('invalidConfig', [error.message]));
  }
  return true;
}

Future<List<String>?> waitForWifiDevices({
  required Future<bool> Function() openMenu,
  Future<List<String>> Function() loadDevices = connectedDevices,
}) async {
  while (true) {
    if (!await openMenu()) return null;
    final devices = await loadDevices();
    if (devices.isNotEmpty) return devices;
  }
}

Future<void> clearDeviceScreen() async {
  if (stdout.supportsAnsiEscapes) {
    stdout.write('\x1B[2J\x1B[H');
  } else if (Platform.isWindows) {
    final process = await Process.start('cmd', [
      '/c',
      'cls',
    ], mode: ProcessStartMode.inheritStdio);
    await process.exitCode;
  }
}

Future<String?> selectDevice(List<String> deviceIds) async {
  if (!stdin.hasTerminal || !stdout.hasTerminal) {
    stderr.writeln(tr('terminalRequired'));
    return null;
  }
  final readKey = consoleKeyReader();
  var selected = 0;
  while (true) {
    if (deviceIds.isEmpty) {
      stdout.writeln(tr('noDevicesMenu'));
      final devices = await waitForWifiDevices(
        openMenu: () => deviceMenu(null, readKey: readKey),
      );
      if (devices == null) return null;
      deviceIds = devices;
      selected = 0;
    }
    await clearDeviceScreen();
    stdout.writeln(tr('deviceCount', [deviceIds.length]));
    for (var i = 0; i < deviceIds.length; i++) {
      stdout.writeln(
        '${i == selected ? '>' : ' '} ${deviceLabel(deviceIds[i])}',
      );
    }
    stdout.writeln(tr('selectWindows'));
    if (readKey == null) {
      stdout.write(tr('devicePrompt'));
      final input = stdin.readLineSync()?.trim().toLowerCase();
      if (input == null || input == 'q') return null;
      if (input == 'm') {
        final previousId = deviceIds[selected];
        await deviceMenu(deviceIds.isEmpty ? null : deviceIds[selected]);
        deviceIds = await connectedDevices();
        selected = deviceIds.indexOf(previousId);
        if (selected < 0) selected = 0;
      } else {
        final index = int.tryParse(input);
        if (index != null && index > 0 && index <= deviceIds.length)
          return deviceIds[index - 1];
      }
      continue;
    }
    final key = readKey();
    if (key == 27 || key == 3 || key == 113 || key == 81) return null;
    if (key == 13 && deviceIds.isNotEmpty) return deviceIds[selected];
    if (key == 9) {
      final previousId = deviceIds[selected];
      await deviceMenu(
        deviceIds.isEmpty ? null : deviceIds[selected],
        readKey: readKey,
      );
      deviceIds = await connectedDevices();
      selected = deviceIds.indexOf(previousId);
      if (selected < 0) selected = 0;
    } else if (key == 0 || key == 224) {
      final arrow = readKey();
      if (deviceIds.isNotEmpty) {
        if (arrow == 72) selected = (selected - 1) % deviceIds.length;
        if (arrow == 80) selected = (selected + 1) % deviceIds.length;
      }
    } else {
      continue;
    }
  }
}

Future<int> monitorScrcpy(
  Process process, {
  required bool Function() keyAvailable,
  required int Function() readKey,
  required Future<void> Function() openMenu,
  void Function(List<int>)? onOutput,
  void Function(List<int>)? onError,
}) async {
  // Keep child input separate so only the manager consumes terminal keys.
  await process.stdin.close();
  final outputDone = process.stdout
      .listen(onOutput ?? stdout.add)
      .asFuture<void>();
  final errorsDone = process.stderr
      .listen(onError ?? stderr.add)
      .asFuture<void>();
  int? result;
  final finished = process.exitCode.then((code) => result = code);
  while (result == null) {
    if (keyAvailable()) {
      final key = readKey();
      if (key == 9) {
        await openMenu();
      } else if (key == 0 || key == 224) {
        // Consume extended keys without treating their second byte as Tab.
        readKey();
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
  await finished;
  await Future.wait([outputDone, errorsDone]);
  return result!;
}

Future<Process> startScrcpy(String deviceId, List<String> options) async {
  final scrcpy = File.fromUri(Platform.script.resolve('scrcpy/scrcpy.exe'));
  stdout.writeln(tr('launch', [deviceLabel(deviceId)]));
  return Process.start(scrcpy.path, [
    '-s',
    deviceId,
    ...options,
  ], workingDirectory: scrcpy.parent.path);
}

Future<void> openExtraScrcpy(String deviceId, List<String> options) async {
  if (extraScrcpySessions.containsKey(deviceId)) return;
  final process = await startScrcpy(deviceId, options);
  // This session shares the current terminal menu; it must not read keys itself.
  final done = monitorScrcpy(
    process,
    keyAvailable: () => false,
    readKey: () => -1,
    openMenu: () async {},
  );
  extraScrcpySessions[deviceId] = done;
  unawaited(
    done.then(
      (code) {
        extraScrcpySessions.remove(deviceId);
      },
      onError: (Object error) {
        extraScrcpySessions.remove(deviceId);
        stderr.writeln(error);
      },
    ),
  );
}

Future<int> runScrcpy(String deviceId, List<String> options) async {
  final existing = extraScrcpySessions[deviceId];
  final readKey = consoleKeyReader();
  final keyAvailable = Platform.isWindows && stdin.hasTerminal
      ? DynamicLibrary.open('msvcrt.dll')
            .lookupFunction<Int32 Function(), int Function()>('_kbhit')
      : null;
  if (keyAvailable != null) stdout.writeln(tr('runningMenu'));
  Future<void> openMenu() async {
    stdout.writeln();
    await deviceMenu(deviceId, readKey: readKey);
    stdout.writeln(tr('runningMenu'));
  }

  if (existing != null) {
    int? result;
    final finished = existing.then((code) => result = code);
    while (result == null) {
      if (keyAvailable != null && keyAvailable() != 0) {
        final key = readKey!();
        if (key == 9) await openMenu();
        if (key == 0 || key == 224) readKey();
      }
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    await finished;
    return result!;
  }
  final process = await startScrcpy(deviceId, options);
  return monitorScrcpy(
    process,
    keyAvailable: () => keyAvailable != null && keyAvailable() != 0,
    readKey: readKey ?? () => -1,
    openMenu: openMenu,
  );
}

Future<void> main() async {
  try {
    final options = await readScrcpyOptions();
    final devices = await connectedDevices();
    final deviceId = devices.length == 1
        ? devices.single
        : await selectDevice(devices);
    if (deviceId == null) return;

    exitCode = await runScrcpy(deviceId, options);
  } on TimeoutException {
    stderr.writeln(tr('adbTimeout'));
    exitCode = 1;
  } on FormatException catch (error) {
    stderr.writeln(tr('invalidConfig', [error.message]));
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln(tr('readError', [error.message]));
    exitCode = 1;
  } on ProcessException catch (error) {
    stderr.writeln(tr('processError', [error.executable]));
    stderr.writeln(error.message);
    exitCode = 1;
  }
}
