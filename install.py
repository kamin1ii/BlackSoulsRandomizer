"""Adds the randomizer to a copy of BLACK SOULS. Seed and options are set on the game's title screen."""
import json
import os
import random
import re
import shutil
import struct
import sys
import zlib
from pathlib import Path

SCRIPTS_NAME = "Data/Scripts.rvdata2"
MOD_SCRIPT_TITLE = "Randomizer"
# optional parts, both off unless picked in the installer
EXTRAS = {"controller": "Controller support (Xbox pads)", "window": "Window resizing (drag the edges or press F6)"}
EXTRAS_FILE = "Randomizer/install.txt"
DEFAULT_FOLDER = "BLACK SOULS Randomizer"
BUNDLE = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent))
VERSION = re.search(r'VERSION = "([^"]+)"', (BUNDLE / "game" / "rando.rb").read_text(encoding="utf-8")).group(1)


def read_archive(archive):
    raw = Path(archive).read_bytes()
    if raw[:8] != b"RGSSAD\x00\x03":
        raise ValueError("Game.rgss3a is not an RGSS3 archive")
    seed = struct.unpack_from("<I", raw, 8)[0]
    key = (seed * 9 + 3) & 0xFFFFFFFF
    kb = struct.pack("<I", key)
    entries = []
    pos = 12
    while True:
        offset, size, file_key, name_len = (v ^ key for v in struct.unpack_from("<4I", raw, pos))
        pos += 16
        if offset == 0:
            break
        name = bytes(b ^ kb[i % 4] for i, b in enumerate(raw[pos:pos + name_len]))
        pos += name_len
        entries.append([name, file_key, raw[offset:offset + size]])
    return seed, entries


def write_archive(path, seed, entries):
    key = (seed * 9 + 3) & 0xFFFFFFFF
    kb = struct.pack("<I", key)
    offset = 12 + sum(16 + len(name) for name, _, _ in entries) + 16
    with open(path, "wb") as f:
        f.write(b"RGSSAD\x00\x03" + struct.pack("<I", seed))
        for name, file_key, blob in entries:
            f.write(struct.pack("<4I", offset ^ key, len(blob) ^ key, file_key ^ key, len(name) ^ key))
            f.write(bytes(b ^ kb[i % 4] for i, b in enumerate(name)))
            offset += len(blob)
        f.write(struct.pack("<4I", key, key, key, key))
        for _, _, blob in entries:
            f.write(blob)


def decrypt(data, key):
    out = bytearray(len(data))
    padded = data + bytes(-len(data) % 4)
    for i in range(0, len(padded), 4):
        (word,) = struct.unpack_from("<I", padded, i)
        n = min(4, len(data) - i)
        out[i:i + n] = struct.pack("<I", word ^ key)[:n]
        key = (key * 7 + 3) & 0xFFFFFFFF
    return bytes(out)


class Reader:
    def __init__(self, data):
        self.d = data
        self.p = 2
        self.syms = []

    def byte(self):
        b = self.d[self.p]
        self.p += 1
        return b

    def long(self):
        c = struct.unpack_from("b", self.d, self.p)[0]
        self.p += 1
        if c == 0:
            return 0
        if 5 <= c <= 127:
            return c - 5
        if -128 <= c <= -5:
            return c + 5
        n = abs(c)
        v = int.from_bytes(self.d[self.p:self.p + n], "little")
        self.p += n
        return v if c > 0 else v - (1 << (8 * n))

    def raw(self):
        n = self.long()
        b = self.d[self.p:self.p + n]
        self.p += n
        return b

    def sym(self):
        t = chr(self.byte())
        if t == ":":
            s = self.raw().decode("utf-8", "replace")
            self.syms.append(s)
            return s
        if t == ";":
            return self.syms[self.long()]
        raise ValueError("unexpected symbol type " + t)

    def read(self):
        t = chr(self.byte())
        if t == "i":
            return self.long()
        if t == "I":
            v = self.read()
            for _ in range(self.long()):
                self.sym()
                self.read()
            return v
        if t == '"':
            return self.raw()
        if t == "[":
            return [self.read() for _ in range(self.long())]
        if t in "TF0":
            return {"T": True, "F": False, "0": None}[t]
        raise ValueError("unexpected marshal type " + t)


