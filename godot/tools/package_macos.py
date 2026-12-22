"""Build and structurally verify a native macOS Universal (.app) ZIP on Windows using Godot 4.3."""

import argparse
import os
from pathlib import Path
import plistlib
import shutil
import stat
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

PROJECT = Path(__file__).resolve().parents[1]
OUTPUT = PROJECT.parent / "output"
ARCHIVE_NAME = "macos-universal.zip"
TITLE = "高雅人士乐团"
BUNDLE_ID = "com.penguinorchestra.gaoya"
FILES = (
    "project.godot",
    "scenes/Main.tscn",
    "scripts/*.gd",
    "shaders/*.gdshader",
    "assets/art/*.webp",
    "assets/audio/samples/*/*.wav",
    "assets/audio/samples/manifest.json",
    "assets/fonts/*.ttf",
    "assets/penguins/*.png",
    "assets/skins/*.png",
    "assets/back/*.png",
    "assets/ui/app_icon.png",
)
PRESET = """[preset.0]

name="macOS"
platform="macOS"
runnable=true
export_filter="all_resources"
include_filter="assets/audio/samples/manifest.json"
exclude_filter=""

[preset.0.options]

export/distribution_type=0
binary_format/architecture="universal"
custom_template/debug="{template}"
custom_template/release="{template}"
application/name="高雅人士乐团"
application/icon="res://assets/ui/app_icon.png"
application/bundle_identifier="com.penguinorchestra.gaoya"
application/short_version="2.2.0"
application/version="2.2.0"
display/high_res=true
texture_format/s3tc_bptc=true
texture_format/etc2_astc=true
codesign/codesign=1
notarization/notarization=0
"""

MAC_README = """《高雅人士乐团》v2.2 macOS 原生通用版（Apple Silicon + Intel）
============================================================

内含：
1. penguin orchestra.app — 纯原生 Godot 4.3 macOS 通用版（应用名：高雅人士乐团，支持 M1–M4 与 Intel Mac）
2. licenses/ — 第三方开源许可说明

（如需免授权的网页离线版，请在 Release 页面单独下载 gaoya-renshi-orchestra-v2.2.0-web-offline.html。）

启动方法：
1. 双击解压本 ZIP（推荐直接用系统自带的「归档实用工具」解压）。
2. 由于本应用采用开源自签名（ad-hoc），未经过苹果付费开发者公证，首次双击打开时 macOS 可能会提示「无法验证开发者」或「已损坏」。请任选以下方式放行一次即可：

   方法 A（最稳妥，推荐）：
   - 打开「终端」（Terminal）
   - 输入：xattr -cr （注意 -cr 后面有一个空格）
   - 把解压出来的 penguin orchestra.app 拖进终端窗口，然后按回车
   - 再双击 penguin orchestra.app 即可正常运行

   方法 B：
   - 按住 Control 点击（或右键点击）penguin orchestra.app → 选择「打开」
   - 在弹出的对话框中再次点击「打开」
   - 若系统版本较新（macOS Sequoia 等），可到「系统设置 → 隐私与安全性」底部点击「仍要打开」

操作与存档：
- 演奏按键：D / F / J / K（也支持鼠标点击轨道）；金色长音需按住至尾端
- 玩法：支持双押和弦、黄金华彩音符、标准/排练(0.75×)/大师挑战、镜像/渐隐变体、随机安可、8 拍节拍延迟校准向导、合奏舞台变速/连播与乐友生涯档案
- Esc / P 暂停，可调节音画偏移、下落速度和音量
- 原生版存档位置：~/Library/Application Support/Godot/app_userdata/penguin orchestra/penguin_orchestra_save.json
"""


def stage_project(destination: Path) -> None:
    for pattern in FILES:
        matches = list(PROJECT.glob(pattern))
        if not matches:
            raise FileNotFoundError(pattern)
        for source in matches:
            target = destination / source.relative_to(PROJECT)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, target)
            config = source.with_name(source.name + ".import")
            if config.exists():
                shutil.copy2(config, target.with_name(config.name))


