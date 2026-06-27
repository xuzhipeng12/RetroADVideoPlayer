import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

import '../config/app_config.dart';
import '../services/ad_scanner_service.dart';
import 'player_state.dart';

// ─── Providers ───────────────────────────────────────────────

final configServiceProvider = Provider<ConfigService>((ref) {
  return ConfigService();
});

final adScannerServiceProvider = Provider<AdScannerService>((ref) {
  return AdScannerService();
});

final playerNotifierProvider =
    StateNotifierProvider<PlayerNotifier, PlayerState>((ref) {
  return PlayerNotifier(
    configService: ref.read(configServiceProvider),
    adScannerService: ref.read(adScannerServiceProvider),
  );
});

// ─── Player Notifier ─────────────────────────────────────────

/// 核心播放器控制器
///
/// 严格区分 [PlaybackMode.mainVideo] 和 [PlaybackMode.adVideo] 两种状态。
/// 仅在主视频播放时累加计时，达到阈值后自动插播广告，广告结束后恢复主视频。
class PlayerNotifier extends StateNotifier<PlayerState> {
  final ConfigService _configService;
  final AdScannerService _adScannerService;

  late final Player _player;
  late final VideoController controller;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<bool>? _completedSub;
  Timer? _accumulatorTimer;

  // ─── 广告恢复上下文 ───
  String _mainVideoPath = '';
  String _mainVideoTitle = '';
  Duration _savedPosition = Duration.zero;

  // ─── 广告连播队列 ───
  /// 本次广告插播待播放的广告路径队列
  List<String> _adQueue = [];

  AppConfig? _config;

  PlayerNotifier({
    required this._configService,
    required this._adScannerService,
  }) : super(const PlayerState()) {
    _init();
  }

  // ─── 初始化 ──────────────────────────────────────────────

