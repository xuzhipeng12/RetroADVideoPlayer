import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../state/player_state.dart';
import '../../state/player_notifier.dart';

/// 设置对话框：广告间隔设置 + 广告文件夹管理
class SettingsDialog extends StatefulWidget {
  final PlayerState state;
  final PlayerNotifier notifier;

  const SettingsDialog({
    super.key,
    required this.state,
    required this.notifier,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late TextEditingController _intervalController;
  late TextEditingController _intervalMinutesController;
  late TextEditingController _adCountController;

  @override
  void initState() {
    super.initState();
    final seconds = widget.state.adInterval.inSeconds;
    _intervalController = TextEditingController(text: seconds.toString());
    _intervalMinutesController = TextEditingController(
      text: (seconds / 60).toStringAsFixed(0),
    );
    _adCountController = TextEditingController(
      text: widget.state.adCount.toString(),
    );
  }

  @override
  void dispose() {
    _intervalController.dispose();
    _intervalMinutesController.dispose();
    _adCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final notifier = widget.notifier;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.settings, size: 24),
          SizedBox(width: 10),
          Text('设置'),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── 广告间隔设置 ───
            _sectionLabel('广告间隔'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildNumberField(
                    controller: _intervalMinutesController,
                    label: '分钟',
                    onChanged: (value) {
                      final minutes = int.tryParse(value) ?? 0;
                      final seconds = minutes * 60;
                      _intervalController.text = seconds.toString();
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('或'),
                ),
                Expanded(
                  child: _buildNumberField(
                    controller: _intervalController,
                    label: '秒',
                    onChanged: (value) {
                      final seconds = int.tryParse(value) ?? 0;
                      _intervalMinutesController.text =
                          (seconds ~/ 60).toString();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '默认：1800 秒（30 分钟）。配置文件保存在应用文档目录。',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 24),

            // ─── 广告连播数量 ───
            _sectionLabel('广告连播数量'),
            const SizedBox(height: 8),
            SizedBox(
              width: 120,
              child: _buildNumberField(
                controller: _adCountController,
                label: '个数',
                onChanged: (_) {},
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '每次触发广告时连续播放的广告数量。'
              '若广告文件不足将循环播放。',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 24),

            // ─── 广告文件夹 ───
            _sectionLabel('广告文件夹'),
            const SizedBox(height: 8),
            _infoRow('已发现广告视频', '${state.adVideoPaths.length} 个'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await notifier.rescanAds();
                    },
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('重新扫描'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => notifier.openAdsFolder(),
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: const Text('打开文件夹'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '支持格式：.mp4 / .mov / .avi',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            final seconds = int.tryParse(_intervalController.text);
            if (seconds != null && seconds > 0) {
              notifier.updateAdInterval(seconds);
            }
            final adCount = int.tryParse(_adCountController.text);
            if (adCount != null && adCount >= 1) {
              notifier.updateAdCount(adCount);
            }
            Navigator.of(context).pop();
          },
          child: const Text('保存'),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.amber.shade300,
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required String label,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      onChanged: onChanged,
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
