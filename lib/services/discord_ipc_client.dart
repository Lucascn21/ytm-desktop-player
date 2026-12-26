import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

typedef _CreateFileWNative = IntPtr Function(
  Pointer<Utf16> lpFileName,
  Uint32 dwDesiredAccess,
  Uint32 dwShareMode,
  Pointer<Void> lpSecurityAttributes,
  Uint32 dwCreationDisposition,
  Uint32 dwFlagsAndAttributes,
  IntPtr hTemplateFile,
);
typedef _CreateFileWDart = int Function(
  Pointer<Utf16> lpFileName,
  int dwDesiredAccess,
  int dwShareMode,
  Pointer<Void> lpSecurityAttributes,
  int dwCreationDisposition,
  int dwFlagsAndAttributes,
  int hTemplateFile,
);
typedef _WriteFileNative = Int32 Function(
  IntPtr hFile,
  Pointer<Uint8> lpBuffer,
  Uint32 nNumberOfBytesToWrite,
  Pointer<Uint32> lpNumberOfBytesWritten,
  Pointer<Void> lpOverlapped,
);
typedef _WriteFileDart = int Function(
  int hFile,
  Pointer<Uint8> lpBuffer,
  int nNumberOfBytesToWrite,
  Pointer<Uint32> lpNumberOfBytesWritten,
  Pointer<Void> lpOverlapped,
);
typedef _ReadFileNative = Int32 Function(
  IntPtr hFile,
  Pointer<Uint8> lpBuffer,
  Uint32 nNumberOfBytesToRead,
  Pointer<Uint32> lpNumberOfBytesRead,
  Pointer<Void> lpOverlapped,
);
typedef _ReadFileDart = int Function(
  int hFile,
  Pointer<Uint8> lpBuffer,
  int nNumberOfBytesToRead,
  Pointer<Uint32> lpNumberOfBytesRead,
  Pointer<Void> lpOverlapped,
);
typedef _PeekNamedPipeNative = Int32 Function(
  IntPtr hNamedPipe,
  Pointer<Void> lpBuffer,
  Uint32 nBufferSize,
  Pointer<Uint32> lpBytesRead,
  Pointer<Uint32> lpTotalBytesAvail,
  Pointer<Uint32> lpBytesLeftThisMessage,
);
typedef _PeekNamedPipeDart = int Function(
  int hNamedPipe,
  Pointer<Void> lpBuffer,
  int nBufferSize,
  Pointer<Uint32> lpBytesRead,
  Pointer<Uint32> lpTotalBytesAvail,
  Pointer<Uint32> lpBytesLeftThisMessage,
);
typedef _CloseHandleNative = Int32 Function(IntPtr hObject);
typedef _CloseHandleDart = int Function(int hObject);

/// Pure-Dart Windows client for Discord's local IPC named pipes (`discord-ipc-0..9`).
/// Uses built-in `kernel32.dll` (zero external DLLs) because `dart:io`'s `File.open()`
/// fails with errno 53 on Windows named pipes.
class DiscordIpcClient {
  static const int opcodeHandshake = 0;
  static const int opcodeFrame = 1;
  static const int opcodeClose = 2;

  static const int _genericReadWrite = 0xC0000000;
  static const int _openExisting = 3;
  static const int _invalidHandle = -1;

  _CreateFileWDart? _createFile;
  _WriteFileDart? _writeFile;
  _ReadFileDart? _readFile;
  _PeekNamedPipeDart? _peekNamedPipe;
  _CloseHandleDart? _closeHandle;

  int _handle = _invalidHandle;
  int _nonce = 0;
  bool get isConnected => _handle != _invalidHandle && _handle != 0;

  /// Encodes an IPC packet as `[opcode:uint32 LE][length:uint32 LE][utf8 json]`.
  static Uint8List encodePacket(int opcode, Map<String, dynamic> payload) {
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final header = ByteData(8)
      ..setUint32(0, opcode, Endian.little)
      ..setUint32(4, jsonBytes.length, Endian.little);
    final packet = Uint8List(8 + jsonBytes.length);
    packet.setRange(0, 8, header.buffer.asUint8List());
    packet.setRange(8, packet.length, jsonBytes);
    return packet;
  }

  void _ensureKernel32() {
    if (_createFile != null) return;
    final k32 = DynamicLibrary.open('kernel32.dll');
    _createFile = k32.lookupFunction<_CreateFileWNative, _CreateFileWDart>('CreateFileW');
    _writeFile = k32.lookupFunction<_WriteFileNative, _WriteFileDart>('WriteFile');
    _readFile = k32.lookupFunction<_ReadFileNative, _ReadFileDart>('ReadFile');
    _peekNamedPipe = k32.lookupFunction<_PeekNamedPipeNative, _PeekNamedPipeDart>('PeekNamedPipe');
    _closeHandle = k32.lookupFunction<_CloseHandleNative, _CloseHandleDart>('CloseHandle');
  }

