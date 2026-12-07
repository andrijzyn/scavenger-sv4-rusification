"""Russian name lists (captain, crew, ship names) for Scavenger SV-4.

    names.py install [GAME_DIR]   copy locales/ru/names/* into Resources/Data, keeping the
                                  originals as <file>.bak (only if no .bak exists yet)
    names.py restore [GAME_DIR]   put the .bak originals back

Without GAME_DIR the path is read from patcher/config/build.toml (written by apply).
"""
import os
import shutil
import sys
import tomllib

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'locales', 'ru', 'names')


def find(parent, name):
    """Case-insensitive lookup of name in parent (Linux file systems are case-sensitive)."""
    for e in os.listdir(parent):
        if e.lower() == name.lower():
            return os.path.join(parent, e)
    return os.path.join(parent, name)


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ('install', 'restore'):
        print(__doc__)
        return 2
    if len(sys.argv) > 2 and sys.argv[2]:
        game = sys.argv[2]
    else:
        with open(os.path.join(HERE, 'config', 'build.toml'), 'rb') as f:
            game = tomllib.load(f)['game']['path']
    data = find(find(game, 'Resources'), 'Data')
    if not os.path.isdir(data):
        print(f'  [ОШИБКА] Не найдена папка {data}')
        return 1
    n = 0
    for name in sorted(os.listdir(SRC)):
        dst = find(data, name)
        bak = dst + '.bak'
        if sys.argv[1] == 'install':
            if os.path.exists(dst) and not os.path.exists(bak):
                shutil.copy2(dst, bak)
            shutil.copyfile(os.path.join(SRC, name), dst)
            n += 1
        elif os.path.exists(bak):
            os.replace(bak, dst)
            n += 1
    what = 'Списки имён установлены' if sys.argv[1] == 'install' else 'Списки имён восстановлены'
    print(f'  {what}: {n} файлов.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
