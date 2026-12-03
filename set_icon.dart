import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

void main(List<String> args) {
  try {
    if (!Platform.isWindows || args.length != 2) {
      throw ArgumentError(
        'Usage: dart set_icon.dart main.exe icon.ico (Windows)',
      );
    }
    setIcon(File(args[0]), File(args[1]));
    stdout.writeln('Da gan icon: ${args[1]} -> ${args[0]}');
  } catch (error) {
    stderr.writeln('Gan icon that bai: $error');
    exitCode = 1;
  }
}

void setIcon(File exe, File icon) {
  final bytes = icon.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 6 ||
      data.getUint16(0, Endian.little) != 0 ||
      data.getUint16(2, Endian.little) != 1) {
    throw const FormatException('Invalid ICO header');
  }
  final count = data.getUint16(4, Endian.little);
  if (count == 0 || bytes.length < 6 + count * 16) {
    throw const FormatException('Invalid ICO directory');
  }
  final group = Uint8List(6 + count * 14);
  group.setRange(0, 6, bytes);
  final images = <Uint8List>[];
  for (var i = 0; i < count; i++) {
    final entry = 6 + i * 16;
    final size = data.getUint32(entry + 8, Endian.little);
    final offset = data.getUint32(entry + 12, Endian.little);
    if (size == 0 || offset < 6 + count * 16 || offset + size > bytes.length) {
      throw const FormatException('Invalid ICO image range');
    }
    images.add(Uint8List.sublistView(bytes, offset, offset + size));
    group.setRange(6 + i * 14, 6 + i * 14 + 12, bytes, entry);
    ByteData.sublistView(group)
        .setUint16(6 + i * 14 + 12, i + 1, Endian.little);
  }

  final kernel = DynamicLibrary.open('kernel32.dll');
  final alloc = kernel
      .lookupFunction<
        Pointer<Void> Function(Uint32, IntPtr),
        Pointer<Void> Function(int, int)
      >('LocalAlloc');
  final free = kernel
      .lookupFunction<
        Pointer<Void> Function(Pointer<Void>),
        Pointer<Void> Function(Pointer<Void>)
      >('LocalFree');
  final begin = kernel
      .lookupFunction<
        Pointer<Void> Function(Pointer<Uint16>, Int32),
        Pointer<Void> Function(Pointer<Uint16>, int)
      >('BeginUpdateResourceW');
  final update = kernel
      .lookupFunction<
        Int32 Function(
          Pointer<Void>,
          Pointer<Uint16>,
          Pointer<Uint16>,
          Uint16,
          Pointer<Void>,
          Uint32,
        ),
        int Function(
          Pointer<Void>,
          Pointer<Uint16>,
          Pointer<Uint16>,
          int,
          Pointer<Void>,
          int,
        )
      >('UpdateResourceW');
  final end = kernel
      .lookupFunction<
        Int32 Function(Pointer<Void>, Int32),
        int Function(Pointer<Void>, int)
      >('EndUpdateResourceW');
  final lastError = kernel.lookupFunction<Uint32 Function(), int Function()>(
    'GetLastError',
  );
  final allocations = <Pointer<Void>>[];
  Pointer<Void> allocate(int length) {
    final pointer = alloc(0, length);
    if (pointer == nullptr) throw StateError('LocalAlloc failed');
    allocations.add(pointer);
    return pointer;
  }

  // Work on a copy so a failed update leaves the original executable intact.
  final temporary = File('${exe.absolute.path}.icon-tmp');
  if (temporary.existsSync())
    throw StateError('${temporary.path} already exists');
  exe.copySync(temporary.path);
  Pointer<Void> handle = nullptr;
  try {
    final path = temporary.path.codeUnits;
    final filename = allocate((path.length + 1) * 2).cast<Uint16>();
    filename.asTypedList(path.length + 1)
      ..setRange(0, path.length, path)
      ..[path.length] = 0;
    handle = begin(filename, 0);
    if (handle == nullptr)
      throw StateError('BeginUpdateResource: ${lastError()}');
    void writeResource(int type, int id, Uint8List content) {
      final pointer = allocate(content.length);
      pointer.cast<Uint8>().asTypedList(content.length).setAll(0, content);
      if (update(
            handle,
            Pointer.fromAddress(type),
            Pointer.fromAddress(id),
            0,
            pointer,
            content.length,
          ) ==
          0) {
        throw StateError('UpdateResource: ${lastError()}');
      }
    }

    for (var i = 0; i < images.length; i++) {
      writeResource(3, i + 1, images[i]); // RT_ICON
    }
    writeResource(14, 1, group); // RT_GROUP_ICON
    final result = end(handle, 0);
    handle = nullptr;
    if (result == 0) throw StateError('EndUpdateResource: ${lastError()}');
    temporary.copySync(exe.path);
  } finally {
    if (handle != nullptr) end(handle, 1);
    for (final pointer in allocations) {
      free(pointer);
    }
    if (temporary.existsSync()) temporary.deleteSync();
  }
}
