import 'dart:async';
import 'dart:io';

import 'lang.dart';

typedef AdbRunner = Future<ProcessResult> Function(List<String> arguments);

Future<ProcessResult> runAdb(
  List<String> arguments, {
  Future<void>? cancelled,
}) async {
  final process = await Process.start('adb', arguments);
  var finished = false;
  cancelled?.then((_) {
    if (!finished) process.kill();
  });
  final output = process.stdout.transform(systemEncoding.decoder).join();
  final errors = process.stderr.transform(systemEncoding.decoder).join();
  try {
    final code = await process.exitCode.timeout(const Duration(seconds: 20));
    return ProcessResult(process.pid, code, await output, await errors);
  } on TimeoutException {
    process.kill();
    await process.exitCode;
    await Future.wait([output, errors]);
    rethrow;
  } finally {
    finished = true;
  }
}

class MdnsService {
  final String name;
  final String type;
  final String endpoint;
  const MdnsService(this.name, this.type, this.endpoint);
}

List<MdnsService> parseMdnsServices(String output, {required bool pair}) {
  final result = <MdnsService>[];
  final seen = <String>{};
  for (final line in output.split(RegExp(r'\r?\n'))) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.length != 3) continue;
    final type = parts[1].replaceFirst(RegExp(r'\.$'), '');
    final supported = pair
        ? type == '_adb-tls-pairing._tcp'
        : type == '_adb-tls-connect._tcp' || type == '_adb._tcp';
    if (!supported || !RegExp(r'^\S+:\d+$').hasMatch(parts[2])) continue;
    if (seen.add(parts[2])) result.add(MdnsService(parts[0], type, parts[2]));
  }
  return result;
}

String? readPairingCode({int Function()? readKey}) {
  if (readKey == null) {
    final code = stdin.readLineSync()?.trim();
    return code == null || code.toLowerCase() == 'q' ? null : code;
  }
  final digits = <int>[];
  while (true) {
    final key = readKey();
    if (key == 27 || key == 3 || key == 113 || key == 81) {
      stdout.writeln();
      return null;
    }
    if (key == 13) {
      stdout.writeln();
      return String.fromCharCodes(digits);
    }
    if (key == 0 || key == 224) {
      readKey();
    } else if (key == 8 && digits.isNotEmpty) {
      digits.removeLast();
      stdout.write('\b \b');
    } else if (key >= 48 && key <= 57 && digits.length < 6) {
      digits.add(key);
      stdout.write('*');
    }
  }
}

