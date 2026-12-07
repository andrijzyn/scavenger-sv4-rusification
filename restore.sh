#!/usr/bin/env bash
# Scavenger SV-4 - русификатор (откат к оригиналу), версия для Linux.
# Использование: ./restore.sh ["/путь/к/Scavenger SV-4"]

ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
cd "$ROOT" || exit 1
CFG="$ROOT/patcher/config/build.toml"

if [ ! -f "$ROOT/patcher/linux-common.sh" ] || [ ! -f "$ROOT/patcher/restore.pyc" ]; then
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
    echo "  [ОШИБКА] Откат не выполнен (см. сообщение выше)."
    echo
    pause
    exit 1
}

find_python || fail

echo
line
echo "  Scavenger SV-4 - русификатор (откат к оригиналу)"
line
echo

ARGS=()
if [ -n "${1:-}" ]; then
    GAME=$(normalize_path "$1")
    ARGS=(--game "$GAME")
else
    # Путь, сохранённый apply.sh. В поставке там заглушка C:/..., поэтому проверяем его.
    GAME=$("$PY" -c 'import sys, tomllib
print(tomllib.load(open(sys.argv[1], "rb")).get("game", {}).get("path", ""))' "$CFG" 2>/dev/null)
    if [ -z "$GAME" ] || [ ! -f "$GAME/Scavenger.exe" ]; then
        ask_game_path
        echo
        ARGS=(--game "$GAME")
    fi
fi

[ -n "$GAME" ] || fail "Путь к игре не указан."
if [ ! -f "$GAME/Scavenger.exe" ]; then
    echo "  В папке \"$GAME\" не найден Scavenger.exe."
    fail "Проверьте путь и запустите снова."
fi

game_running && fail "Игра сейчас запущена. Закройте её и запустите скрипт снова."

echo "  Восстанавливаю оригинальные файлы в:"
echo "    $GAME"
echo

"$PY" "$ROOT/patcher/restore.pyc" "${ARGS[@]}" || fail
"$PY" "$ROOT/patcher/names.py" restore "$GAME" || fail

echo
echo "  Готово. Оригинальные файлы восстановлены из .bak."
echo
pause
exit 0
