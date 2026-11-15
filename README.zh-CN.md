# 角落时钟 · Corner Time

[English](README.md) | **中文**

一个使用 **Swift + SwiftUI + AppKit** 编写的 macOS 原生菜单栏应用。时钟只在正在运行**原生全屏**应用的屏幕角落显示；普通桌面保持干净，不占用 Dock，鼠标可以直接穿过时钟。

- 系统要求：macOS 13.0 或更新版本
- 开源协议：GPL-3.0
- 构建要求：Xcode 15 / Swift 5.9 或更新版本
- 没有第三方依赖，运行时不需要网络

## 参考资料：

- 官网：https://cornertime.app/zh-CN

## 快速开始

```bash
# 构建发布版应用并打开
./scripts/build-app.sh
open "build/Corner Time.app"
```

或者构建调试版并直接打开设置窗口：

```bash
./scripts/run.sh
```

## 功能说明

### 仅全屏显示的角落时钟

时钟是覆盖在每块显示器上的无边框面板。只有当该显示器当前处于原生全屏空间时才会显示；普通桌面和仅仅最大化的窗口不显示。每块屏幕独立判断。

- 面板不激活应用、不会成为主窗口或键盘窗口，也不会抢焦点，所有点击都会穿透到下层应用。
- 面板加入所有空间、作为全屏辅助窗口显示、不随空间移动，并且不出现在窗口切换列表中。
- 可选的「置于应用之上」会把面板放到菜单栏层级之上；关闭时使用普通窗口层级。
- 原生全屏状态按屏幕读取空间类型与覆盖该屏幕的全屏窗口，包括分屏（Split View）。

### 菜单栏避让与鼠标经过隐藏

- **菜单栏出现时隐藏**（顶部角落）：菜单栏可见且与时钟重叠时隐藏；鼠标触到屏幕顶部边缘时也会隐藏。全屏状态下仍保留在屏幕上的菜单栏窗口同样会被识别。
- **鼠标经过时隐藏**：鼠标移到时钟上（含少量容差）时淡出。
- 显示与隐藏使用短暂的淡入淡出动画；系统开启「减弱动态效果」时直接切换。
- 刘海屏的顶部位置按顶部安全区计算，不会压在刘海上。

### 时间格式

「时间格式」页提供三种模式：

| 模式 | 行为 |
| --- | --- |
| **跟随系统** | 读取系统菜单栏时钟的日期、星期、12 / 24 小时制与秒数设置（并遵循系统的 12 / 24 小时制覆盖），语言与时区跟随系统。运行期间设置变化会自动同步。 |
| **预设格式** | 选择 24 小时制、显示秒数，以及四种日期样式：仅时间、月 / 日、星期 + 月 / 日、完整日期 + 星期。日期文字按所选语言本地化。 |
| **自定义格式** | 使用任意 Unicode 日期格式，例如 `EEE MMM d HH:mm:ss`；固定文字可用单引号包围。格式为空时回退到预设格式。 |

- **跟随系统** 模式把时钟对齐到右上角的系统时钟区域，锁定角落与间距，并固定置于应用之上；菜单栏可见时隐藏，全屏隐藏菜单栏后显示，与系统时钟行为一致。
- 预设与自定义格式在包含秒数或上午 / 下午标记时每秒刷新，否则精确在分钟边界刷新。
- 时间语言可跟随系统，或选择简体中文、繁体中文、英文、荷兰文、法文、德文、日文、韩文、俄文、西班牙文。
- 时区可跟随系统，或从常用时区列表中选择。

### 屏幕与应用位置

- 可为时钟选择默认屏幕角落：左上、右上、左下、右下。
- 在「显示器」页为每块屏幕单独调整水平与垂直间距（0–160 pt）。屏幕通过 UUID 识别，断开再连接后仍保留各自的设置。
- 支持**按应用设置位置**：选择应用后，为该应用在指定屏幕上单独设置角落与间距。同一个应用可以在不同屏幕使用不同位置。
- 分屏全屏时优先使用当前获得焦点的应用位置；否则由该屏幕最前方的全屏窗口决定。
- 没有单独设置的应用使用该屏幕的默认位置。点「恢复此应用的默认位置」可删除该应用的独立设置。