def w_long(n):
    if n == 0:
        return b"\x00"
    if 0 < n < 123:
        return struct.pack("b", n + 5)
    if -124 < n < 0:
        return struct.pack("b", n - 5)
    for size in range(1, 5):
        if 0 < n < (1 << (8 * size)):
            return struct.pack("b", size) + n.to_bytes(size, "little")
        if -(1 << (8 * size)) <= n < 0:
            return struct.pack("b", -size) + (n + (1 << (8 * size))).to_bytes(size, "little")
    raise ValueError("number too large")


def dump_scripts(scripts):
    out = bytearray(b"\x04\x08[") + w_long(len(scripts))
    sym_written = False

    def utf8(value):
        nonlocal sym_written
        part = b'I"' + w_long(len(value)) + value + w_long(1)
        part += b";" + w_long(0) if sym_written else b":" + w_long(1) + b"E"
        sym_written = True
        return part + b"T"

    for sid, name, code in scripts:
        out += b"[" + w_long(3)
        out += b"i" + w_long(sid) if isinstance(sid, int) else utf8(sid)
        out += utf8(name)
        out += b'"' + w_long(len(code)) + code
    return bytes(out)


def mod_source(extras):
    names = ["rando_data.rb", "rando.rb", "rando_overlay.rb", "rando_map.rb"]
    if extras["controller"]:
        names.insert(0, "rando_pad.rb")
    if extras["window"]:
        names.append("rando_window.rb")
    return "\n".join((BUNDLE / "game" / name).read_text(encoding="utf-8") for name in names)


def save_extras(target, extras):
    lines = [f"{key}={'true' if on else 'false'}" for key, on in extras.items()]
    (target / EXTRAS_FILE).write_text("\n".join(lines) + "\n", encoding="utf-8")


def load_extras(target):
    """What an installed copy was set up with, copies from before 1.0.4 had both."""
    path = target / EXTRAS_FILE
    if not path.exists():
        older = (target / "Randomizer").is_dir()
        return {key: older for key in EXTRAS}
    extras = dict.fromkeys(EXTRAS, False)
    for line in path.read_text(encoding="utf-8").splitlines():
        key, _, value = line.partition("=")
        if key in extras:
            extras[key] = value.strip() == "true"
    return extras


def build_scripts(original, source):
    scripts = [e for e in Reader(original).read() if e[1] != MOD_SCRIPT_TITLE.encode()]
    entry = [str(random.randint(10000000, 99999999)).encode(), MOD_SCRIPT_TITLE.encode(),
             zlib.compress(source.replace("\r\n", "\n").encode("utf-8"))]
    # right before Main so every game script is already loaded
    scripts.insert(len(scripts) - 1, entry)
    return dump_scripts(scripts)


def find_game_root(folder):
    folder = Path(folder)
    if (folder / "Game.rgss3a").exists():
        return folder
    for child in folder.iterdir():
        if child.is_dir() and (child / "Game.rgss3a").exists():
            return child
    raise FileNotFoundError(f"No Game.rgss3a in {folder}, pick the folder that holds Game.exe")


def install_overlay(target, entries, log):
    """Copies the stream overlay next to the game and the walking sprites its cards draw."""
    folder = target / "Randomizer" / "overlay"
    shutil.copytree(BUNDLE / "game" / "overlay", folder, dirs_exist_ok=True)
    (folder / "img").mkdir(exist_ok=True)
    text = (folder / "sprites.js").read_text(encoding="utf-8")
    sprites = json.loads(text.split("=", 1)[1].strip().rstrip(";"))
    wanted = {"Graphics/Characters/" + info["sheet"] + ".png": info["file"] for info in sprites.values()}
    for name, file_key, blob in entries:
        out = wanted.pop(name.decode("utf-8").replace("\\", "/"), None)
        if out:
            (folder / "img" / out).write_bytes(decrypt(blob, file_key))
    # sheets the game borrows from the RPG Maker runtime are not in its archive
    for name, out in wanted.items():
        for root in (target, rtp_folder()):
            if root and (root / name).is_file():
                shutil.copy2(root / name, folder / "img" / out)
                break
        else:
            log(f"Could not find {name} for the overlay")
    log(f"Stream overlay in {folder}")


