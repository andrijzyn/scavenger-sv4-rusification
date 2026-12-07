@echo off
setlocal EnableExtensions
chcp 1251 >nul
cd /d "%~dp0"

set "PY=%~dp0python\python.exe"
if exist "%PY%" goto have_py
if exist "%~dp0patcher\engine\build.pyc" ( set "PY=python" & goto have_py )
if exist "%~dp0patcher\engine\build.py" ( set "PY=python" & goto have_py )
echo(
echo   [ОШИБКА] Не найден встроенный Python: "%~dp0python\python.exe"
echo   Скорее всего, вы запустили этот скрипт ПРЯМО ИЗ АРХИВА (zip).
echo   Сначала РАСПАКУЙТЕ весь архив в обычную папку и запустите его уже оттуда.
echo   (Если архив распакован, а python пропал - его мог удалить антивирус. Скачайте тогда
echo   Python 3.11 с python.org (при установке отметьте "Add python.exe to PATH") и запустите скрипт снова.)
goto fail
:have_py

echo(
echo ====================================================================
echo   Scavenger SV-4 - русификатор (откат к оригиналу)
echo ====================================================================
echo(

set "GAME=%~1"

if not "%GAME%"=="" goto run_arg
if exist "%~dp0patcher\config\build.toml" goto run_cfg
echo   Укажите папку, в которой лежит Scavenger.exe
set /p "GAME=Путь к игре: "

:run_arg
set "GAME=%GAME:"=%"
"%PY%" "%~dp0patcher\restore.pyc" --game "%GAME%"
if errorlevel 1 goto fail
"%PY%" "%~dp0patcher\names.py" restore "%GAME%"
goto check

:run_cfg
"%PY%" "%~dp0patcher\restore.pyc"
if errorlevel 1 goto fail
"%PY%" "%~dp0patcher\names.py" restore
:check
if errorlevel 1 goto fail
echo(
echo   ГОТОВО. Восстановлены оригинальные файлы из .bak.
echo(
pause
exit /b 0

:fail
echo(
echo   [ОШИБКА] Откат не завершён (см. сообщение выше).
echo(
pause
exit /b 1
