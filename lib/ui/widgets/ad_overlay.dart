import 'package:flutter/material.dart';

/// 广告播放时的顶部横幅覆盖层
class AdOverlay extends StatelessWidget {
  const AdOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.amber.shade900.withValues(alpha: 0.9),
            Colors.amber.shade900.withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.campaign, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          const Text(
            '广告播放中',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          Text(
            '请稍候 — 视频即将恢复',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