def rtp_folder():
    try:
        import winreg
        with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Enterbrain\RGSS3\RTP") as key:
            return Path(winreg.QueryValueEx(key, "RPGVXAce")[0])
    except OSError:
        default = Path(r"C:\Program Files (x86)\Common Files\Enterbrain\RGSS3\RPGVXAce")
        return default if default.is_dir() else None


def install_sharp(target, extras, log):
    """The engine smooths the picture when the window is bigger, this dll keeps the pixels sharp. Delete it to go back."""
    dll = target / "Randomizer" / "rando_sharp.dll"
    shaders = target / "Randomizer" / "upscale"
    if not extras["window"]:
        # only the window resizing script loads these
        dll.unlink(missing_ok=True)
        shutil.rmtree(shaders, ignore_errors=True)
        return
    shutil.copy2(BUNDLE / "game" / "sharp" / "rando_sharp.dll", dll)
    shutil.copytree(BUNDLE / "game" / "upscale", shaders, dirs_exist_ok=True)
    log("Window resizing added")


def patch_archive(source, target, extras):
    """Writes the game's archive to target with the mod in its scripts, every other file stays as it is."""
    seed, entries = read_archive(source)
    for entry in entries:
        name, file_key, blob = entry
        if name.decode("utf-8").replace("\\", "/") == SCRIPTS_NAME:
            entry[2] = decrypt(build_scripts(decrypt(blob, file_key), mod_source(extras)), file_key)
            break
    else:
        raise FileNotFoundError(SCRIPTS_NAME)
    temp = target.with_name(target.name + ".tmp")
    write_archive(temp, seed, entries)
    os.replace(temp, target)
    return entries


def finish(target, entries, extras, log):
    (target / "Randomizer").mkdir(exist_ok=True)
    save_extras(target, extras)
    install_overlay(target, entries, log)
    install_sharp(target, extras, log)


def update(target, extras=None, log=print):
    """Swaps the mod inside an installed copy, censor edits and other changed files stay."""
    target = Path(target)
    extras = extras or load_extras(target)
    entries = patch_archive(target / "Game.rgss3a", target / "Game.rgss3a", extras)
    finish(target, entries, extras, log)
    log(f"Updated to version {VERSION}")


def install(source, target=None, extras=None, log=print):
    source = find_game_root(source)
    target = Path(target) if target else source.parent / (source.name + " Randomizer")
    if source.resolve() == target.resolve():
        raise ValueError("Install to a different folder, your normal game stays as it is")
    if (source / "Randomizer").is_dir():
        raise ValueError(f"{source} already has the randomizer. Pick your normal BLACK SOULS folder, or use Update for this one")
    # installing over a copy would bring back the original game files, Update keeps its saves and edits
    if (target / "Randomizer").is_dir():
        raise ValueError(f"{target} already has the randomizer. Use Update to update it")

    def skip_saves(_dir, names):
        return [n for n in names if n.lower().startswith("save") and ".rvdata2" in n.lower()]

    log(f"Copying the game to {target}")
    shutil.copytree(source, target, ignore=skip_saves, dirs_exist_ok=True)
    log("Adding the randomizer script")
    extras = extras or dict.fromkeys(EXTRAS, False)
    entries = patch_archive(source / "Game.rgss3a", target / "Game.rgss3a", extras)
    finish(target, entries, extras, log)
    log(f"Done, version {VERSION}. Start {target / 'Game.exe'} and open Randomizer Options on the title screen.")
    return target