### 全屏应用排除

- 可添加任意数量的应用到排除名单；条目按 Bundle ID 保存，并显示应用图标与标识。
- 被排除的应用在某块屏幕全屏时，只隐藏该屏幕的时钟。
- 分屏全屏中，只要该屏幕上任一应用在名单内，就隐藏该屏时钟。
- 移除条目后立即恢复显示。

### 外观

- **字体家族**：SF Pro、SF Mono、SF Rounded。预设 / 自定义格式下还可搜索本机所有已安装字体家族并选择具体字形；字体不可用时回退到所选的 SF 字体。字号 10–48 pt；SF 家族可单独选择字重。
- **文字颜色**：系统颜色选择器，另提供四种常用颜色（白色、黑色、薄荷绿、暖黄色）。
- **不透明度**：20%–100%。
- **文字阴影**：开关、颜色、强度、模糊半径（0–20 pt）、水平 / 垂直偏移（±20 pt）。阴影只作用于文字，可与背景同时使用。面板会为阴影预留空间并按屏幕边缘裁剪外溢部分，调节阴影时文字位置不会跳动。
- **逐屏背景**：为某块屏幕开启圆角背景，选择颜色与透明度，或恢复默认颜色。默认颜色在文字预设为黑色时为 82% 白色，其他情况为 55% 黑色。

### 菜单栏与窗口行为

- 菜单栏图标反映当前状态：暂停时图标变淡，仍可点击。
- 菜单中可快速切换显示时钟、置于应用之上、时间格式模式、默认角落，以及打开设置和退出。
- 点击图标打开设置，也可使用 `⌘,`。设置窗口支持 `⌘W`、`⌘Q` 以及常规文本编辑快捷键。
- 关闭设置窗口会释放该窗口，角落时钟继续运行；重新打开应用或点击图标可再次打开设置。
- 启动第二个副本时会唤醒已有实例并显示其设置，不会产生第二个菜单栏图标。
- 登录时自动启动不会弹出设置窗口；启动参数 `--settings` 可强制打开。

### 登录启动

- 「登录 Mac 时启动」使用 `SMAppService`，必须从构建出的 `.app` 运行。
- 注册失败或系统要求批准时会在设置中提示，并提供打开 macOS 登录项设置的按钮。

### 设置保存

- 所有设置以 JSON 形式保存在 `UserDefaults` 的 `clock.preferences.v1` 中，启动时恢复。
- 读取和保存时会校验并限制数值范围（字号、不透明度、间距、颜色、阴影、重复的排除项）。
- 「恢复默认设置」会重置时钟显示、格式、样式与显示器偏好；开机启动设置保持不变。

## 构建

### 环境要求

- macOS 13.0+
- Xcode 15 或更新版本，或带 macOS SDK 的 Swift 5.9+ 工具链

### 基本命令

```bash
# 编译（debug）
swift build

# 编译（release）
swift build -c release

# 运行单元测试
swift test
```

### 生成 .app

```bash
./scripts/build-app.sh [release|debug] [输出路径.app]
```

默认构建 release 版本到 `build/Corner Time.app`。脚本会：

1. 按指定配置执行 `swift build`；
2. 把可执行文件和 `Resources/Info.plist` 复制进应用包；
3. 通过 `scripts/make-icon.swift` 与 `iconutil` 从 `Resources/AppIcon.png` 生成 `AppIcon.icns`；
4. 复制菜单栏图标 `StatusIcon.png`；
5. 使用临时签名（`codesign --force --sign -`）签名应用包。

可通过 `CORNER_TIME_BUNDLE_IDENTIFIER` 覆盖 Bundle ID，例如构建互不干扰的测试副本：

```bash
CORNER_TIME_BUNDLE_IDENTIFIER=local.cornertime.test ./scripts/build-app.sh debug "build/Corner Time Test.app"
```

### 构建并启动

```bash
./scripts/run.sh [release|debug]
```

