# 高雅人士乐团 · Godot 4.3

首次打开会创建本机游客档案。点大厅的「开始演奏」即可演奏《小星星》，曲库中的《彩云追月》与《命运交响曲》同样默认解锁。大厅左下角新增 **「巡演连演」（`T`）** 与 **「自由琴房」（`J`）** 入口。点下方曲名可以换曲，点左上角头像可以切换或新建乐手。档案保存在本机，密码为本地明文，请勿复用其他账号的密码。

Windows 存档位于 `%APPDATA%\Godot\app_userdata\penguin orchestra\penguin_orchestra_save.json`；macOS 原生版存档位于 `~/Library/Application Support/Godot/app_userdata/penguin orchestra/penguin_orchestra_save.json`。若存档无法解析，游戏会在写入新进度前将旧文件备份为同目录下的 `.bak` 文件。

## 操作

- 曲库用 ↑ ↓ 选曲，← → 切换声部，空格试听，Enter 开始，X 触发 **随机安可**，也可切换 **标准演奏 / 排练 0.75x / 大师挑战** 三种模式与 **镜像 / 渐隐** 演奏变体。按 V 可以看演奏示范，未解锁的曲目也能看。示范不计分，Esc 返回原来的曲目和声部。
- 演奏时从左到右按 D、F、J、K，也可以点击对应轨道。音符到判定线时按下，金色长音按住至尾端，带水平光桥的双音符需双键同时按下，黄金华彩重音提供 2× 基础分与额外 +1 格 FEVER 充能；v3.0 新增青金波纹 **连打颤音（Trill）** 与虹彩对角 **滑音扫弦（Glissando）**（支持镜像翻转与 3 音琶音）。普通演奏与示范仅播放当前乐器声部（无伴奏乐器抢戏）。按 Esc 或 P 暂停，可调整音量、流速、延迟或启动 **8 拍节拍延迟校准向导**。
- 合奏舞台左上角新增 **「双人同屏合奏」**（P1 `A S D F` / P2 `J K L ;` 或方向键，双乐器实时合奏与团队协同 FEVER）与 **「导入合奏码」**（跨设备接力双人演奏，右侧翼席展示好友穿搭企鹅）。合奏舞台试听仅在已有通关声部时开放，且只演奏已通关声部；支持针对每个已通关声部实时点击 **静音 / 取消静音** 与 **SOLO**，以及曲目切换箭头、**`1.0× / 1.15× / 0.85×`** 无缝变速、**全曲联奏** 与指挥棒律动动画。通过任一声部可解锁下一首曲目，继续当前曲目可解锁后续声部。
- **「高雅装扮工坊」** 提供六类严格分层、零穿帮定制：**指挥礼服**（6 套整绘造型）、**荣耀背饰**（5 款严格后置 `z < body`）、**专属台座**（4 款脚下承托 `z < feet`）、**打击特效**（星辉棱镜 / 金色乐章 / 绯红花雨 / 银河星爆）、**演出皮肤**（金色大厅 / 月光天鹅 / 绯红歌剧 / 青瓷茉莉）与**舞台光环**（素雅聚光 / 金色音符环 / 星辉礼赞 / 殿堂金芒），支持「指挥家穿搭 / 乐团试穿」、16 位整绘乐手实时预览与 **专属乐句试听音色**。任务系统提供 **基础任务 / 大师成就** 双页签（共 12 项）；结算页支持有符号偏差统计、一键校准音频延迟与 **「复制合奏接力码」**；乐友列表支持本机乐手与 **`GAOYA3:` 跨设备名片码 / 合奏接力码** 导入（自动标注「跨设备」徽标），按星数排序并支持查看 **生涯荣誉档案** 弹窗。

## 目录结构