def verify_export_zip(export_zip: Path) -> dict:
    with ZipFile(export_zip, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            raise RuntimeError(f"Corrupt entry in Godot macOS export: {bad}")
        names = zf.namelist()
        plist_candidates = [n for n in names if n.endswith(".app/Contents/Info.plist")]
        if not plist_candidates:
            raise RuntimeError(f"Missing .app/Contents/Info.plist in export. Entries sample: {names[:15]}")
        plist_path = plist_candidates[0]
        app_root = plist_path[: -len("/Contents/Info.plist")]
        plist = plistlib.loads(zf.read(plist_path))
        bundle_id = plist.get("CFBundleIdentifier")
        if bundle_id != BUNDLE_ID:
            raise RuntimeError(f"Unexpected CFBundleIdentifier: {bundle_id!r}")
        executable = plist.get("CFBundleExecutable")
        if not executable:
            raise RuntimeError("Missing CFBundleExecutable in Info.plist")

        exec_entry_name = f"{app_root}/Contents/MacOS/{executable}"
        if exec_entry_name not in names:
            raise RuntimeError(f"Missing executable entry: {exec_entry_name}")
        exec_info = zf.getinfo(exec_entry_name)
        exec_bytes = zf.read(exec_entry_name)
        magic = exec_bytes[:4]
        if magic not in (b"\xca\xfe\xba\xbe", b"\xbe\xba\xfe\xca"):
            raise RuntimeError(f"Executable is not a Mach-O Universal binary (magic={magic.hex()})")
        mode = exec_info.external_attr >> 16
        if exec_info.create_system != 3 or (mode & 0o111) == 0:
            raise RuntimeError(
                f"Executable lacks Unix exec permissions: create_system={exec_info.create_system}, mode={oct(mode)}"
            )

        sig_entry = f"{app_root}/Contents/_CodeSignature/CodeResources"
        if sig_entry not in names:
            raise RuntimeError(f"Missing ad-hoc code signature file: {sig_entry}")

        pck_entries = [n for n in names if n.startswith(f"{app_root}/Contents/Resources/") and n.endswith(".pck")]
        if not pck_entries:
            raise RuntimeError("Missing .pck inside .app/Contents/Resources/")
        pck_info = zf.getinfo(pck_entries[0])
        if pck_info.file_size <= 15 * 1024 * 1024:
            raise RuntimeError(f"PCK unexpectedly small: {pck_info.file_size} bytes")
        if b"manifest.json" not in zf.read(pck_entries[0]):
            raise RuntimeError("manifest.json not found inside embedded .pck")

        icon_entry = f"{app_root}/Contents/Resources/icon.icns"
        if icon_entry not in names:
            raise RuntimeError(f"Missing icon.icns: {icon_entry}")

        return {
            "app_root": app_root,
            "executable": exec_entry_name,
            "exec_mode": oct(stat.S_IMODE(mode)),
            "macho_magic": magic.hex(),
            "pck_entry": pck_entries[0],
            "pck_bytes": pck_info.file_size,
            "code_sig": sig_entry,
            "icon": icon_entry,
        }


def assemble_release_zip(export_zip: Path, destination: Path) -> None:
    notices = {file.name: file for file in (PROJECT / "licenses").glob("*.txt")}
    notices["OFL-Rajdhani.txt"] = PROJECT / "assets/fonts/OFL-Rajdhani.txt"
    notices["FluidR3_GM.txt"] = PROJECT.parent / "web/assets/soundfonts/LICENSE.txt"

    destination.parent.mkdir(parents=True, exist_ok=True)
    # Copy ZipInfo directly without touching NTFS so Unix modes, symlinks and signatures survive intact.
    with ZipFile(export_zip, "r") as src, ZipFile(destination, "w", compression=ZIP_DEFLATED) as dst:
        for info in src.infolist():
            new_info = ZipInfo(info.filename, date_time=info.date_time)
            new_info.create_system = info.create_system
            new_info.create_version = info.create_version
            new_info.extract_version = info.extract_version
            new_info.external_attr = info.external_attr
            new_info.internal_attr = info.internal_attr
            new_info.flag_bits = info.flag_bits & ~0x8
            new_info.compress_type = info.compress_type
            new_info.comment = info.comment
            dst.writestr(new_info, src.read(info.filename))

        for name, source in sorted(notices.items()):
            dst.write(source, f"licenses/{name}")
        dst.writestr("Mac启动说明.txt", MAC_README.encode("utf-8"))

    # Final structural re-check on the assembled release archive.
    info = verify_export_zip(destination)
    with ZipFile(destination, "r") as zf:
        count = len(zf.namelist())
    print(f"MACOS_RELEASE_OK: {destination.resolve()}")
    print(f"SIZE_MIB: {destination.stat().st_size / 1048576:.2f} ({destination.stat().st_size} bytes)")
    print(f"ENTRIES: {count}")
    for key, val in info.items():
        print(f"CHECK_{key.upper()}: {val}")


def build(editor: Path, template: Path) -> None:
    if not editor.is_file():
        raise FileNotFoundError(editor)
    if not template.is_file():
        raise FileNotFoundError(template)

    with tempfile.TemporaryDirectory(prefix="orchestra-macos-") as folder:
        root = Path(folder)
        stage = root / "game"
        stage_project(stage)
        user = root / "player"
        env = os.environ.copy()
        for name, path in (("USERPROFILE", user), ("APPDATA", user / "Roaming"), ("LOCALAPPDATA", user / "Local")):
            path.mkdir(parents=True)
            env[name] = str(path)

        def run(*args):
            res = subprocess.run(
                args,
                cwd=root,
                env=env,
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                creationflags=subprocess.CREATE_NO_WINDOW,
            )
            combined = (res.stdout or "") + "\n" + (res.stderr or "")
            if res.returncode != 0:
                raise RuntimeError(f"Command failed ({res.returncode}): {args}\n{combined}")
            return combined

        tpl_slot = user / "Roaming" / "Godot" / "export_templates" / "4.3.stable"
        tpl_slot.mkdir(parents=True, exist_ok=True)
        shutil.copy2(template, tpl_slot / "macos.zip")

        proj_cfg = stage / "project.godot"
        proj_text = proj_cfg.read_text(encoding="utf-8")
        if "import_etc2_astc" not in proj_text:
            proj_text = proj_text.replace(
                "[rendering]\n",
                "[rendering]\n\ntextures/vram_compression/import_etc2_astc=true\n",
                1,
            )
            proj_cfg.write_text(proj_text, encoding="utf-8")

        preset = PRESET.format(template=template.as_posix())
        (stage / "export_presets.cfg").write_text(preset, encoding="utf-8")
        run(editor, "--headless", "--path", stage, "--import")
        export_zip = root / f"{TITLE}.zip"
        export_log = run(editor, "--headless", "--path", stage, "--export-release", "macOS", export_zip)
        lines = export_log.splitlines()
        real_errors = [
            line for i, line in enumerate(lines)
            if "ERROR:" in line and not (
                'Condition "res != ((HRESULT)0x00000000)"' in line
                and i + 1 < len(lines)
                and "get_system_dir" in lines[i + 1]
            )
        ]
        if real_errors:
            raise RuntimeError("Godot macOS export logged errors:\n" + "\n".join(real_errors))
        if not export_zip.is_file():
            raise RuntimeError(f"Expected macOS export zip at {export_zip}")

        verify_export_zip(export_zip)
        assemble_release_zip(export_zip, OUTPUT / ARCHIVE_NAME)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--editor", type=Path, required=True, help="Godot 4.3 console executable")
    parser.add_argument("--template", type=Path, required=True, help="Godot 4.3 templates/macos.zip")
    args = parser.parse_args()
    build(args.editor.resolve(), args.template.resolve())
