import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../state/player_state.dart';
import '../state/player_notifier.dart';
import 'widgets/stats_sidebar.dart';
import 'widgets/ad_overlay.dart';
import 'widgets/settings_dialog.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  bool _sidebarExpanded = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerNotifierProvider);
    final notifier = ref.read(playerNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.smart_display, size: 28),
            SizedBox(width: 10),
            Text(
              '复古广告视频播放器',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          // 广告播放中标签
          if (state.mode == PlaybackMode.adVideo)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.shade800,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.campaign, size: 16, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    '广告播放中',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          // 打开视频文件
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: '打开视频文件',
            onPressed: state.isAdInserting
                ? null
                : () => _pickVideoFile(notifier),
          ),
          // 设置按钮
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '设置',
            onPressed: () => _showSettingsDialog(state, notifier),
          ),
          // 侧栏折叠/展开
          IconButton(
            icon: Icon(_sidebarExpanded
                ? Icons.view_sidebar_rounded
                : Icons.view_sidebar_outlined),
            tooltip: _sidebarExpanded ? '收起侧栏' : '展开侧栏',
            onPressed: () {
              setState(() => _sidebarExpanded = !_sidebarExpanded);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: !state.isInitialized
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('正在初始化播放器...'),
                ],
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                // 窄屏时将侧栏放到下方
                if (constraints.maxWidth < 800) {
                  return Column(
                    children: [
                      Expanded(child: _buildVideoArea(state, notifier)),
                      if (_sidebarExpanded)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 240,
                          child: StatsSidebar(state: state),
                        ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: _buildVideoArea(state, notifier)),
                    // 折叠/展开动画
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      width: _sidebarExpanded ? 300 : 0,
                      child: _sidebarExpanded
                          ? StatsSidebar(state: state)
                          : const SizedBox.shrink(),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildVideoArea(PlayerState state, PlayerNotifier notifier) {
    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          // 视频播放组件
          Center(
            child: Video(
              controller: notifier.controller,
              // 广告播放时隐藏进度条（不可拖动跳过），主视频时显示完整控制条
              controls: state.mode == PlaybackMode.adVideo
                  ? _adVideoControls
                  : AdaptiveVideoControls,
              fill: Colors.black,
              fit: BoxFit.contain,
            ),
          ),

          // 广告模式覆盖层
          if (state.mode == PlaybackMode.adVideo)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AdOverlay(),
            ),

          // 未加载视频时的引导提示
          if (state.mode == PlaybackMode.idle)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.video_library_outlined,
                    size: 80,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '尚未加载视频',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '点击顶部栏的文件夹图标打开视频文件',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
            ),

          // 底部消息提示
          if (state.message.isNotEmpty)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    state.message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pickVideoFile(PlayerNotifier notifier) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );
    if (result != null && result.files.isNotEmpty) {
      final path = result.files.first.path;
      if (path != null) {
        await notifier.openVideo(path);
      }
    }
  }

  void _showSettingsDialog(PlayerState state, PlayerNotifier notifier) {
    showDialog(
      context: context,
      builder: (context) => SettingsDialog(
        state: state,
        notifier: notifier,
      ),
    );
  }

  /// 广告模式下的自定义控件：显示时间但隐藏进度条（不可拖动跳过）
  Widget _adVideoControls(VideoState videoState) {
    return MaterialDesktopVideoControlsTheme(
      normal: const MaterialDesktopVideoControlsThemeData(
        // 隐藏进度条，防止用户拖动跳过广告
        displaySeekBar: false,
        // 隐藏上/下一个按钮
        automaticallyImplySkipNextButton: false,
        automaticallyImplySkipPreviousButton: false,
      ),
      fullscreen: const MaterialDesktopVideoControlsThemeData(
        displaySeekBar: false,
        automaticallyImplySkipNextButton: false,
        automaticallyImplySkipPreviousButton: false,
      ),
      child: MaterialDesktopVideoControls(videoState),
    );
  }
}
