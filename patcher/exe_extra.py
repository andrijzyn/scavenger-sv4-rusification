"""Russian text for code sites the main patcher has to leave in English.

Some words are both on-screen text and internal keys: "Rover", "Garage" and "Storage" are also
names of 3D scene objects the game looks up, "Open" is a file mode, "Space" also names a key.
The patcher cannot translate such strings. This step adds a small section (.rfix) with Russian
copies and repoints only the instructions that put them on screen: the cargo terminal headers
and the two name tables (rooms, terminals) that the engineering terminal, door bypass and
reboot screens only ever display, plus two English plural "s" endings. Every other use keeps
the English key. Each site is checked first (instruction and original string); a site that does
not match is skipped and reported, and the file is left untouched.

    exe_extra.py [GAME_DIR]     (default: path from patcher/config/build.toml)

Run it after build.pyc apply: apply rebuilds Scavenger.exe from Scavenger.exe.bak, and
restore puts the .bak back, so nothing extra is needed to undo it.
"""
import os
import struct
import sys
import tomllib

HERE = os.path.dirname(os.path.abspath(__file__))
SECTION = b'.rfix\0\0\0'

# (instruction VA, original string, Russian). Each site is "push imm32" (68) or "mov edx, imm32" (BA).
SITES = [
    (0x45013E, 'Rover', 'Ровер'),       # cargo terminal: column headers
    (0x4508A1, 'Garage', 'Гараж'),
    (0x45080D, 'Storage', 'Склад'),
    (0x46D6AE, 'Rover', 'Ровер'),       # rover / garage screen
    (0x46D668, 'Garage', 'Гараж'),
    # room names (table at [0x5C6B34]; read only by draw and text-building code)
    (0x403C72, 'Space', 'Космос'),
    (0x403C7F, 'Bridge', 'Мостик'),
    (0x403C8C, 'Quarters', 'Каюты'),
    (0x403CA6, 'Storage', 'Склад'),
    (0x403CB3, 'Medical', 'Медотсек'),
    (0x403CDA, 'Engineering', 'Инж. отсек'),
    (0x403CE7, 'Rover Garage', 'Гараж ровера'),
    (0x403CF4, 'Airlock', 'Шлюз'),
    # terminal names (table at [0x5C679C]; engineering terminal lists, reboot messages)
    (0x4473EA, 'Helm', 'Штурвал'),
    (0x44744B, 'Bunk', 'Койка'),
    (0x4474AC, 'Science', 'Наука'),
    (0x447534, 'Medical', 'Медотсек'),
    (0x447595, 'Storage', 'Склад'),
    (0x4475F6, 'Cargo', 'Груз'),
    (0x447657, 'Engineering', 'Инж. отсек'),
    (0x447719, 'Rover Garage', 'Гараж ровера'),
    # engineering terminal, door bypass: door state (the other uses of "Open" are file modes)
    (0x49B19C, 'Open', 'Открыта'),
    # English plural "s" glued to Russian words (the same "s" is used elsewhere as data)
    (0x43E7CE, 's', 'ов'),              # storage terminal: "N кредит" + s
    (0x51635C, 's', ''),                # science station: "N обр." + s
]


def align(x, a):
    return (x + a - 1) // a * a


def main():
    if len(sys.argv) > 1 and sys.argv[1]:
        game = sys.argv[1]
    else:
        with open(os.path.join(HERE, 'config', 'build.toml'), 'rb') as f:
            game = tomllib.load(f)['game']['path']
    exe = os.path.join(game, 'Scavenger.exe')
    d = bytearray(open(exe, 'rb').read())

    pe = struct.unpack_from('<I', d, 0x3C)[0]
    nsec = struct.unpack_from('<H', d, pe + 6)[0]
    opt = pe + 24
    table = opt + struct.unpack_from('<H', d, pe + 20)[0]
    base = struct.unpack_from('<I', d, opt + 28)[0]
    salign, falign = struct.unpack_from('<II', d, opt + 32)
    soh = struct.unpack_from('<I', d, opt + 60)[0]
    secs = []
    for i in range(nsec):
        name, vs, va, rs, ro = struct.unpack_from('<8sIIII', d, table + 40 * i)
        secs.append((name, vs, va, rs, ro))
    if any(s[0] == SECTION for s in secs):
        print('  Scavenger.exe: .rfix уже есть, пропускаю.')
        return 0

    def file_off(v):
        for name, vs, va, rs, ro in secs:
            if base + va <= v < base + va + rs:
                return ro + v - base - va

    def cstr(v):
        o = file_off(v)
        return None if o is None else bytes(d[o:d.index(0, o)])

    ok, skipped = [], []
    for site, en, ru in SITES:
        o = file_off(site)
        if o is not None and d[o] in (0x68, 0xBA) and cstr(struct.unpack_from('<I', d, o + 1)[0]) == en.encode('ascii'):
            ok.append((o, ru))
        else:
            skipped.append(f'0x{site:X} ({en})')
    if not ok:
        print('  Scavenger.exe: подходящих мест не найдено, ничего не изменено:', ', '.join(skipped))
        return 0

    # new section: the Russian strings, cp1251 (the game's codepage), one copy per distinct text
    hdr = table + 40 * nsec
    if hdr + 40 > soh or any(d[hdr:hdr + 40]):
        print('  [ОШИБКА] В заголовке Scavenger.exe нет места для новой секции.')
        return 1
    last_raw = max(ro + rs for _, _, _, rs, ro in secs)
    if len(d) != last_raw:
        print('  [ОШИБКА] После последней секции Scavenger.exe есть данные; файл не изменён.')
        return 1
    va = align(max(va + max(vs, rs) for _, vs, va, rs, _ in secs), salign)
    blob, where = bytearray(), {}
    for _, ru in ok:
        if ru not in where:
            where[ru] = base + va + len(blob)
            blob += ru.encode('cp1251') + b'\0'
    raw = align(len(blob), falign)
    struct.pack_into('<8sIIIIIIHHI', d, hdr, SECTION, len(blob), va, raw, len(d), 0, 0, 0, 0, 0x40000040)
    struct.pack_into('<H', d, pe + 6, nsec + 1)
    struct.pack_into('<I', d, opt + 56, align(va + len(blob), salign))   # SizeOfImage
    for o, ru in ok:
        struct.pack_into('<I', d, o + 1, where[ru])
    d += blob + bytes(raw - len(blob))

    tmp = exe + '.tmp'
    with open(tmp, 'wb') as f:
        f.write(d)
    os.replace(tmp, exe)
    print(f'  Scavenger.exe: переведено мест на экране: {len(ok)}' +
          (f'; пропущено: {", ".join(skipped)}' if skipped else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main())
