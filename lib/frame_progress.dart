import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart';
import 'package:media_kit/media_kit.dart';
// Use the exact libmpv library already resolved by media_kit.
// ignore: implementation_imports
import 'package:media_kit/src/player/native/core/native_library.dart';

Future<void> enableFrameMarkers(NativePlayer player) async {
  try {
    final handle = await player.handle;
    if (player.disposed) return;
    await player.setProperty('msg-level', 'all=error,cplayer=trace');
    if (player.disposed) return;
    final mpv = MPV(DynamicLibrary.open(NativeLibrary.path));
    using((arena) {
      mpv.mpv_request_log_messages(
        Pointer.fromAddress(handle),
        'terminal-default'.toNativeUtf8(allocator: arena).cast(),
      );
    });
  } catch (_) {
    // Playback can still use its position when frame markers are unavailable.
  }
}

bool isVideoFrameMarker(PlayerLog log) =>
    log.prefix == 'cplayer' &&
    log.level == 'trace' &&
    log.text.startsWith('frametime=');

/// Tracks progress by source even while audio continues advancing the clock.
class FrameProgress {
  final _clock = Stopwatch()..start();
  Duration? _lastFrame;
  bool get supported => _supported;
  bool _supported = false;

  void mark() {
    _supported = true;
    _advanced = true;
    _lastFrame = _clock.elapsed;
  }

  void reset() {
    _lastFrame = null;
    _advanced = false;
  }

  Duration? get age {
    final frame = _lastFrame;
    return frame == null ? null : _clock.elapsed - frame;
  }

  bool _advanced = false;

  bool takeProgress({required bool positionMoved}) {
    final moved = supported ? _advanced : positionMoved;
    _advanced = false;
    return moved;
  }
}
