import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_channels.dart';
import 'package:g_mate/core/robot/robot_event.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/core/robot/temi_robot_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const method = MethodChannel(RobotChannels.method);
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(method, (call) async {
      calls.add(call);
      return switch (call.method) {
        'isReady' => true,
        'getMap' => {
          'png': Uint8List.fromList([1, 2, 3]),
          'width': 100,
          'height': 80,
          'resolution': 0.05,
          'originX': -2.0,
          'originY': -1.0,
          'cropLeft': 10,
          'topRow': 90,
          'locations': [
            {'name': '교장실', 'x': 1.5, 'y': 2.0},
          ],
        },
        'getSequences' => [
          {
            'id': 'seq-1',
            'name': '과학실',
            'description': '실험실',
            'tags': ['이동', '1층'],
            'numberOfSteps': 3,
            'imageUrl': 'https://example.com/a.png',
          },
          {
            'id': 'seq-2',
            'name': '다른 시퀀스',
            'description': '',
            'tags': ['기타'],
            'numberOfSteps': 1,
          },
        ],
        _ => null,
      };
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(method, null));

  test('명령을 temi SDK 메서드 이름과 인자로 Kotlin에 보낸다', () async {
    final robot = TemiRobotController();

    expect(await robot.isReady(), isTrue);
    await robot.playSequence('seq-1');
    await robot.stopSequence();
    await robot.speak('안녕하세요');

    expect(calls.map((c) => [c.method, c.arguments]), [
      ['isReady', null],
      [
        'playSequence',
        {'id': 'seq-1'},
      ],
      ['stopSequence', null],
      [
        'speak',
        {'text': '안녕하세요'},
      ],
    ]);
  });

  test('시퀀스 목록은 태그가 맞는 것만 돌려준다', () async {
    final sequences = await TemiRobotController().getSequences(tag: '이동');

    expect(sequences, const [
      RobotSequence(
        id: 'seq-1',
        name: '과학실',
        description: '실험실',
        tags: ['이동', '1층'],
        stepCount: 3,
        imageUrl: 'https://example.com/a.png',
      ),
    ]);
    expect(calls.single.method, 'getSequences');
    expect(calls.single.arguments, {
      'tags': ['이동'],
    });
  });

  test('지도는 가공한 이미지와 좌표 변환 값으로 받는다', () async {
    final map = await TemiRobotController().getMap();

    expect(map?.width, 100);
    expect(map?.locations.single.name, '교장실');
    expect(calls.single.method, 'getMap');
  });

  test('앱 종료는 exitApp 명령으로 Kotlin에 보낸다', () async {
    await TemiRobotController().exitApp();

    await TemiRobotController().exitApp(resetHome: true);

    expect(calls.map((c) => [c.method, c.arguments]), [
      [
        'exitApp',
        {'resetHome': false},
      ],
      [
        'exitApp',
        {'resetHome': true},
      ],
    ]);
  });

  test('준비 전 명령은 Kotlin의 NOT_READY 오류를 그대로 알린다', () async {
    messenger.setMockMethodCallHandler(method, (call) async {
      throw PlatformException(code: 'NOT_READY');
    });

    expect(
      TemiRobotController().playSequence('seq-1'),
      throwsA(
        isA<PlatformException>().having((e) => e.code, 'code', 'NOT_READY'),
      ),
    );
  });

  test('이벤트 채널의 Map을 타입 있는 이벤트로 바꾸고 모르는 것은 버린다', () async {
    const codec = StandardMethodCodec();
    final raw = <Map<String, Object?>>[
      {'type': 'robotReady', 'isReady': true},
      {'type': 'sequenceStatus', 'id': 'seq-1', 'status': 'idle'},
      {'type': 'unknown'},
      {'type': 'position', 'x': 1.5, 'y': 2.0, 'yaw': 0.25},
      {'type': 'ttsStatus', 'text': '도착했어요', 'status': 'completed'},
    ];
    messenger.setMockMessageHandler(RobotChannels.events, (message) async {
      final call = codec.decodeMethodCall(message);
      if (call.method == 'listen') {
        for (final event in raw) {
          await messenger.handlePlatformMessage(
            RobotChannels.events,
            codec.encodeSuccessEnvelope(event),
            (_) {},
          );
        }
      }
      return codec.encodeSuccessEnvelope(null);
    });
    addTearDown(
      () => messenger.setMockMessageHandler(RobotChannels.events, null),
    );

    final events = await TemiRobotController().events.take(4).toList();

    expect(events, const [
      RobotReadyChanged(isReady: true),
      SequenceStatusChanged(sequenceId: 'seq-1', status: SequenceStatus.idle),
      PositionChanged(x: 1.5, y: 2, yaw: 0.25),
      TtsStatusChanged(text: '도착했어요', status: TtsStatus.completed),
    ]);
  });
}
