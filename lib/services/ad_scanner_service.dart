import 'dart:io';
import 'package:path/path.dart' as p;

/// 广告扫描服务：扫描指定文件夹内的广告视频文件
class AdScannerService {
  /// 扫描 [adsDir] 内所有扩展名匹配 [extensions] 的视频文件
  /// 返回文件绝对路径列表
  Future<List<String>> scanAds(
    Directory adsDir,
    List<String> extensions,
  ) async {
    final result = <String>[];
    if (!await adsDir.exists()) return result;

    try {
      final entities = adsDir.listSync(recursive: false);
      for (final entity in entities) {
        if (entity is File) {
          final ext = p.extension(entity.path).toLowerCase();
          if (extensions.contains(ext)) {
            result.add(entity.absolute.path);
          }
        }
      }
    } catch (e) {
      // 忽略扫描错误
    }

    return result;
  }
}