  Future<void> _init() async {
    // 创建播放器与视频控制器
    _player = Player();
    controller = VideoController(_player);

    // 加载配置
    _config = await _configService.loadConfig();

    // 扫描广告文件夹
    final adsDir =
        await _configService.getAdsFolder(_config!.adsFolderName);
    final adPaths = await _adScannerService.scanAds(
      adsDir,
      _config!.adFileExtensions,
    );

    if (!mounted) return;

    state = state.copyWith(
      adInterval: Duration(seconds: _config!.adIntervalSeconds),
      adCount: _config!.adCount,
      adVideoPaths: adPaths,
      isInitialized: true,
    );

    // ─── 监听播放器流 ───
    _positionSub = _player.stream.position.listen((pos) {
      if (mounted && state.mode != PlaybackMode.idle) {
        state = state.copyWith(position: pos);
      }
    });

    _durationSub = _player.stream.duration.listen((dur) {
      if (mounted) {
        state = state.copyWith(duration: dur);
      }
    });

    _playingSub = _player.stream.playing.listen((playing) {
      if (mounted) {
        state = state.copyWith(isPlaying: playing);
      }
    });

    _completedSub = _player.stream.completed.listen((completed) {
      if (completed && mounted) {
        _handleCompletion();
      }
    });

    // ─── 启动累计计时器（每秒 tick）───
    _accumulatorTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _tick();
    });
  }

  // ─── 累计计时器逻辑 ──────────────────────────────────────

  void _tick() {
    if (!mounted) return;

    // 只有主视频正在播放时才累加时间
    if (_player.state.playing &&
        state.mode == PlaybackMode.mainVideo &&
        !state.isAdInserting) {
      final newAccumulated =
          state.accumulatedPlayTime + const Duration(seconds: 1);

      if (newAccumulated >= state.adInterval) {
        // 达到阈值，触发广告
        _triggerAd();
      } else {
        state = state.copyWith(accumulatedPlayTime: newAccumulated);
      }
    }
  }

  // ─── 广告插播流程 ────────────────────────────────────────

  /// Step 1 & 2: 中断主视频 → 播放广告（连播队列）
  Future<void> _triggerAd() async {
    // 没有广告视频时重置计时器并提示
    if (state.adVideoPaths.isEmpty) {
      state = state.copyWith(
        accumulatedPlayTime: Duration.zero,
        message: '未在广告文件夹中找到广告视频，计时器已重置。'
            '请将 .mp4/.mov/.avi 文件放入 Ads 文件夹。',
      );
      _clearMessageAfterDelay();
      return;
    }

    // ── Step 1: 中断 ──
    // 保存当前主视频播放位置
    _mainVideoPath = state.currentVideoPath;
    _mainVideoTitle = state.currentVideoTitle;
    _savedPosition = _player.state.position;

    // ── Step 2: 构建广告连播队列 ──
    // 根据配置的 adCount 生成随机广告队列（尽量不重复）
    final adCount = state.adCount.clamp(1, 999);
    final pool = List<String>.from(state.adVideoPaths);
    pool.shuffle(Random());
    // 若广告数量不足，允许循环取用
    _adQueue = List.generate(adCount, (i) => pool[i % pool.length]);

    // 播放第一个广告
    await _playNextAd();
  }

  /// 播放队列中的下一个广告
  Future<void> _playNextAd() async {
    if (_adQueue.isEmpty) {
      await _resumeMainVideo();
      return;
    }

    final adPath = _adQueue.removeAt(0);
    final adName = p.basename(adPath);
    final currentIndex = state.adCount - _adQueue.length;

    state = state.copyWith(
      mode: PlaybackMode.adVideo,
      isAdInserting: true,
      currentVideoPath: adPath,
      currentVideoTitle: adName,
      currentAdIndex: currentIndex,
      message: state.adCount > 1
          ? '正在播放广告（$currentIndex/${state.adCount}）：$adName'
          : '正在播放广告：$adName',
    );

    await _player.open(Media(Uri.file(adPath).toString()));
    await _player.play();
  }

  /// Step 3: 广告播放结束 → 恢复主视频
  Future<void> _handleCompletion() async {
    if (state.mode == PlaybackMode.adVideo) {
      // 队列中还有广告，继续播放下一个
      if (_adQueue.isNotEmpty) {
        await _playNextAd();
      } else {
        await _resumeMainVideo();
      }
    }
    // 主视频播放结束时不需要特殊处理，播放器会自动停止
  }

  Future<void> _resumeMainVideo() async {
    state = state.copyWith(
      mode: PlaybackMode.mainVideo,
      isAdInserting: false,
      currentVideoPath: _mainVideoPath,
      currentVideoTitle: _mainVideoTitle,
      accumulatedPlayTime: Duration.zero,
      currentAdIndex: 0,
      message: '正在恢复主视频...',
    );

    // 使用 Media 的 start 参数指定起始位置。
    // 这样 mpv 在加载媒体时直接设置起始播放点，
    // 避免了 open() 后立即 seek() 因媒体未加载完成而被忽略的问题。
    await _player.open(
      Media(
        Uri.file(_mainVideoPath).toString(),
        start: _savedPosition,
      ),
    );
    // 恢复播放
    await _player.play();

    _clearMessageAfterDelay();
  }

  // ─── 公开 API ────────────────────────────────────────────

  /// 打开主视频文件
  Future<void> openVideo(String path) async {
    if (state.isAdInserting) return; // 广告插播中不允许操作

    final title = p.basename(path);
    _mainVideoPath = path;
    _mainVideoTitle = title;

    state = state.copyWith(
      mode: PlaybackMode.mainVideo,
      currentVideoPath: path,
      currentVideoTitle: title,
      accumulatedPlayTime: Duration.zero,
      position: Duration.zero,
      message: '',
    );

    await _player.open(Media(Uri.file(path).toString()));
  }

  /// 播放 / 暂停切换
  void playPause() {
    if (state.mode == PlaybackMode.idle || state.isAdInserting) return;
    if (_player.state.playing) {
      _player.pause();
    } else {
      _player.play();
    }
  }

  /// 跳转到指定位置
  void seek(Duration position) {
    if (state.mode == PlaybackMode.idle || state.isAdInserting) return;
    _player.seek(position);
  }

  /// 设置音量 (0.0 ~ 100.0)
  void setVolume(double volume) {
    _player.setVolume(volume);
  }

  /// 重新扫描广告文件夹
  Future<void> rescanAds() async {
    final adsDir =
        await _configService.getAdsFolder(_config!.adsFolderName);
    final adPaths = await _adScannerService.scanAds(
      adsDir,
      _config!.adFileExtensions,
    );
    if (!mounted) return;
    state = state.copyWith(
      adVideoPaths: adPaths,
      message: '扫描完成：找到 ${adPaths.length} 个广告视频。',
    );
    _clearMessageAfterDelay();
  }

  /// 更新广告间隔时间并保存到配置文件
  Future<void> updateAdInterval(int seconds) async {
    if (seconds <= 0) return;
    _config = _config!.copyWith(adIntervalSeconds: seconds);
    await _configService.saveConfig(_config!);
    if (!mounted) return;
    state = state.copyWith(
      adInterval: Duration(seconds: seconds),
      message: '广告间隔已更新为 $seconds 秒'
          '（${(seconds / 60).toStringAsFixed(1)} 分钟）。',
    );
    _clearMessageAfterDelay();
  }

  /// 更新广告连播数量并保存到配置文件
  Future<void> updateAdCount(int count) async {
    if (count < 1) return;
    _config = _config!.copyWith(adCount: count);
    await _configService.saveConfig(_config!);
    if (!mounted) return;
    state = state.copyWith(
      adCount: count,
      message: '广告连播数量已更新为 $count 个。',
    );
    _clearMessageAfterDelay();
  }

  /// 在系统文件管理器中打开 Ads 文件夹
  Future<void> openAdsFolder() async {
    final adsDir =
        await _configService.getAdsFolder(_config!.adsFolderName);
    try {
      if (Platform.isMacOS) {
        await Process.run('open', [adsDir.path]);
      } else if (Platform.isWindows) {
        await Process.run('explorer', [adsDir.path]);
      }
    } catch (e) {
      // 忽略
    }
  }

  /// 获取配置目录路径（供 UI 展示）
  Future<String> getConfigDirPath() async {
    return _configService.getConfigDirPath();
  }

  /// 获取当前配置
  AppConfig? get currentConfig => _config;

  // ─── 辅助方法 ────────────────────────────────────────────

  void _clearMessageAfterDelay({Duration delay = const Duration(seconds: 4)}) {
    Future.delayed(delay, () {
      if (mounted) {
        state = state.copyWith(message: '');
      }
    });
  }

  @override
  void dispose() {
    _accumulatorTimer?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _completedSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