Future<MdnsService?> discoverMdns({
  required bool pair,
  required bool Function() keyAvailable,
  required int Function() readKey,
  AdbRunner runner = runAdb,
  Duration interval = const Duration(seconds: 2),
  void Function(List<MdnsService>, int)? onUpdate,
}) async {
  var services = <MdnsService>[];
  var selected = 0;
  var active = true;
  var pending = false;
  var nextScan = DateTime.now();
  final cancelled = Completer<void>();
  Future<void>? scan;
  void render() {
    if (onUpdate != null) {
      onUpdate(services, selected);
      return;
    }
    stdout.writeln(tr('scanKeys'));
    if (services.isEmpty) stdout.writeln(tr('noMdns'));
    for (var i = 0; i < services.length; i++) {
      final service = services[i];
      stdout.writeln(
        '${i == selected ? '>' : ' '} ${service.name} | ${service.endpoint}',
      );
    }
  }

  Future<void> refresh() async {
    pending = true;
    try {
      final result = await (runner == runAdb
          ? runAdb(['mdns', 'services'], cancelled: cancelled.future)
          : runner(['mdns', 'services']));
      if (!active) return;
      if (result.exitCode != 0) {
        stderr.writeln(tr('adbError', ['${result.stdout}\n${result.stderr}']));
      } else {
        final updated = parseMdnsServices(result.stdout.toString(), pair: pair)
          ..sort((a, b) => a.endpoint.compareTo(b.endpoint));
        final signature = services
            .map((s) => '${s.name}|${s.endpoint}')
            .join('\n');
        final newSignature = updated
            .map((s) => '${s.name}|${s.endpoint}')
            .join('\n');
        if (signature != newSignature) {
          final endpoint = services.isEmpty
              ? null
              : services[selected].endpoint;
          services = updated;
          final previous = services.indexWhere((s) => s.endpoint == endpoint);
          selected = previous < 0 ? 0 : previous;
          render();
        }
      }
    } on ProcessException catch (error) {
      if (active) stderr.writeln(tr('adbError', [error.message]));
    } on TimeoutException {
      if (active) stderr.writeln(tr('scanRetry'));
    } finally {
      pending = false;
      nextScan = DateTime.now().add(interval);
    }
  }

  render();
  try {
    while (true) {
      if (keyAvailable()) {
        final key = readKey();
        if (key == 27 || key == 3 || key == 113 || key == 81) return null;
        if (key == 13 && services.isNotEmpty) return services[selected];
        if (key == 0 || key == 224) {
          final arrow = readKey();
          if (services.isNotEmpty) {
            if (arrow == 72) selected = (selected - 1) % services.length;
            if (arrow == 80) selected = (selected + 1) % services.length;
            render();
          }
        }
      }
      if (!pending && !DateTime.now().isBefore(nextScan)) scan = refresh();
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
  } finally {
    active = false;
    cancelled.complete();
    // The production runner kills an in-flight discovery command on cancellation.
    if (runner == runAdb) await scan;
  }
}

Future<void> wifiMenu({
  required bool pair,
  required int? Function(List<String>) choose,
  int Function()? readKey,
  bool Function()? keyAvailable,
  AdbRunner runner = runAdb,
  String? Function()? readCode,
  Future<void> Function(String endpoint)? onConnected,
}) async {
  if (pair) stdout.writeln(tr('pairInstructions'));
  stdout.writeln(tr('scanning'));
  if (readKey != null && keyAvailable != null) {
    while (true) {
      final service = await discoverMdns(
        pair: pair,
        keyAvailable: keyAvailable,
        readKey: readKey,
        runner: runner,
      );
      if (service == null) return;
      try {
        final connected = await executeWifiAction(
          service,
          pair: pair,
          runner: runner,
          readKey: readKey,
          readCode: readCode,
        );
        if (connected) {
          await onConnected?.call(service.endpoint);
          return;
        }
      } on ProcessException catch (error) {
        stderr.writeln(tr('adbError', [error.message]));
      } on TimeoutException {
        stderr.writeln(tr('scanRetry'));
      }
      stdout.writeln(tr('scanning'));
    }
  }
  var services = <MdnsService>[];
  // Discovery can take a few seconds after starting the ADB server.
  for (var attempt = 0; attempt < 3; attempt++) {
    final result = await runner(['mdns', 'services']);
    if (result.exitCode != 0) {
      stderr.writeln(tr('adbError', ['${result.stdout}\n${result.stderr}']));
      return;
    }
    services = parseMdnsServices(result.stdout.toString(), pair: pair);
    if (services.isNotEmpty) break;
    if (attempt < 2) await Future<void>.delayed(const Duration(seconds: 1));
  }
  if (services.isEmpty) {
    stdout.writeln(tr('noMdns'));
    return;
  }
  final index = choose([
    for (final service in services) '${service.name} | ${service.endpoint}',
  ]);
  if (index == null) return;
  final service = services[index];
  final connected = await executeWifiAction(
    service,
    pair: pair,
    runner: runner,
    readKey: readKey,
    readCode: readCode,
  );
  if (connected) await onConnected?.call(service.endpoint);
}

Future<bool> executeWifiAction(
  MdnsService service, {
  required bool pair,
  AdbRunner runner = runAdb,
  int Function()? readKey,
  String? Function()? readCode,
}) async {
  final arguments = <String>[pair ? 'pair' : 'connect', service.endpoint];
  if (pair) {
    stdout.write(tr('pairCode'));
    final code = readCode != null
        ? readCode()
        : readPairingCode(readKey: readKey);
    if (code == null) return false;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      stdout.writeln(tr('invalidPairCode'));
      return false;
    }
    arguments.add(code);
  }
  final result = await runner(arguments);
  // ADB can report connection failures in stdout even with exit code zero.
  final output = '${result.stdout}'.trim();
  if (output.isNotEmpty) stdout.writeln(output);
  final errors = '${result.stderr}'.trim();
  if (errors.isNotEmpty) stderr.writeln(errors);
  if (result.exitCode != 0) stderr.writeln(tr('adbFailed', [result.exitCode]));
  return !pair &&
      result.exitCode == 0 &&
      (output.toLowerCase().startsWith('connected to ') ||
          output.toLowerCase().startsWith('already connected to '));
}
