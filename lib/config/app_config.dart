import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 应用配置模型，对应 config.json
class AppConfig {
  /// 广告插播间隔（秒），默认 1800 秒 = 30 分钟
  final int adIntervalSeconds;

  /// 每次触发广告时连续播放的广告数量，默认 1 个
  final int adCount;

  /// 支持的广告视频扩展名
  final List<String> adFileExtensions;

  /// 广告文件夹名称
  final String adsFolderName;

  const AppConfig({
    this.adIntervalSeconds = 1800,
    this.adCount = 1,
    this.adFileExtensions = const ['.mp4', '.mov', '.avi'],
    this.adsFolderName = 'Ads',
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      adIntervalSeconds: json['adIntervalSeconds'] as int? ?? 1800,
      adCount: (json['adCount'] as int?) ?? 1,
      adFileExtensions: (json['adFileExtensions'] as List<dynamic>?)
              ?.map((e) => e.toString().toLowerCase())
              .toList() ??
          const ['.mp4', '.mov', '.avi'],
      adsFolderName: json['adsFolderName'] as String? ?? 'Ads',
    );
  }

  Map<String, dynamic> toJson() => {
        'adIntervalSeconds': adIntervalSeconds,
        'adCount': adCount,
        'adFileExtensions': adFileExtensions,
        'adsFolderName': adsFolderName,
      };

  AppConfig copyWith({
    int? adIntervalSeconds,
    int? adCount,
    List<String>? adFileExtensions,
    String? adsFolderName,
  }) {
    return AppConfig(
      adIntervalSeconds: adIntervalSeconds ?? this.adIntervalSeconds,
      adCount: adCount ?? this.adCount,
      adFileExtensions: adFileExtensions ?? this.adFileExtensions,
      adsFolderName: adsFolderName ?? this.adsFolderName,
    );
  }
}

/// 配置文件服务：负责在应用文档目录读写 config.json，并管理 Ads 文件夹
class ConfigService {
  static const _configFileName = 'config.json';

  Future<File> _getConfigFile() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, _configFileName));
  }

  /// 加载配置，若不存在则创建默认配置
  Future<AppConfig> loadConfig() async {
    try {
      final file = await _getConfigFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        return AppConfig.fromJson(json);
      } else {
        final config = const AppConfig();
        await saveConfig(config);
        return config;
      }
    } catch (e) {
      // 配置文件损坏时回退到默认值
      return const AppConfig();
    }
  }

  /// 保存配置到文件
  Future<void> saveConfig(AppConfig config) async {
    try {
      final file = await _getConfigFile();
      const encoder = JsonEncoder.withIndent('  ');
      await file.writeAsString(encoder.convert(config.toJson()));
    } catch (e) {
      // 忽略写入错误
    }
  }

  /// 获取或创建 Ads 文件夹
  Future<Directory> getAdsFolder(String adsFolderName) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final adsDir = Directory(p.join(docsDir.path, adsFolderName));
    if (!await adsDir.exists()) {
      await adsDir.create(recursive: true);
    }
    return adsDir;
  }

  /// 获取配置文件所在目录路径（用于 UI 展示）
  Future<String> getConfigDirPath() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return docsDir.path;
  }
}
