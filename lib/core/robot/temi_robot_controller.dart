import 'package:flutter/services.dart';

import 'robot_channels.dart';
import 'robot_controller.dart';
import 'robot_event.dart';
import 'robot_map.dart';
import 'robot_sequence.dart';
import 'robot_speed.dart';
import 'robot_zones.dart';

/// Kotlin temi 브리지를 플랫폼 채널로 부르는 실기용 구현.
class TemiRobotController implements RobotController {
  TemiRobotController({MethodChannel? method, EventChannel? events})
    : _method = method ?? const MethodChannel(RobotChannels.method),
      _eventChannel = events ?? const EventChannel(RobotChannels.events);

  final MethodChannel _method;
  final EventChannel _eventChannel;

  late final Stream<RobotEvent> _events = _eventChannel
      .receiveBroadcastStream()
      .map((raw) => RobotEvent.fromMap(raw as Map<Object?, Object?>))
      .where((event) => event != null)
      .cast<RobotEvent>();

  @override
  Stream<RobotEvent> get events => _events;

  @override
  Future<bool> isReady() async =>
      await _method.invokeMethod<bool>('isReady') ?? false;

  @override
  Future<List<RobotSequence>> getSequences({required String tag}) async {
    final raw =
        await _method.invokeListMethod<Map<Object?, Object?>>('getSequences', {
          'tags': [tag],
        }) ??
        const [];
    // temi가 태그를 거르지 못하는 경우를 대비해 한 번 더 거른다.
    return [
      for (final map in raw)
        if (RobotSequence.fromMap(map) case final s when s.tags.contains(tag))
          s,
    ];
  }

  @override
  Future<List<RobotMap>> getMaps() async {
    final raw =
        await _method.invokeListMethod<Map<Object?, Object?>>('getMaps') ??
        const [];
    return [for (final map in raw) RobotMap.fromMap(map)];
  }

  @override
  Future<void> loadMap(String mapId) =>
      _method.invokeMethod('loadMap', {'id': mapId});

  @override
  Future<RobotZoneMap> getZoneMap() async {
    try {
      final raw = await _method.invokeMapMethod<Object?, Object?>('getZoneMap');
      return raw == null ? RobotZoneMap.empty : RobotZoneMap.fromMap(raw);
    } on Object {
      return RobotZoneMap.empty;
    }
  }

  @override
  Future<String> describeMaps() async =>
      await _method.invokeMethod<String>('describeMaps') ?? '';

  @override
  Future<void> playSequence(String id) =>
      _method.invokeMethod('playSequence', {'id': id});

  @override
  Future<void> stopSequence() => _method.invokeMethod('stopSequence');

  @override
  Future<void> speak(String text) =>
      _method.invokeMethod('speak', {'text': text});

  @override
  Future<void> cancelSpeech() => _method.invokeMethod('cancelAllTtsRequests');

  @override
  Future<void> askQuestion(String text) =>
      _method.invokeMethod('askQuestion', {'text': text});

  @override
  Future<void> finishConversation() =>
      _method.invokeMethod('finishConversation');

  @override
  Future<void> setGoToSpeed(RobotSpeed speed) =>
      _method.invokeMethod('setGoToSpeed', {'level': speed.name});

  @override
  Future<void> setTtsVoice({
    required bool male,
    required double speed,
    required int pitch,
    required int volume,
  }) => _method.invokeMethod('setTtsVoice', {
    'gender': male ? 'male' : 'female',
    'speed': speed,
    'pitch': pitch,
    'volume': volume,
  });

  @override
  Future<void> exitApp({bool resetHome = false}) =>
      _method.invokeMethod('exitApp', {'resetHome': resetHome});

  @override
  Future<void> dispose() async {}
}
