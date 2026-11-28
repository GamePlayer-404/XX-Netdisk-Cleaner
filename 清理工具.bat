@echo off
rem Double-click to launch the cleanup GUI (PowerShell WinForms).
rem Everything stays inside this folder; nothing is written to C:.
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File "%~dp0cleanup-gui.ps1"