def gui():
    import threading
    import tkinter as tk
    from tkinter import filedialog, messagebox

    title = "BLACK SOULS Randomizer"
    root = tk.Tk()
    root.title(f"{title} v{VERSION}")
    root.resizable(False, False)
    icon = BUNDLE / "assets" / "icon.ico"
    if icon.exists():
        root.iconbitmap(default=str(icon))
    game = tk.StringVar()
    place = tk.StringVar()
    installed = tk.StringVar()
    status = tk.StringVar(value="Install copies your game to a new folder and adds the randomizer there, your normal game and saves are not touched. Update moves an installed randomizer to this version and keeps its saves and edits.")
    picked = {key: tk.BooleanVar(value=False) for key in EXTRAS}
    buttons = []

    def browse_game():
        chosen = filedialog.askdirectory(title="Your BLACK SOULS folder, the one with Game.exe")
        if not chosen:
            return
        game.set(chosen)
        if not place.get():
            place.set(str(Path(chosen).parent / DEFAULT_FOLDER))

    def browse_place():
        chosen = filedialog.askdirectory(title="Install to")
        if not chosen:
            return
        # like other installers, a folder that already has files gets the randomizer's own folder inside it
        folder = Path(chosen)
        if any(folder.iterdir()):
            folder = folder / DEFAULT_FOLDER
        place.set(str(folder))

    def browse_installed():
        chosen = filedialog.askdirectory(title="Your installed randomizer folder")
        if not chosen:
            return
        installed.set(chosen)
        # show what it was installed with, Update keeps whatever is ticked
        for key, on in load_extras(Path(chosen)).items():
            picked[key].set(on)

    def busy(on):
        for button in buttons:
            button.config(state="disabled" if on else "normal")

    def start(job):
        busy(True)

        def work():
            try:
                job()
            except Exception as error:
                root.after(0, messagebox.showerror, title, str(error))
            root.after(0, busy, False)

        threading.Thread(target=work, daemon=True).start()

    def log(text):
        root.after(0, status.set, text)

    def run_install():
        if not game.get() or not place.get().strip():
            messagebox.showerror(title, "Pick your BLACK SOULS folder and where to install first.")
            return
        extras = {key: var.get() for key, var in picked.items()}
        start(lambda: install(game.get(), place.get().strip(), extras=extras, log=log))

    def run_update():
        if not installed.get():
            messagebox.showerror(title, "Pick your installed randomizer folder first.")
            return
        if not (Path(installed.get()) / "Randomizer").is_dir():
            messagebox.showerror(title, "That folder has no randomizer in it, pick the folder you installed to before.")
            return
        extras = {key: var.get() for key, var in picked.items()}
        start(lambda: update(installed.get(), extras=extras, log=log))

    def section(row, text):
        tk.Label(root, text=text, font=("TkDefaultFont", 10, "bold")).grid(row=row, column=0, columnspan=3, sticky="w", padx=8, pady=(10, 2))

    def field(row, label, var, command=None):
        tk.Label(root, text=label).grid(row=row, column=0, sticky="w", padx=8)
        tk.Entry(root, textvariable=var, width=52).grid(row=row, column=1, pady=2)
        if command:
            tk.Button(root, text="Browse", command=command).grid(row=row, column=2, padx=8)

    section(0, "Install")
    field(1, "BLACK SOULS folder", game, browse_game)
    field(2, "Install to", place, browse_place)
    install_button = tk.Button(root, text="Install", command=run_install, width=16)
    install_button.grid(row=3, column=1, pady=6)
    section(4, "Update")
    field(5, "Installed folder", installed, browse_installed)
    update_button = tk.Button(root, text="Update", command=run_update, width=16)
    update_button.grid(row=6, column=1, pady=6)
    buttons.extend([install_button, update_button])
    section(7, "Optional features")
    for row, (key, label) in enumerate(EXTRAS.items(), start=8):
        tk.Checkbutton(root, text=label, variable=picked[key]).grid(row=row, column=0, columnspan=3, sticky="w", padx=8)
    tk.Label(root, textvariable=status, wraplength=520, justify="left").grid(row=8 + len(EXTRAS), column=0, columnspan=3, padx=8, pady=(8, 10), sticky="w")
    root.mainloop()


def cli(args):
    """install.py <game folder> [copy folder] [--controller] [--window], or install.py --update <copy folder>"""
    flags = [a for a in args if a.startswith("--")]
    paths = [a for a in args if not a.startswith("--")]
    if "--update" in flags:
        update(paths[0])
        return
    extras = {key: "--" + key in flags for key in EXTRAS}
    install(paths[0], paths[1] if len(paths) > 1 else None, extras)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        cli(sys.argv[1:])
    else:
        gui()
