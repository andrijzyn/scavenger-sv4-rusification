#!/usr/bin/env bash
# Scavenger SV-4 - русификатор (установка), версия для Linux.
# Использование: ./apply.sh ["/путь/к/Scavenger SV-4"]

ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
cd "$ROOT" || exit 1
CFG="$ROOT/patcher/config/build.toml"

if [ ! -f "$ROOT/patcher/linux-common.sh" ] || [ ! -f "$ROOT/patcher/engine/build.pyc" ]; then
    echo
    echo "  [ОШИБКА] Не найдены файлы патчера в папке: $ROOT"
    echo "  Сначала РАСПАКУЙТЕ весь архив в обычную папку и запустите скрипт уже оттуда."
    exit 1
fi
# shellcheck source=patcher/linux-common.sh
source "$ROOT/patcher/linux-common.sh"

fail() {
    [ -n "${1:-}" ] && echo "  [ОШИБКА] $1"
    echo
    line
    echo "  [ОШИБКА] Установка не завершена (см. сообщение выше)."
    echo "  Частые причины: игра не закрыта, неверный путь или нет upx / Python 3.11."
    line
    echo
    pause
    exit 1
}

find_python || fail

UPX=$(command -v upx) || {
    echo
    echo "  Не найден upx - он нужен, чтобы распаковать Scavenger.exe. Установите его:"
    echo "    Arch / CachyOS / Manjaro:  sudo pacman -S upx"
    echo "    Ubuntu / Debian:           sudo apt install upx-ucl"
    echo "    Fedora:                    sudo dnf install upx"
    fail "upx не найден."
}

echo
line
echo "  Scavenger SV-4 - русификатор (установка)"
line
echo
echo "  ВНИМАНИЕ: игра Scavenger SV-4 должна быть ЗАКРЫТА."
echo

if [ -n "${1:-}" ]; then
    GAME=$(normalize_path "$1")
else
    ask_game_path
fi

[ -n "$GAME" ] || fail "Путь к игре не указан."
if [ ! -f "$GAME/Scavenger.exe" ]; then
    echo
    echo "  В папке \"$GAME\" не найден Scavenger.exe."
    fail "Проверьте путь и запустите снова."
fi
GAME=$(cd "$GAME" && pwd)

game_running && fail "Игра сейчас запущена. Закройте её и запустите скрипт снова."

{
    echo "[game]"
    echo "path = \"$(toml_escape "$GAME")\""
    echo "[tools]"
    echo "upx = \"$(toml_escape "$UPX")\""
    echo "[build]"
    echo "lang = \"ru\""
    echo "out_dir = \"out/package\""
} > "$CFG" || fail "Не удалось записать $CFG"

echo
echo "  Устанавливаю русификатор в:"
echo "    $GAME"
echo "  Python: $PY"
echo

if [ ! -f "$ROOT/patcher/data/compiled/ru/ui.json" ] && [ -f "$ROOT/locales/ru/ui.po" ]; then
    "$PY" "$ROOT/patcher/compile/compile_all.py" --lang ru || fail
fi

"$PY" "$ROOT/patcher/engine/build.pyc" apply --lang ru || fail
"$PY" "$ROOT/patcher/exe_extra.py" "$GAME" || fail
"$PY" "$ROOT/patcher/names.py" install "$GAME" || fail

echo
line
echo "  ГОТОВО. Русификатор установлен."
echo "  Запустите игру и начните НОВУЮ игру (часть текста запекается в сейв)."
echo "  Откат: запустите ./restore.sh"
line
echo
pause
exit 0
