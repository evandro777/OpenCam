import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:opencam/camera.dart';
import 'package:opencam/frame_progress.dart';
import 'package:opencam/watchdog.dart';

void main() {
  test('only video frame timing logs count', () {
    expect(
      isVideoFrameMarker(
        PlayerLog(prefix: 'cplayer', level: 'trace', text: 'frametime=0.04'),
      ),
      isTrue,
    );
    expect(
      isVideoFrameMarker(
        PlayerLog(prefix: 'cplayer', level: 'trace', text: 'audio ready'),
      ),
      isFalse,
    );
  });

  test('video stalls despite clock movement after observing frames', () {
    final progress = FrameProgress();
    expect(progress.takeProgress(positionMoved: true), isTrue);
    expect(progress.age, isNull);
    progress.mark();
    expect(progress.takeProgress(positionMoved: false), isTrue);
    for (final saver in [false, true]) {
      expect(
        watchStep((
          moved: progress.takeProgress(positionMoved: true),
          stale: saver ? 9 : 2,
          skip: 0,
          fails: 0,
          played: true,
          dead: false,
          saver: saver,
          diagnosing: false,
          diagnosed: true,
          vendorSd: false,
          icsee: false,
        )).act,
        WatchAct.reopen,
      );
    }
    progress.mark();
    expect(progress.takeProgress(positionMoved: false), isTrue);
    progress.mark();
    progress.reset();
    expect(progress.age, isNull);
    expect(progress.takeProgress(positionMoved: true), isFalse);
    expect(FrameProgress().takeProgress(positionMoved: true), isTrue);
  });

  test('software decoding is opt-in and preserves explicit legacy choices', () {
    const camera = Camera(
      name: 'CAM 2',
      host: 'camera',
      user: '',
      pass: '',
      udp: true,
    );
    final saved = camera.toJson()..remove('softwareDecode');
    expect(Camera.fromJson(saved).softwareDecode, isFalse);
    for (final legacy in ['platformDefault', 'preferHardware', 'unknown']) {
      saved['decoder'] = legacy;
      expect(Camera.fromJson(saved).softwareDecode, isFalse);
    }
    saved['decoder'] = 'software';
    expect(Camera.fromJson(saved).softwareDecode, isTrue);
    saved['softwareDecode'] = false;
    expect(Camera.fromJson(saved).softwareDecode, isFalse);

    final changed = camera.copyWith(softwareDecode: true);
    expect(Camera.fromJson(changed.toJson()).softwareDecode, isTrue);
    expect(changed.copyWith(udp: false).softwareDecode, isTrue);
  });
}
