# Общие функции для apply.sh / restore.sh (Linux). Подключается через `source`.

GAME_DIR_NAME="Scavenger SV-4"

pause() {
    # Как `pause` в .cmd: держим окно открытым, если скрипт запущен из файлового менеджера.
    if [ -t 0 ]; then
        read -r -p "  Нажмите Enter, чтобы закрыть..." _ || true
    fi
}

line() {
    echo "===================================================================="
}

# Патчер поставляется как .pyc, скомпилированные под Python 3.11:
# другие версии Python их не запустят ("bad magic number").
is_py311() {
    "$1" -c 'import sys; sys.exit(sys.version_info[:2] != (3, 11))' >/dev/null 2>&1
}

find_python() {
    local c
    if [ -n "${PYTHON:-}" ]; then
        if is_py311 "$PYTHON"; then
            PY=$PYTHON
            return 0
        fi
        echo "  [ОШИБКА] PYTHON=$PYTHON - это не Python 3.11."
        return 1
    fi
    for c in python3.11 python3 python; do
        if command -v "$c" >/dev/null 2>&1 && is_py311 "$c"; then
            PY=$(command -v "$c")
            return 0
        fi
    done
    if command -v uv >/dev/null 2>&1; then
        PY=$(uv python find 3.11 2>/dev/null) && is_py311 "$PY" && return 0
        echo "  Python 3.11 не найден, скачиваю его через uv..."
        if uv python install 3.11; then
            PY=$(uv python find 3.11 2>/dev/null) && is_py311 "$PY" && return 0
        fi
    fi
    echo
    echo "  [ОШИБКА] Не найден Python 3.11 (патчер собран именно под 3.11)."
    echo "  Установите его одним из способов и запустите скрипт снова:"
    echo "    Arch / CachyOS / Manjaro:  sudo pacman -S python311   (на чистом Arch - из AUR)"
    echo "    Ubuntu / Debian:           sudo apt install python3.11   (или PPA deadsnakes)"
    echo "    Fedora:                    sudo dnf install python3.11"
    echo "    Любой дистрибутив:         установите uv (https://docs.astral.sh/uv/) -"
    echo "                               скрипт сам скачает Python 3.11"
    echo "  Можно указать интерпретатор вручную:  PYTHON=/путь/к/python3.11 ./apply.sh"
    return 1
}

# Приводит введённый путь к нормальному виду: убирает кавычки и file:// (drag-and-drop
# из файлового менеджера), раскрывает ~, принимает путь как к папке, так и к Scavenger.exe.
normalize_path() {
    local p=$1
    p="${p#"${p%%[![:space:]]*}"}"
    p="${p%"${p##*[![:space:]]}"}"
    case $p in
        \"*\") p=${p:1:${#p}-2} ;;
        \'*\') p=${p:1:${#p}-2} ;;
    esac
    case $p in
        file://*) p=${p#file://}; p=$(printf '%b' "${p//%/\\x}") ;;
    esac
    [ -e "$p" ] || p=${p//\\ / }
    case $p in
        "~") p=$HOME ;;
        "~/"*) p=$HOME/${p#"~/"} ;;
    esac
    case $p in
        */Scavenger.exe) p=${p%/Scavenger.exe} ;;
    esac
    while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p=${p%/}; done
    printf '%s' "$p"
}

# Ищет игру в стандартных библиотеках Steam (обычный, Flatpak, Snap) и во всех
# дополнительных библиотеках из libraryfolders.vdf.
detect_game() {
    local roots=(
        "$HOME/.local/share/Steam"
        "$HOME/.steam/steam"
        "$HOME/.steam/root"
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"
        "$HOME/snap/steam/common/.local/share/Steam"
    )
    local libs=() r l vdf
    for r in "${roots[@]}"; do
        [ -d "$r" ] || continue
        libs+=("$r")
        vdf="$r/steamapps/libraryfolders.vdf"
        [ -f "$vdf" ] || continue
        while IFS= read -r l; do
            libs+=("$l")
        done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$vdf")
    done
    for l in "${libs[@]}"; do
        if [ -f "$l/steamapps/common/$GAME_DIR_NAME/Scavenger.exe" ]; then
            printf '%s' "$l/steamapps/common/$GAME_DIR_NAME"
            return 0
        fi
    done
    return 1
}

# Спрашивает путь к игре; найденный автоматически подставляется по Enter.
ask_game_path() {
    local found input
    found=$(detect_game) || found=""
    echo "  Укажите папку, в которой лежит Scavenger.exe"
    echo "  например: ~/.local/share/Steam/steamapps/common/$GAME_DIR_NAME"
    if [ -n "$found" ]; then
        echo
        echo "  Найдена игра: $found"
        echo "  Нажмите Enter, чтобы использовать этот путь, или введите другой."
    fi
    read -e -r -p "Путь к игре: " input || input=""
    [ -z "$input" ] && input=$found
    GAME=$(normalize_path "$input")
}

# Под Proton/Wine процесс игры называется Scavenger.exe. В Linux файлы не блокируются,
# поэтому патч запущенной игры прошёл бы "успешно", но мог бы её сломать - проверяем явно.
game_running() {
    pgrep -xi 'scavenger\.exe' >/dev/null 2>&1
}

toml_escape() {
    local s=${1//\\/\\\\}
    printf '%s' "${s//\"/\\\"}"
}