  /// Connects to the first available `discord-ipc-{0..9}` pipe and performs the v1 handshake.
  Future<bool> connect(String clientId) async {
    await close();
    if (!Platform.isWindows) return false;

    try {
      _ensureKernel32();
    } catch (_) {
      return false;
    }

    for (var i = 0; i < 10; i++) {
      final pathPtr = (r'\\.\pipe\discord-ipc-' '$i').toNativeUtf16();
      int handle;
      try {
        handle = _createFile!(pathPtr, _genericReadWrite, 0, nullptr, _openExisting, 0, 0);
      } finally {
        calloc.free(pathPtr);
      }
      if (handle == _invalidHandle || handle == 0) continue;

      _handle = handle;
      final sent = _writePacket(opcodeHandshake, {'v': 1, 'client_id': clientId});
      if (!sent) {
        _closePipe();
        continue;
      }

      // Brief async poll to consume Discord's READY frame without blocking the UI thread.
      if (await _readResponseFrame(timeoutMs: 1200)) {
        return true;
      }
      _closePipe();
    }
    return false;
  }

  Future<bool> setActivity(Map<String, dynamic>? activity) async {
    if (!isConnected) return false;
    final payload = <String, dynamic>{
      'cmd': 'SET_ACTIVITY',
      'args': <String, dynamic>{
        'pid': pid,
        'activity': activity,
      },
      'nonce': '${++_nonce}',
    };
    final ok = _writePacket(opcodeFrame, payload);
    if (!ok) {
      _closePipe();
      return false;
    }
    _drainAvailable();
    return true;
  }

  bool _writePacket(int opcode, Map<String, dynamic> payload) {
    if (!isConnected || _writeFile == null) return false;
    final packet = encodePacket(opcode, payload);
    final buf = calloc<Uint8>(packet.length);
    final written = calloc<Uint32>();
    try {
      buf.asTypedList(packet.length).setAll(0, packet);
      final ok = _writeFile!(_handle, buf, packet.length, written, nullptr);
      return ok != 0 && written.value == packet.length;
    } catch (_) {
      return false;
    } finally {
      calloc.free(written);
      calloc.free(buf);
    }
  }

  Future<bool> _readResponseFrame({int timeoutMs = 1000}) async {
    if (!isConnected || _peekNamedPipe == null || _readFile == null) return false;
    final avail = calloc<Uint32>();
    try {
      final deadline = DateTime.now().add(Duration(milliseconds: timeoutMs));
      while (DateTime.now().isBefore(deadline)) {
        avail.value = 0;
        final ok = _peekNamedPipe!(_handle, nullptr, 0, nullptr, avail, nullptr);
        if (ok == 0) return false;
        if (avail.value >= 8) {
          final size = avail.value.clamp(8, 16384);
          final buf = calloc<Uint8>(size);
          final read = calloc<Uint32>();
          try {
            final rok = _readFile!(_handle, buf, size, read, nullptr);
            if (rok == 0 || read.value < 8) return false;
            return true;
          } finally {
            calloc.free(read);
            calloc.free(buf);
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      return false;
    } finally {
      calloc.free(avail);
    }
  }

  void _drainAvailable() {
    if (!isConnected || _peekNamedPipe == null || _readFile == null) return;
    final avail = calloc<Uint32>();
    try {
      avail.value = 0;
      if (_peekNamedPipe!(_handle, nullptr, 0, nullptr, avail, nullptr) != 0 && avail.value > 0) {
        final size = avail.value.clamp(1, 16384);
        final buf = calloc<Uint8>(size);
        final read = calloc<Uint32>();
        try {
          _readFile!(_handle, buf, size, read, nullptr);
        } finally {
          calloc.free(read);
          calloc.free(buf);
        }
      }
    } catch (_) {
    } finally {
      calloc.free(avail);
    }
  }

  Future<void> close() async {
    if (isConnected) {
      _writePacket(opcodeClose, const {});
      _closePipe();
    }
  }

  void _closePipe() {
    final handle = _handle;
    _handle = _invalidHandle;
    if (handle != _invalidHandle && handle != 0 && _closeHandle != null) {
      try {
        _closeHandle!(handle);
      } catch (_) {}
    }
  }
}
