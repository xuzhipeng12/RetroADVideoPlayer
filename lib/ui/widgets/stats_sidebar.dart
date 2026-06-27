import 'package:flutter/material.dart';

import '../../state/player_state.dart';

/// 右侧状态信息侧栏（仅展示状态，设置已移至菜单栏）
class StatsSidebar extends StatelessWidget {
  final PlayerState state;

  const StatsSidebar({
    super.key,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1E1E1E),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ─── 播放状态 ───
          _sectionTitle(context, '播放状态'),
          _infoRow(context, '模式', _modeLabel(state.mode)),
          _infoRow(context, '播放中', state.isPlaying ? '是' : '否'),
          _infoRow(
            context,
            '当前视频',
            state.currentVideoTitle.isEmpty ? '—' : state.currentVideoTitle,
          ),
          _infoRow(context, '播放位置', _formatDuration(state.position)),
          _infoRow(
            context,
            '总时长',
            state.duration.inSeconds > 0
                ? _formatDuration(state.duration)
                : '—',
          ),

          const SizedBox(height: 24),

          // ─── 广告计时器 ───
          _sectionTitle(context, '广告计时'),
          _infoRow(context, '已累计', _formatDuration(state.accumulatedPlayTime)),
          _infoRow(context, '间隔阈值', _formatDuration(state.adInterval)),
          _infoRow(context, '连播数量', '${state.adCount} 个'),
          if (state.mode == PlaybackMode.adVideo && state.adCount > 1)
            _infoRow(
              context,
              '广告进度',
              '${state.currentAdIndex}/${state.adCount}',
              highlight: true,
            ),
          _infoRow(
            context,
            '距下次广告',
            _formatDuration(state.remainingUntilAd),
            highlight: true,
          ),
          const SizedBox(height: 10),
          // 进度条
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: state.adProgress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(
                state.mode == PlaybackMode.adVideo
                    ? Colors.amber
                    : Colors.blue,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '已达成 ${(state.adProgress * 100).toStringAsFixed(1)}%',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 24),

          // ─── 广告视频统计 ───
          _sectionTitle(context, '广告视频'),
          _infoRow(context, '已发现', '${state.adVideoPaths.length} 个'),
          if (state.adVideoPaths.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '提示：点击菜单栏"设置"按钮，将广告视频放入 Ads 文件夹后重新扫描。',
                style: TextStyle(
                  color: Colors.amber.shade200.withValues(alpha: 0.7),
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
      style: TextStyle(
          color: Colors.amber.shade300,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _infoRow(BuildContext context, String label, String value,
      {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: highlight ? Colors.amber.shade200 : Colors.white,
                fontSize: 13,
                fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _modeLabel(PlaybackMode mode) {
    switch (mode) {
      case PlaybackMode.idle:
        return '空闲';
      case PlaybackMode.mainVideo:
        return '主视频';
      case PlaybackMode.adVideo:
        return '广告';
    }
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    if (hours > 0) {
      return '$hours时$minutes分$seconds秒';
    }
    return '$minutes分$seconds秒';
  }
}