构建应用包（默认 debug）并以 `--settings` 参数启动。

### 生成安装包

```bash
./scripts/build-pkg.sh [输出.pkg]
```

构建 release 应用，暂存到 `/Applications/Corner Time.app`，生成 `build/Corner-Time-<版本>-<架构>.pkg`。安装包限定应用支持的最低 macOS 版本与所构建二进制的架构，固定安装位置并禁用应用包重定位。当前安装包未使用 Developer ID Installer 签名或公证。

### 运行自检

```bash
./scripts/check-app.sh [输出目录] [--fullscreen]
```

运行 `swift test`，使用独立 Bundle ID 构建 debug 应用，并以 `--self-check` 启动。应用会检查窗口配置、鼠标穿透、各屏幕面板、菜单栏行为与设置读写，然后在输出目录（默认 `build/check-app`）生成 `report.json` 和截图。带 `--fullscreen` 时会以普通激活策略再运行一次，用于全屏验证。

### 在 Xcode 中打开

```bash
open Package.swift
```

包内有两个 target：`CornerTimeCore`（与平台无关的逻辑与偏好）和 `CornerTime`（AppKit / SwiftUI 应用）。

## 项目结构

| 路径 | 内容 |
| --- | --- |
| `Sources/CornerTimeCore/ClockPreferences.swift` | 偏好模型、格式解析、语言与时区、数值校验 |
| `Sources/CornerTimeCore/ClockFormatter.swift` | 日期格式化与刷新调度 |
| `Sources/CornerTimeCore/ClockPlacement.swift` | 角落与系统时钟区域的位置计算 |
| `Sources/CornerTimeCore/ClockVisibility.swift` | 全屏、排除名单、菜单栏与鼠标经过的隐藏规则 |
| `Sources/CornerTimeCore/SystemClockSettings.swift` | 读取 macOS 菜单栏时钟设置 |
| `Sources/CornerTime/AppDelegate.swift` | 应用生命周期、状态栏、菜单、设置窗口 |
| `Sources/CornerTime/ClockStore.swift` | 可观察状态、定时器、持久化、登录项 |
| `Sources/CornerTime/OverlayController.swift` | 逐屏覆盖面板、布局与可见性 |
| `Sources/CornerTime/FullScreenMonitor.swift` | 逐屏全屏状态与前台应用识别 |
| `Sources/CornerTime/SettingsView.swift` | 四页设置界面与实时预览 |
| `Sources/CornerTime/ClockFace.swift` | 时钟渲染（文字、颜色、阴影、背景） |
| `Sources/CornerTime/InstalledFontPicker.swift` | 已安装字体家族与字形选择 |
| `Tests/CornerTimeCoreTests` | 位置、可见性、格式化、外观与偏好的测试 |
| `scripts/` | 构建、打包、启动与自检脚本 |
| `Resources/` | Info.plist、应用图标源文件、菜单栏图标 |

## 开源协议

Copyright (c) 2026 wanghu。

本项目基于 GNU General Public License v3.0（GPL-3.0-only）开源，详见 [LICENSE](LICENSE)。`design/` 下的应用图标与设计资产同样适用该协议。

本程序是自由软件：你可以根据自由软件基金会发布的 GNU 通用公共许可证第 3 版的条款重新发布和/或修改它。本程序的分发是希望它有用，但不提供任何担保，甚至不提供适销性或特定用途适用性的默示担保。

## 已知限制

- 应用使用临时签名，未做公证。首次打开时 macOS 可能要求确认；如需分发，请使用 Developer ID 签名并公证。
- 构建产物为单一架构（当前机器架构或 `swift build --arch` 指定的架构）。如需同时支持 Apple silicon 与 Intel，请在两类机器上分别构建，或传入对应的 `--arch` 参数。
- 时钟按设计不会在普通桌面显示，只出现在原生全屏空间中。
- **跟随系统** 模式下的位置与「置于应用之上」由系统时钟对齐决定，不能调整。
- 开机启动必须使用构建出的 `.app`，不能直接使用 `.build` 中的可执行文件。
