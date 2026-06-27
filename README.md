# RetroAD Video Player

一款基于 Flutter 开发的桌面视频播放器（Windows / macOS），核心功能是播放本地视频，并在累计播放达到配置时间（默认 30 分钟）后自动插播指定文件夹内的随机广告视频。

## 技术栈

| 组件 | 技术 |
|------|------|
| 框架 | Flutter (Stable) |
| 播放内核 | media_kit (libmpv) |
| 状态管理 | Riverpod (StateNotifier) |
| 文件选择 | file_picker |
| 配置管理 | path_provider + JSON |

## 项目结构

```
lib/
├── main.dart                          # 入口，MediaKit 初始化
├── config/
│   └── app_config.dart                # 配置模型 + 配置文件读写服务
├── services/
│   └── ad_scanner_service.dart        # 广告文件夹扫描服务
├── state/
│   ├── player_state.dart              # 播放器状态模型 + PlaybackMode 枚举
│   └── player_notifier.dart           # 核心播放器控制器 (StateNotifier)
└── ui/
    ├── player_screen.dart             # 主界面
    └── widgets/
        ├── ad_overlay.dart            # 广告播放横幅
        └── stats_sidebar.dart         # 统计面板 + 设置
```

## 核心逻辑

### 播放模式

严格区分两种播放状态：

- **`PlaybackMode.mainVideo`** — 播放用户选择的主视频，此状态下累加播放时间
- **`PlaybackMode.adVideo`** — 播放广告视频，此状态下不累加时间，禁用用户控制

### 累计计时器

- 每秒 tick 一次
- 仅当 `player.playing == true` 且 `mode == mainVideo` 时累加
- 累计时间达到 `adInterval`（默认 1800 秒）时触发广告

### 视频切换流程

```
主视频播放中 (累计计时)
        │
        ▼  累计达阈值
┌─── Step 1: 中断 ──────────────────┐
│  保存 currentPosition             │
│  切换 mode → adVideo              │
└───────────────────────────────────┘
        │
        ▼
┌─── Step 2: 播放广告 ──────────────┐
│  随机选择广告视频                  │
│  player.open(adMedia)             │
│  player.play()                    │
│  禁用控制条                       │
└───────────────────────────────────┘
        │
        ▼  监听 completed stream
┌─── Step 3: 恢复 ──────────────────┐
│  player.open(mainMedia, play:false)│
│  player.seek(savedPosition)       │
│  player.play()                    │
│  切换 mode → mainVideo            │
│  重置累计计时器                    │
└───────────────────────────────────┘
```

## 配置文件

应用启动时在 Documents 目录创建 `config.json`：

```json
{
  "adIntervalSeconds": 1800,
  "adFileExtensions": [".mp4", ".mov", ".avi"],
  "adsFolderName": "Ads"
}
```

- `adIntervalSeconds` — 广告插播间隔（秒），可在 UI 侧栏修改
- `adFileExtensions` — 支持的广告视频格式
- `adsFolderName` — 广告文件夹名称

## 使用方法

### 运行

```bash
# macOS
flutter run -d macos

# Windows
flutter run -d windows
```

### 构建

```bash
# macOS
flutter build macos

# Windows
flutter build windows
```

### 操作流程

1. 启动应用，自动在 Documents 目录创建 `Ads` 文件夹和 `config.json`
2. 将广告视频（.mp4 / .mov / .avi）放入 `Ads` 文件夹
3. 点击右上角文件夹图标选择主视频
4. 播放过程中累计计时，达到阈值自动插播广告
5. 广告播放完毕后自动恢复主视频到原进度
6. 可在右侧侧栏修改广告间隔时间、重新扫描广告、打开 Ads 文件夹
