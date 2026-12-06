import 'dart:typed_data';

import 'package:dsh_app/speech/deepseek_speech.dart';
import 'package:dsh_app/speech/speech_settings.dart';
import 'package:dsh_app/speech/voice_cloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('the local ASR receives the configured model and WAV', () async {
    final recognizer = OpenAiVoiceCloud(
      const CloudAsrSettings(base: 'https://10.0.0.2/v1', model: 'qwen3-asr', key: 'test-key'),
      () => MockClient((request) async {
        expect(request.url.toString(), 'https://10.0.0.2/v1/audio/transcriptions');
        expect(request.headers['authorization'], 'Bearer test-key');
        expect(request.body, contains('qwen3-asr'));
        expect(request.body, contains('speech.wav'));
        return http.Response('{"text":"local transcript"}', 200);
      }),
    );
    expect(await recognizer.transcribe(Uint8List(44)), 'local transcript');
  });

  test('a configured public ASR receives the audio and cannot redirect the request', () async {
    final recognizer = OpenAiVoiceCloud(
      const CloudAsrSettings(base: 'https://example.invalid/v1?tenant=voice', model: 'asr', key: 'test-key'),
      () => MockClient((request) async {
        expect(request.url.toString(), 'https://example.invalid/v1/audio/transcriptions?tenant=voice');
        expect(request.followRedirects, isFalse);
        expect(request.headers['authorization'], 'Bearer test-key');
        return http.Response('{"text":"transcribed"}', 200);
      }),
    );
    expect(await recognizer.transcribe(Uint8List(44)), 'transcribed');
  });

  test('a public ASR cannot receive credentials over cleartext HTTP', () async {
    final recognizer = OpenAiVoiceCloud(
      const CloudAsrSettings(base: 'http://example.invalid/v1', model: 'qwen3-asr', key: 'test-key'),
      () => throw StateError('must not create a client'),
    );
    await expectLater(
      recognizer.transcribe(Uint8List(44)),
      throwsA(isA<DeepSeekSpeechError>().having((error) => error.failure, 'failure', DeepSeekSpeechFailure.insecure)),
    );
  });
}
