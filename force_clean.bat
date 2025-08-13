@echo off
cd /d C:\FlutterProjects\mobile_app

echo === ปิด Process Flutter ที่อาจค้างอยู่ ===
taskkill /f /im dart.exe >nul 2>&1
taskkill /f /im java.exe >nul 2>&1
taskkill /f /im gradle.exe >nul 2>&1

echo === ลบโฟลเดอร์แบบ force ===
rmdir /s /q .dart_tool
rmdir /s /q build
rmdir /s /q ios\Flutter\ephemeral
rmdir /s /q linux\flutter\ephemeral
rmdir /s /q macos\Flutter\ephemeral
rmdir /s /q windows\flutter\ephemeral

echo === ล้างเสร็จแล้ว ===
pause
