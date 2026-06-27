import 'package:flutter/foundation.dart';

/// 播放模式：严格区分主视频和广告视频
enum PlaybackMode {
  /// 空闲，未加载任何视频
  idle,
  /// 正在播放主视频
  mainVideo,
  /// 正在播放广告视频
  adVideo,
}

/// 播放器状态（不可变）
@immutable
class PlayerState {
  final PlaybackMode mode;

  /// 当前播放视频路径（空字符串表示无）
  final String currentVideoPath;

  /// 当前播放视频标题
  final String currentVideoTitle;

  /// 当前播放位置
  final Duration position;

  /// 视频总时长
  final Duration duration;

  /// 是否正在播放
  final bool isPlaying;

  /// 主视频累计播放时间
  final Duration accumulatedPlayTime;

  /// 广告插播间隔阈值
  final Duration adInterval;

  /// 每次触发广告时连续播放的广告数量
  final int adCount;

  /// 当前广告连播中的序号（从 1 开始，0 表示非广告状态）
  final int currentAdIndex;

  /// 广告视频路径列表
  final List<String> adVideoPaths;

  /// 是否正在执行广告插播流程（防止重入）
  final bool isAdInserting;

  /// 状态消息（空字符串表示无消息）
  final String message;

  /// 播放器是否已初始化完成
  final bool isInitialized;

  const PlayerState({
    this.mode = PlaybackMode.idle,
    this.currentVideoPath = '',
    this.currentVideoTitle = '',
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isPlaying = false,
    this.accumulatedPlayTime = Duration.zero,
    this.adInterval = const Duration(seconds: 1800),
    this.adCount = 1,
    this.currentAdIndex = 0,
    this.adVideoPaths = const [],
    this.isAdInserting = false,
    this.message = '',
    this.isInitialized = false,
  });

  /// 距离下一次广告插播的剩余时间
  Duration get remainingUntilAd {
    final remaining = adInterval - accumulatedPlayTime;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// 广告插播进度（0.0 ~ 1.0）
  double get adProgress {
    if (adInterval.inSeconds == 0) return 0.0;
    return (accumulatedPlayTime.inSeconds / adInterval.inSeconds)
        .clamp(0.0, 1.0);
  }

  PlayerState copyWith({
    PlaybackMode? mode,
    String? currentVideoPath,
    String? currentVideoTitle,
    Duration? position,
    Duration? duration,
    bool? isPlaying,
    Duration? accumulatedPlayTime,
    Duration? adInterval,
    int? adCount,
    int? currentAdIndex,
    List<String>? adVideoPaths,
    bool? isAdInserting,
    String? message,
    bool? isInitialized,
  }) {
    return PlayerState(
      mode: mode ?? this.mode,
      currentVideoPath: currentVideoPath ?? this.currentVideoPath,
      currentVideoTitle: currentVideoTitle ?? this.currentVideoTitle,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isPlaying: isPlaying ?? this.isPlaying,
      accumulatedPlayTime: accumulatedPlayTime ?? this.accumulatedPlayTime,
      adInterval: adInterval ?? this.adInterval,
      adCount: adCount ?? this.adCount,
      currentAdIndex: currentAdIndex ?? this.currentAdIndex,
      adVideoPaths: adVideoPaths ?? this.adVideoPaths,
      isAdInserting: isAdInserting ?? this.isAdInserting,
      message: message ?? this.message,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}
