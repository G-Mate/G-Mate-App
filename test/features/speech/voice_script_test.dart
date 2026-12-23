import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/place/domain/place.dart';
import 'package:g_mate/features/speech/domain/voice_script.dart';
import 'package:g_mate/features/speech/presentation/voice_scripts.dart';
import 'package:g_mate/features/tour/domain/tour.dart';

const _places = [
  Place(key: 'seq-principal', name: '교장실'),
  Place(key: 'seq-health', name: '보건실'),
];

const _tours = [
  Tour(key: 'seq-first', name: '첫 방문 코스', description: '대표 장소를 둘러봐요'),
  Tour(key: 'seq-full', name: '1층 한 바퀴'),
];

void main() {
  test('띄어쓰기와 문장 부호가 달라도 명령을 알아듣는다', () {
    final script = VoiceScripts.placeConfirm(_places.first);
    expect(script.match('안내시작')?.id, VoiceScripts.startCommand);
    expect(script.match('안내 시작해 줘!')?.id, VoiceScripts.startCommand);
    expect(script.match('음 취소할게요.')?.id, VoiceScripts.cancelCommand);
    expect(script.match('배고파'), isNull);
    expect(script.match('   '), isNull);
  });

  test('장소 이름을 말하면 그 장소를 고른다', () {
    final script = VoiceScripts.placeSelect(_places);
    expect(script.match('교장실로 가 줘')?.id, 'place:seq-principal');
    expect(script.match('보건실 어디야')?.id, 'place:seq-health');
    expect(script.match('장소 목록 알려 줘')?.id, VoiceScripts.listCommand);
  });

  test('여러 명령이 맞으면 가장 긴 말이 맞은 명령을 고른다', () {
    const script = VoiceScript(
      commands: [
        VoiceCommand('short', ['중지']),
        VoiceCommand('long', ['안내 중지']),
      ],
    );
    expect(script.match('안내 중지')?.id, 'long');
    expect(script.match('중지')?.id, 'short');
  });

  test('홈에서는 메뉴 이름으로 메뉴를 고른다', () {
    final script = VoiceScripts.home;
    expect(script.match('길찾기')?.id, VoiceScripts.guideCommand);
    expect(script.match('학교 투어 할래')?.id, VoiceScripts.tourCommand);
    expect(script.match('학교 소개 해 줘')?.id, VoiceScripts.overviewCommand);
  });

  test('투어 코스 선택에서는 코스 이름이나 코스 목록을 알아듣는다', () {
    final script = VoiceScripts.tourSelect(_tours, _tours.first);
    expect(script.intro.last.text, VoiceScripts.tourCard(_tours.first));
    expect(script.match('첫 방문 코스로 할게')?.id, 'tour:seq-first');
    expect(script.match('1층 한 바퀴')?.id, 'tour:seq-full');
    expect(script.match('어떤 코스가 있어')?.id, VoiceScripts.listCommand);
  });

  test('코스 확인에서는 투어 시작과 다른 코스를 알아듣는다', () {
    final script = VoiceScripts.tourConfirm(_tours.first);
    expect(script.match('투어 시작해 줘')?.id, VoiceScripts.startCommand);
    expect(script.match('다른 코스 볼래')?.id, VoiceScripts.cancelCommand);
  });

  test('투어 중에는 투어 중지를 알아듣는다', () {
    expect(
      VoiceScripts.tourMoving.match('투어 중지')?.id,
      VoiceScripts.stopCommand,
    );
  });

  group('최소 문구 길이', () {
    const script = VoiceScript(
      commands: [
        VoiceCommand('cancel', ['취소']),
        VoiceCommand('stop', ['안내 중지']),
      ],
    );

    test('짧은 문구는 들린 말 전체가 그 문구일 때만 맞는다', () {
      expect(script.match('취소', minPhraseLength: 3)?.id, 'cancel');
      expect(script.match('취소.', minPhraseLength: 3)?.id, 'cancel');
      expect(script.match(' 취 소 ', minPhraseLength: 3)?.id, 'cancel');
      expect(script.match('음 취소할게요', minPhraseLength: 3), isNull);
    });

    test('길이가 기준 이상이면 포함만 되어도 맞는다 (경계: 같으면 포함 일치)', () {
      expect(script.match('안내 중지해 줘', minPhraseLength: 4)?.id, 'stop');
      expect(script.match('음 취소할게요', minPhraseLength: 2)?.id, 'cancel');
      expect(script.match('안내 중지해 줘', minPhraseLength: 5), isNull);
    });

    test('기준이 1이면 지금까지처럼 포함만 되어도 맞는다', () {
      expect(script.match('음 취소할게요')?.id, 'cancel');
    });

    test('긴 문구 우선은 그대로다', () {
      const s = VoiceScript(
        commands: [
          VoiceCommand('short', ['중지']),
          VoiceCommand('long', ['안내 중지']),
        ],
      );
      expect(s.match('안내 중지', minPhraseLength: 3)?.id, 'long');
      expect(s.match('중지', minPhraseLength: 3)?.id, 'short');
    });
  });
}
