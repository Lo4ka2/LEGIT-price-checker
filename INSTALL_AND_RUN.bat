@echo off
title Price Checker Installer
color 0A

echo ===========================================
echo      PRICE CHECKER INSTALLER
echo ===========================================
echo.

where lua > nul 2>&1
if errorlevel 1 (
    echo [1/2] Lua не найден.
    echo Скачай и установи Lua вручную: https://github.com/rjpcomputing/luaforwindows/releases
    echo Нажми любую клавишу после установки Lua...
    pause > nul
) else (
    echo [1/2] Lua найден!
)

echo [2/2] Запускаю настройку...
lua setup.lua

echo.
echo ✅ Настройка завершена!
echo    Для запуска сканирования запусти run.bat
pause