- `scripts/`：场景脚本与共享绘制 (`ConcertUI.gd`, `StageEffects.gd`, `GameData.gd`, `AudioSynth.gd`, `CostumesScreen.gd`, `PlayScreen.gd`, `DuetPlayScreen.gd`, `TourScreen.gd`, `StudioScreen.gd`, `StageScreen.gd`, `FriendsScreen.gd` 等)
- `assets/penguins/`：16 张对齐参考形象重绘、零穿帮的高雅人士企鹅乐手透明立绘 PNG
- `assets/skins/`：6 张整绘指挥家造型透明立绘 PNG
- `assets/back/`：4 张严格后置荣耀背饰透明 PNG
- `assets/art/`：大厅、剧场、定制图标、20 张曲目封面（`track-1..20.webp`）、奖章与 4 款舞台台座 WebP（含 `podium.webp`、`podium_vienna.webp`、`podium_celadon.webp`、`podium_prism.webp`）
- `assets/audio/samples/`：16 种乐器与打击乐 FluidR3_GM 真实采样 WAV 及 `manifest.json`
- `assets/ui/app_icon.png`：重绘后的 256×256 应用图标
- `tests/`：独立存档的回归测试场景

## 启动

Windows 免安装版直接运行 `output/windows/高雅人士乐团.exe`。复制给其他人时请连同旁边的 `licenses` 文件夹一起保留。

双击 `开始试玩.bat` 会先寻找本目录的 `Godot_v4.3-stable_win64.exe` 或 PATH 中的 `godot4` / `godot`。找到编辑器时运行源码，首次启动需要导入资源。没有编辑器时直接启动上面生成的免安装版。

也可以在仓库根目录执行以下命令，或用 Godot 4.3 编辑器打开 `godot/project.godot`。

```sh
godot4 --headless --path godot --import
godot4 --path godot
```

## 验证

以下测试使用独立存档。截图输出到 `godot/qa/`，音频示例输出到 `godot/samples/`。

```sh
godot4 --headless --path godot -- --self-test
godot4 --headless --path godot res://tests/menu_flow_test.tscn
godot4 --headless --path godot res://tests/play_screen_test.tscn
godot4 --path godot -- --qa-capture=start_v3,stage_v3,play_trill_gliss,play_trill,play_relay,duet_coop,tour_hub,studio_jam,friends_share,result_relay,result_calibrate
godot4 --headless --path godot -- --export-samples
```

录制从大厅到结算的《土耳其进行曲》演示时，在仓库根目录运行以下命令。回放使用独立存档和自动按键，生成带游戏原声的 AVI 文件。

```sh
godot4 --path godot --resolution 1792x1008 --fixed-fps 60 --write-movie march.avi res://tests/play_replay.tscn -- --tour
```

## 生成 Windows 免安装版

在 Windows 上准备 Python 3.10 或更高版本、Godot 4.3 编辑器和同版本官方导出模板。从模板包中取出 `windows_release_x86_64.exe`。可选的 `--rcedit` 参数用于写入文件图标和中文名称。

```powershell
python godot/tools/package_windows.py --editor "C:\Godot\Godot_v4.3-stable_win64_console.exe" --template "C:\Godot\templates\windows_release_x86_64.exe" --rcedit "C:\Godot\rcedit-x64.exe"
```

脚本在临时目录中导入运行所需资源并导出内嵌资源的正式版，再用独立用户目录检查首次启动。通过后复制程序和第三方许可到 `output/windows/`，并生成可分享的 `output/windows-x64.zip`。开发截图、测试场景和旧版素材不会打包。

## 生成 macOS 原生通用版（Apple Silicon + Intel）

使用 Godot 4.3 编辑器与官方导出模板中的 `templates/macos.zip`，在 Windows 上也可交叉导出保留 POSIX 可执行权限与 ad-hoc 自签名的 `output/macos-universal.zip`（纯原生 Godot `penguin orchestra.app`、`licenses/` 与 `Mac启动说明.txt`，**不内嵌网页 `.html`**）：

```powershell
python godot/tools/package_macos.py --editor "C:\Godot\Godot_v4.3-stable_win64_console.exe" --template "C:\Godot\templates\macos.zip"
```

由于使用开源自签名（`codesign/codesign=1`）而非苹果付费开发者公证，macOS 首次打开时可能出现 Gatekeeper 提示，可在终端执行 `xattr -cr <app路径>` 或右键 →「打开」放行一次。如需免授权浏览器版本，请单独下载离线网页单文件包 `output/高雅人士乐团.html`。
