import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Minimal pure-Dart client for Discord's local IPC named pipes (`discord-ipc-0..9`).
/// Eliminates the archived `discord-rpc.dll` dependency and unlocks modern `SET_ACTIVITY` fields.
class DiscordIpcClient {
  static const int opcodeHandshake = 0;
  static const int opcodeFrame = 1;
  static const int opcodeClose = 2;

  RandomAccessFile? _pipe;
  int _nonce = 0;
  bool get isConnected => _pipe != null;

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

  /// Connects to the first available `discord-ipc-{0..9}` pipe and performs the v1 handshake.
  Future<bool> connect(String clientId) async {
    await close();
    if (!Platform.isWindows) return false;

    for (var i = 0; i < 10; i++) {
      final path = r'\\.\pipe\discord-ipc-' '$i';
      try {
        final raf = await File(path).open(mode: FileMode.writeOnlyAppend);
        _pipe = raf;
        await _sendRaw(opcodeHandshake, {'v': 1, 'client_id': clientId});
        return true;
      } catch (_) {
        await _safeClosePipe();
      }
    }
    return false;
  }

  Future<bool> setActivity(Map<String, dynamic>? activity) async {
    if (_pipe == null) return false;
    final payload = <String, dynamic>{
      'cmd': 'SET_ACTIVITY',
      'args': <String, dynamic>{
        'pid': pid,
        'activity': activity,
      },
      'nonce': '${++_nonce}',
    };
    return _sendRaw(opcodeFrame, payload);
  }

  Future<bool> _sendRaw(int opcode, Map<String, dynamic> payload) async {
    final pipe = _pipe;
    if (pipe == null) return false;
    try {
      await pipe.writeFrom(encodePacket(opcode, payload));
      return true;
    } catch (_) {
      await _safeClosePipe();
      return false;
    }
  }

  Future<void> close() async {
    final pipe = _pipe;
    if (pipe == null) return;
    try {
      await pipe.writeFrom(encodePacket(opcodeClose, const {}));
    } catch (_) {}
    await _safeClosePipe();
  }

  Future<void> _safeClosePipe() async {
    final pipe = _pipe;
    _pipe = null;
    if (pipe != null) {
      try {
        await pipe.close();
      } catch (_) {}
    }
  }
}
