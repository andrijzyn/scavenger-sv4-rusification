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
echo   Scavenger SV-4 - русификатор (установка)
echo ====================================================================
echo(
echo   ВНИМАНИЕ: игра Scavenger SV-4 должна быть ЗАКРЫТА.
echo(

set "GAME=%~1"

if not "%GAME%"=="" goto have_path
echo   Укажите папку, в которой лежит Scavenger.exe
echo   например: C:\Program Files (x86)\Steam\steamapps\common\Scavenger SV-4
set /p "GAME=Путь к игре: "

:have_path
set "GAME=%GAME:"=%"
if "%GAME%"=="" goto no_path
if not exist "%GAME%\Scavenger.exe" goto bad_path

set "GAME_FS=%GAME:\=/%"
> "%~dp0patcher\config\build.toml" echo [game]
>>"%~dp0patcher\config\build.toml" echo path = "%GAME_FS%"
>>"%~dp0patcher\config\build.toml" echo [tools]
>>"%~dp0patcher\config\build.toml" echo upx = "patcher/vendor/upx/upx.exe"
>>"%~dp0patcher\config\build.toml" echo [build]
>>"%~dp0patcher\config\build.toml" echo lang = "ru"
>>"%~dp0patcher\config\build.toml" echo out_dir = "out/package"

echo(
echo   Устанавливаю русификатор в:
echo     %GAME%
echo(

if exist "%~dp0patcher\data\compiled\ru\ui.json" goto do_apply
if not exist "%~dp0locales\ru\ui.po" goto do_apply
"%PY%" "%~dp0patcher\compile\compile_all.py" --lang ru
if errorlevel 1 goto fail

:do_apply
"%PY%" "%~dp0patcher\engine\build.pyc" apply --lang ru
if errorlevel 1 goto fail
"%PY%" "%~dp0patcher\exe_extra.py" "%GAME%"
if errorlevel 1 goto fail
"%PY%" "%~dp0patcher\names.py" install "%GAME%"
if errorlevel 1 goto fail

echo(
echo ====================================================================
echo   ГОТОВО. Русификатор установлен.
echo   Запустите игру и начните НОВУЮ игру (часть текста запекается в сейв).
echo   Откат: запустите restore.cmd
echo ====================================================================
echo(
pause
exit /b 0

:no_path
echo   [ОШИБКА] Путь к игре не указан.
goto fail

:bad_path
echo(
echo   [ОШИБКА] В папке "%GAME%" не найден Scavenger.exe.
echo   Проверьте путь и запустите снова.
goto fail

:fail
echo(
echo ====================================================================
echo   [ОШИБКА] Установка не завершена (см. сообщение выше).
echo   Частые причины: игра не закрыта (упал upx -d) или неверный путь.
echo ====================================================================
echo(
pause
exit /b 1
