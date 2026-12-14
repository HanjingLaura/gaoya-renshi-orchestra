# penguin orchestra（企鹅交响乐团 · Godot 4 版）

温暖木质音乐厅中的室内乐演奏游戏：在透视五线谱舞台上轻点与长按金色音符，逐声部解锁 11 首经典曲目，为你的企鹅乐手穿戴行头，并与同机注册的乐友在后台休息室照片墙交流成果。

## 直接运行

### 方式一：一键启动脚本（推荐）

```bash
cd penguin-orchestra-godot
./play.sh
```

### 方式二：使用 Godot 4.3 命令行启动

```bash
godot --path penguin-orchestra-godot
```

项目自带 `play.sh`，会依次查找 `GODOT_BIN`、`godot4`、`godot`。

### 方式三：在 Godot 4 编辑器中打开

打开 Godot 4.3，导入 `penguin-orchestra-godot/project.godot`，点击右上角运行（主场景为 `res://scenes/Main.tscn`）。

## 曲目与声部（共 11 首）

1. **小星星**（莫扎特变奏主题）：长笛、单簧管
2. **欢乐颂**（贝多芬）：长笛、单簧管、长号
3. **铃儿响叮当**（传统乐曲）：长笛、圆号、长号
4. **拉德茨基进行曲**（老约翰·施特劳斯）：长笛、单簧管、长号、爵士鼓
5. **四季·春**（维瓦尔第）：长笛、双簧管、小提琴、长号
6. **自新大陆**（德沃夏克）：长笛、单簧管、圆号、长号、爵士鼓
7. **卡农**（帕赫贝尔）：小提琴、大提琴、长笛
8. **致爱丽丝**（贝多芬）：钢琴、长笛、小提琴
9. **土耳其进行曲**（莫扎特）：钢琴、长笛、单簧管、小军鼓
10. **天鹅湖**（柴可夫斯基）：小提琴、大提琴、长笛、圆号
11. **茉莉花**（中国传统民歌）：长笛、双簧管、小提琴、大提琴

## 核心玩法与系统

- **透视乐谱演奏**：四条铺在舞台木地板上的透视乐谱通道由远及近，金色八分音符与四分音符到达金线时轻点对应谱道（或按 `D / F / J / K`、`1 / 2 / 3 / 4`），金色空心长音需按住至光带末端松开。
- **单声部演奏与全曲合奏**：演奏某一乐器时仅呈现与发声该乐器的独立声部；按顺序解锁并通关一首曲目的全部声部后，即可在结算页与舞台界面聆听同速、同长、对齐起奏的全曲合奏。
- **真实采样乐器音源（FluidR3_GM）**：内置 107 份由 `FluidR3_GM.sf2` 预渲染的真实乐器多采样波形，涵盖长笛、单簧管、双簧管、小提琴、大提琴、圆号、长号、钢琴、爵士鼓、小军鼓 10 种独立音色，配合 Godot 4 复音音频池、乐团声场摆位与木质音乐厅混响，告别电子蜂鸣。
- **行头穿戴与持久化**：使用演出和排练单赚取的游戏币，在「行头」间收下并穿戴红绒领结、象牙围巾、金边单片镜、黑檀指挥棒、高筒丝绒帽，穿戴效果实时呈现在舞台企鹅、演奏画面与头像徽章上，并本地持久化保存。
- **排练单（单张五线谱任务）**：每项排练目标写在独立五线谱行上，达成后轻点谱线或金色音符即可收下游戏币。
- **本地真实乐手账号与休息室照片墙**：无预置假好友或假账号。注册本地账号后，可在后台休息室输入同机已注册乐手的昵称添为好友，点开相框查看对方的真实完奏曲目与当前穿戴行头。

## 试听样本（单声部 vs 同曲全合奏）

位于 `samples/` 目录，由游戏内同一 FluidR3_GM 采样音源与乐谱直接导出（单声部与全合奏严格同速同长对齐）：

- `samples/canon_violin_solo.wav` / `samples/canon_full_ensemble.wav`
- `samples/fur_elise_piano_solo.wav` / `samples/fur_elise_full_ensemble.wav`
- `samples/turkish_march_flute_solo.wav` / `samples/turkish_march_full_ensemble.wav`

## 音源署名（Attribution）

本项目乐器采样渲染自 **FluidR3_GM SoundFont**（作者 Frank Wen），遵循 **CC BY 3.0** 协议（Creative Commons Attribution 3.0）。

## 自动化验证与截图脚本

```bash
# 运行 11 首曲目对齐、持久化与无假好友自测
./play.sh --headless -- --self-test

# 重新导出单声部与全合奏试听样本
./play.sh --headless -- --export-samples

# 重新截取 qa/ 画面（含 hit / hold）
./play.sh -- --qa-capture=login,start,levels,stage,play,hit,hold,result,costumes,tasks,friends
```
