import 'package:flutter_test/flutter_test.dart';

import 'package:retro_ad_video_player/config/app_config.dart';
import 'package:retro_ad_video_player/state/player_state.dart';

void main() {
  group('AppConfig', () {
    test('default values are correct', () {
      const config = AppConfig();
      expect(config.adIntervalSeconds, 1800);
      expect(config.adFileExtensions, ['.mp4', '.mov', '.avi']);
      expect(config.adsFolderName, 'Ads');
    });

    test('fromJson parses correctly', () {
      final config = AppConfig.fromJson({
        'adIntervalSeconds': 600,
        'adFileExtensions': ['.mp4', '.mkv'],
        'adsFolderName': 'MyAds',
      });
      expect(config.adIntervalSeconds, 600);
      expect(config.adFileExtensions, ['.mp4', '.mkv']);
      expect(config.adsFolderName, 'MyAds');
    });

    test('fromJson falls back to defaults for missing fields', () {
      final config = AppConfig.fromJson({});
      expect(config.adIntervalSeconds, 1800);
      expect(config.adFileExtensions, ['.mp4', '.mov', '.avi']);
    });

    test('toJson round-trips correctly', () {
      const original = AppConfig(adIntervalSeconds: 300);
      final json = original.toJson();
      final restored = AppConfig.fromJson(json);
      expect(restored.adIntervalSeconds, 300);
    });

    test('copyWith updates only specified fields', () {
      const original = AppConfig();
      final updated = original.copyWith(adIntervalSeconds: 120);
      expect(updated.adIntervalSeconds, 120);
      expect(updated.adFileExtensions, original.adFileExtensions);
    });
  });

  group('PlayerState', () {
    test('default values are correct', () {
      const state = PlayerState();
      expect(state.mode, PlaybackMode.idle);
      expect(state.isPlaying, false);
      expect(state.accumulatedPlayTime, Duration.zero);
      expect(state.adInterval, const Duration(seconds: 1800));
      expect(state.adVideoPaths, isEmpty);
      expect(state.isAdInserting, false);
      expect(state.isInitialized, false);
    });

    test('remainingUntilAd calculates correctly', () {
      const state = PlayerState(
        accumulatedPlayTime: Duration(seconds: 300),
        adInterval: Duration(seconds: 1800),
      );
      expect(state.remainingUntilAd, const Duration(seconds: 1500));
    });

    test('remainingUntilAd clamps to zero when exceeded', () {
      const state = PlayerState(
        accumulatedPlayTime: Duration(seconds: 2000),
        adInterval: Duration(seconds: 1800),
      );
      expect(state.remainingUntilAd, Duration.zero);
    });

    test('adProgress calculates correctly', () {
      const state = PlayerState(
        accumulatedPlayTime: Duration(seconds: 900),
        adInterval: Duration(seconds: 1800),
      );
      expect(state.adProgress, 0.5);
    });

    test('adProgress clamps between 0 and 1', () {
      const exceeded = PlayerState(
        accumulatedPlayTime: Duration(seconds: 3000),
        adInterval: Duration(seconds: 1800),
      );
      expect(exceeded.adProgress, 1.0);
    });

    test('copyWith updates correctly', () {
      const original = PlayerState();
      final updated = original.copyWith(
        mode: PlaybackMode.mainVideo,
        isPlaying: true,
        accumulatedPlayTime: const Duration(seconds: 60),
      );
      expect(updated.mode, PlaybackMode.mainVideo);
      expect(updated.isPlaying, true);
      expect(updated.accumulatedPlayTime, const Duration(seconds: 60));
      // Unchanged fields
      expect(updated.adInterval, original.adInterval);
    });
  });
}
