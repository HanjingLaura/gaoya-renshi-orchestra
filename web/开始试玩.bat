@echo off
cd /d "%~dp0"
start "" http://127.0.0.1:8080
where python >nul 2>nul && python -m http.server 8080 && exit /b
where py >nul 2>nul && py -m http.server 8080 && exit /b
echo 需要先安装 Python，或用其他本地网页服务打开这个文件夹。
pause
