# PasteClone - Mac 剪贴板管理工具

一款类似 [Paste](https://pasteapp.io/) 的 Mac 原生剪贴板管理应用，使用 Swift + SwiftUI 开发。

## 功能特性

### 核心功能
- **剪贴板历史记录** - 自动监控并保存所有复制的内容
- **可视化卡片时间线** - 以水平滚动的卡片形式展示剪贴板历史
- **智能内容识别** - 自动识别文本、URL、图片等内容类型
- **全文搜索** - 快速搜索剪贴板历史中的内容
- **内容过滤** - 按类型（文本/图片/链接）过滤显示
- **收藏夹 (Pinboards)** - 创建自定义收藏夹，保存常用内容
- **快速粘贴** - 双击卡片或使用 ⌘+数字 快速粘贴
- **纯文本粘贴** - 右键菜单支持去除格式粘贴
- **暂停/恢复** - 临时暂停剪贴板监控
- **应用排除** - 排除特定应用（如密码管理器）的内容

### UI 特性
- 从屏幕底部滑出的浮动面板
- 毛玻璃背景效果
- 卡片悬停动画效果
- 来源应用图标显示
- 相对时间显示
- 字符计数/文件大小显示
- 亮色/暗色模式自适应
- 可调整面板大小

### 快捷键
| 快捷键 | 功能 |
|--------|------|
| ⇧⌘V | 打开/关闭剪贴板历史面板 |
| ⌘1-9 | 快速粘贴对应位置的项目 |
| Esc | 关闭面板 |
| 双击卡片 | 粘贴该项目 |
| 右键 | 显示上下文菜单 |

## 系统要求

- macOS 13.0 (Ventura) 或更高版本
- Swift 5.9+
- Apple Silicon 或 Intel Mac

## 构建和运行

### 方式一：使用启动脚本
```bash
cd ~/Desktop/PasteClone
./run.sh
```

### 方式二：手动构建
```bash
cd ~/Desktop/PasteClone
swift build -c release
./build.sh  # 创建 .app bundle
open PasteClone.app
```

### 方式三：调试模式
```bash
cd ~/Desktop/PasteClone
swift build
.build/arm64-apple-macosx/debug/PasteClone
```

## 使用说明

1. **启动应用** - 运行后会在菜单栏显示剪贴板图标
2. **复制内容** - 正常使用 ⌘C 复制，应用会自动记录
3. **查看历史** - 按 ⇧⌘V 或点击菜单栏图标打开面板
4. **粘贴内容** - 双击卡片或使用 ⌘+数字快速粘贴
5. **搜索** - 在搜索框中输入关键词搜索历史
6. **收藏** - 右键点击卡片，选择"添加到收藏夹"
7. **暂停** - 右键菜单栏图标选择"暂停监控"

## 数据存储

- 剪贴板历史保存在 `~/Library/Application Support/PasteClone/clipboard_history.json`
- 收藏夹数据保存在 `~/Library/Application Support/PasteClone/pinboards.json`
- 设置保存在 UserDefaults 中

## 项目结构

```
PasteClone/
├── Package.swift              # Swift Package 配置
├── Info.plist                 # 应用信息配置
├── build.sh                   # 构建脚本
├── run.sh                     # 启动脚本
├── README.md                  # 说明文档
├── Sources/PasteClone/
│   ├── PasteCloneApp.swift    # 应用入口和 AppDelegate
│   ├── Models/
│   │   ├── ClipboardItem.swift # 剪贴板项目模型
│   │   └── Pinboard.swift     # 收藏夹模型
│   ├── Managers/
│   │   ├── ClipboardManager.swift  # 剪贴板管理核心
│   │   └── SettingsManager.swift   # 设置管理
│   └── Views/
│       ├── FloatingPanel.swift     # 浮动面板窗口
│       ├── MainContentView.swift   # 主内容视图
│       ├── ClipboardCardView.swift # 卡片组件
│       ├── NewPinboardView.swift   # 新建收藏夹
│       └── SettingsView.swift      # 设置界面
└── PasteClone.app/            # 构建产物
```

## 权限说明

应用可能需要以下权限才能完整工作：
- **辅助功能权限** - 用于模拟 ⌘V 粘贴操作（系统设置 > 隐私与安全性 > 辅助功能）
- **输入监控权限** - 用于全局快捷键 ⇧⌘V（系统设置 > 隐私与安全性 > 输入监控）

## 许可证

MIT License
