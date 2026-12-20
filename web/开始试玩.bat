@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"
where python >nul 2>nul && (
    python serve.py --open
    goto done
)
where py >nul 2>nul && (
    py -3 serve.py --open
    goto done
)
echo 需要安装 Python 3 才能开始试玩。
pause
exit /b 1
:done
if errorlevel 1 pause
