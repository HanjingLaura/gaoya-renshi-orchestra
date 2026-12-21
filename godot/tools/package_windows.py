"""Build and smoke-test the standalone Windows x64 game with a temporary Godot project."""

import argparse
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile

PROJECT = Path(__file__).resolve().parents[1]
OUTPUT = PROJECT.parent / "output" / "windows"
TITLE = "高雅人士乐团"
EXE = TITLE + ".exe"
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

name="Windows Desktop"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="assets/audio/samples/manifest.json"
exclude_filter=""

[preset.0.options]

custom_template/release="{template}"
debug/export_console_wrapper=0
binary_format/embed_pck=true
binary_format/architecture="x86_64"
application/modify_resources=false
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
"""


def stage_project(destination: Path) -> None:
    # Keep editor caches, tests, recordings and superseded assets out of the export.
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


def publish(game: Path) -> None:
    notices = {file.name: file for file in (PROJECT / "licenses").glob("*.txt")}
    notices["OFL-Rajdhani.txt"] = PROJECT / "assets/fonts/OFL-Rajdhani.txt"
    notices["FluidR3_GM.txt"] = PROJECT.parent / "web/assets/soundfonts/LICENSE.txt"
    files = {EXE: game, **{f"licenses/{name}": source for name, source in notices.items()}}
    # Only package known files, even when the local output folder has extra content.
    archive = game.with_name("windows-x64.zip")
    with ZipFile(archive, "w", compression=ZIP_DEFLATED) as bundle:
        for name, source in sorted(files.items()):
            bundle.write(source, name)
    with ZipFile(archive) as bundle:
        if bundle.testzip() is not None:
            raise RuntimeError("Windows archive failed verification")
    (OUTPUT / "licenses").mkdir(parents=True, exist_ok=True)
    for name, source in files.items():
        shutil.copy2(source, OUTPUT / name)
    shutil.copy2(archive, OUTPUT.parent / archive.name)
    print(f"Windows release verified: {OUTPUT / EXE}, {OUTPUT.parent / archive.name}")


def build(editor: Path, template: Path, rcedit: Path | None) -> None:
    with tempfile.TemporaryDirectory(prefix="orchestra-release-") as folder:
        root = Path(folder)
        stage = root / "game"
        stage_project(stage)
        user = root / "player"
        env = os.environ.copy()
        for name, path in (("USERPROFILE", user), ("APPDATA", user / "Roaming"), ("LOCALAPPDATA", user / "Local")):
            path.mkdir(parents=True)
            env[name] = str(path)

        def run(*args):
            subprocess.run(args, cwd=root, env=env, check=True, creationflags=subprocess.CREATE_NO_WINDOW)

        # Only the disposable copy of the official release template gets the game icon.
        if rcedit:
            local = root / template.name
            shutil.copy2(template, local)
            png = (stage / "assets/ui/app_icon.png").read_bytes()
            if struct.unpack_from(">II", png, 16) != (256, 256):
                raise ValueError("app_icon.png must be 256 x 256")
            icon = root / "game.ico"
            icon.write_bytes(struct.pack("<HHHBBBBHHII", 0, 1, 1, 0, 0, 0, 0, 1, 32, len(png), 22) + png)
            run(rcedit, local, "--set-icon", icon, "--set-version-string", "FileDescription", TITLE,
                "--set-version-string", "ProductName", TITLE)
            template = local

        preset = PRESET.format(template=template.as_posix())
        (stage / "export_presets.cfg").write_text(preset, encoding="utf-8")
        run(editor, "--headless", "--path", stage, "--import")
        game = root / EXE
        run(editor, "--headless", "--path", stage, "--export-release", "Windows Desktop", game)
        if not game.is_file() or game.with_suffix(".pck").exists():
            raise RuntimeError("Expected an executable with embedded resources")

        # No project.godot or external assets are present in the launch directory.
        log = root / "launch.log"
        # A deterministic first-frame check, before the lobby starts the music preview.
        run(game, "--headless", "--fixed-fps", "60", "--quit-after", "8", "--log-file", log)
        messages = log.read_text(encoding="utf-8")
        if "ERROR:" in messages or "manifest missing" in messages:
            raise RuntimeError(messages)
        save = next(user.rglob("penguin_orchestra_save.json"))
        if json.loads(save.read_text(encoding="utf-8"))["last_user"] != "游客":
            raise RuntimeError("First launch failed to create an isolated guest")
        publish(game)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--editor", type=Path, required=True, help="Godot 4.3 console executable")
    parser.add_argument("--template", type=Path, required=True, help="4.3 windows_release_x86_64.exe")
    parser.add_argument("--rcedit", type=Path, help="Optional rcedit-x64.exe for the Windows file icon")
    args = parser.parse_args()
    build(args.editor.resolve(), args.template.resolve(), args.rcedit.resolve() if args.rcedit else None)
