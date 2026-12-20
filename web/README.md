# 高雅人士乐团 · 网页版

## 玩游戏

双击生成好的 `output/高雅人士乐团.html` 即可离线试玩。也可通过本地服务运行源码，Windows 双击本目录的 `开始试玩.bat`，macOS 或 Linux 运行 `./开始试玩.command`。命令行使用 Python 3.8 或更高版本。

```sh
cd web
python3 serve.py --open
```

默认地址为 `http://127.0.0.1:8080/`，可用 `--port 8081` 指定其他端口。源码入口 `index.html` 使用 ES 模块，需要通过 HTTP 加载。局部列表可滚动，手机横屏和竖屏均使用同一套演奏坐标。

## 操作

- 大厅按 Enter 开始，L 打开曲库。方向键 ↑ ↓ 选曲，← → 选择声部，空格试听，V 播放示范，Enter 演奏已解锁的声部。
- 按 D、F、J、K，或用 1、2、3、4 和方向键。点击和多点触控也可用。金色长音要按到尾端，判定与积分见[游戏说明](../README.md)。演奏与示范仅播放当前乐器声部（无伴奏乐器），合奏试听仅在合奏舞台针对已通关声部开放。
- 装扮工坊使用与 Godot 版完全相同的四槽位 9 层纸娃娃素材（`assets/paperdoll/`），支持实时试穿、槽位替换与一键「恢复经典」。
- 按 Esc 或 P 暂停，在暂停面板调整音画偏移、下落速度和音量。切到后台会自动暂停。
- 点左上角头像切换账号。访客与注册乐手各有独立的本机进度，好友仅来自同一份浏览器存档。可选密码以明文保存，请不要使用常用密码。
- 档案使用浏览器 localStorage。离线文件、本地服务、不同端口和 Godot 版各自保存。离线文件移动或改名后，浏览器可能创建新的存储区。

## 目录结构（已清理）

- `js/`：`app.js`, `data.js`, `storage.js`, `audio.js`, `play-engine.js`, `play-stage.js`, `play-art.js`, `play-score.js`, `play-sound.js`, `play-geometry.js`, `assets.js`
- `assets/paperdoll/`：与 Godot 版逐字节一致的 29 张 `512×512` 分层图层与 `icons/` 13 张 `256×256` 图标
- `assets/soundfonts/`：乐器音源及 FluidR3_GM 打击乐/木鱼 WAV 采样
- `tests/`：Node 原生测试套件（判定、连击、长按、触控、独奏隔离、四槽位换装与旧档迁移）

## 验证与打包

使用 Node.js 22 或更新版本，在仓库根目录运行，无需安装依赖。

```sh
npm --prefix web test
npm --prefix web run build
```

构建脚本把页面、模块、素材、采样和许可写入 `output/高雅人士乐团.html`。本地服务与单文件版共用相同的游戏代码。进度、判定窗口、长按、连击、触控映射和失焦处理的回归用例在 `web/tests`。
