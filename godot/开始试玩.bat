@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"
set "engine="
if exist "Godot_v4.3-stable_win64.exe" set "engine=%~dp0Godot_v4.3-stable_win64.exe"
if not defined engine (
    where godot4 >nul 2>nul && set "engine=godot4"
)
if not defined engine (
    where godot >nul 2>nul && set "engine=godot"
)
if not defined engine (
    if exist "%~dp0..\output\windows\高雅人士乐团.exe" (
        start "" /d "%~dp0..\output\windows" "%~dp0..\output\windows\高雅人士乐团.exe"
        exit /b
    )
    echo 未找到 Godot 4.3。请将 Godot_v4.3-stable_win64.exe 放在此目录，或将 Godot 加入 PATH。
    pause
    exit /b 1
)
if not exist ".godot\imported\lobby.webp-*.ctex" goto import
if not exist ".godot\imported\friends.webp-*.ctex" goto import
if not exist ".godot\imported\body_base.png-*.ctex" goto import
if not exist ".godot\imported\outfit_cape_front.png-*.ctex" goto import
if not exist ".godot\imported\concert.webp-*.ctex" goto import
if not exist ".godot\imported\podium.webp-*.ctex" goto import
if not exist ".godot\imported\Rajdhani-Bold.ttf-*.fontdata" goto import
if exist ".godot\global_script_class_cache.cfg" goto play
:import
echo 正在导入游戏素材，首次启动需要一点时间。
start "" /wait "%engine%" --headless --path . --import
if errorlevel 1 (
    echo 导入失败，请用 Godot 4.3 编辑器打开 project.godot。
    pause
    exit /b 1
)
:play
start "" "%engine%" --path .
