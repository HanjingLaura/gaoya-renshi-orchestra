# 高雅人士乐团 · Godot 4.3

首次打开会创建本机游客档案。点大厅的「开始演奏」即可演奏《小星星》。点下方曲名可以换曲，点左上角头像可以切换或新建乐手。档案保存在本机，密码为本地明文，请勿复用其他账号的密码。

Windows 存档位于 `%APPDATA%\Godot\app_userdata\penguin orchestra\penguin_orchestra_save.json`。若存档无法解析，游戏会在写入新进度前将旧文件备份为同目录下的 `.bak` 文件。

## 操作

- 曲库用 ↑ ↓ 选曲，← → 切换声部，空格试听，Enter 开始。按 V 可以看演奏示范，未解锁的曲目也能看。示范不计分，Esc 返回原来的曲目和声部。
- 演奏时从左到右按 D、F、J、K，也可以点击对应轨道。音符到判定线时按下，长音按住至尾端。演奏与示范仅播放当前乐器声部（无伴奏乐器抢戏）。按 Esc 或 P 暂停，可调整音量、流速和延迟。
- 合奏舞台仅在已有通关声部时开放试听，且只演奏已通关声部。通过任一声部可解锁下一首曲目，继续当前曲目可解锁后续声部。
- 「舞台定制」工坊提供零穿帮的三类定制：**打击特效**（星辉棱镜 / 金色乐章 / 绯红花雨 / 银河星爆）、**演出皮肤**（金色大厅 / 月光天鹅 / 绯红歌剧 / 青瓷茉莉）与**舞台光环**（素雅聚光 / 金色音符环 / 星辉礼赞 / 殿堂金芒），支持实时动画预览与切换。左右切换可看 10 位整绘乐手。乐友列表仅显示添加过的本机档案。

## 目录结构

- `scripts/`：场景脚本与共享绘制 (`ConcertUI.gd`, `StageEffects.gd`, `GameData.gd`, `AudioSynth.gd`)
- `assets/penguins/`：10 张完整绘制、零穿帮的高雅人士企鹅乐手透明立绘 PNG
- `assets/art/`：大厅、剧场、定制图标、封面、奖章与台座 WebP
- `assets/audio/samples/`：FluidR3_GM 真实乐器与打击乐采样 WAV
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
godot4 --path godot -- --qa-capture=start,levels,stage,stage-three,stage-five,play,hit,hit-gold,hit-petal,hit-celestial,result,studio-fx,themes,auras,tasks,friends-page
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

## 生成 macOS 通用版（Apple Silicon + Intel）

使用 Godot 4.3 编辑器与官方导出模板中的 `templates/macos.zip`，在 Windows 上也可交叉导出保留 POSIX 可执行权限与 ad-hoc 自签名的 `output/macos-universal.zip`（含 `penguin orchestra.app`、离线网页版、`licenses/` 与 `Mac启动说明.txt`）：

```powershell
python godot/tools/package_macos.py --editor "C:\Godot\Godot_v4.3-stable_win64_console.exe" --template "C:\Godot\templates\macos.zip"
```

由于使用开源自签名（`codesign/codesign=1`）而非苹果付费开发者公证，macOS 首次打开时可能出现 Gatekeeper 提示，可在终端执行 `xattr -cr <app路径>` 或右键 →「打开」放行一次，也可直接用浏览器打开包内 `高雅人士乐团.html`。
