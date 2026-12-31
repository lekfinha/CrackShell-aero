#!/usr/bin/env python3
"""Baja el arte de terceros desde los sitios de sus autores y lo deja en su lugar.

    python3 assets.py             todo lo que se pueda
    python3 assets.py --sin-grub  sin los temas de GRUB, que son lo más pesado
    python3 assets.py milkdrop    los presets y texturas de MilkDrop (18 MB)
    python3 assets.py iconos      el tema de iconos de Windows 7, para Dolphin (190 MB)
    python3 assets.py partes      sólo anota qué partes hay (assets/parts.json)

assets.json dice de dónde sale cada archivo y su huella SHA-256: lo que llega
distinto se descarta, y esa parte de la shell sigue con su versión libre. Lo que
ya está no se vuelve a bajar ni se pisa. Lo retocado se rehace aquí mismo desde
el original (retoques.py). Dos sitios sólo se pueden bajar a mano: sus archivos
se buscan en Descargas. Sólo usa Python, Pillow, rsvg-convert y uv.
"""
import hashlib, http.client, importlib.util, io, json, os, shutil, socket, subprocess, sys, tarfile, tempfile, time, urllib.parse, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent
APPS = ROOT / ".local/share/icons/CrackShell-Aero"
ICONS = ROOT / ".config/quickshell/assets/icons"
PARTS = ROOT / ".config/quickshell/assets/parts.json"
LIMIT = 80_000_000  # ninguna fuente pesa más

# Colecciones enteras, que van a tu carpeta personal: (dirección, qué carpeta de adentro, destino)
SHARE = Path.home() / ".local/share"
PROJECTM = "https://codeload.github.com/projectM-visualizer/presets-%s/tar.gz/%s"
COLLECTIONS = {
    "milkdrop": [
        (PROJECTM % ("cream-of-the-crop", "0180df21f5e0bd39b9060cc5de420ed2f1f9e509"), "", SHARE / "milkdrop/presets/cream"),
        (PROJECTM % ("milkdrop-original", "e03b83e3338d8f1ed6cbcf908c719f249ef24288"), "", SHARE / "milkdrop/presets/winamp-original"),
        (PROJECTM % ("projectm-classic", "14a6244a7d32eb7e114e1a92d1cb93358cdcc54a"), "", SHARE / "milkdrop/presets/projectm-classic"),
        (PROJECTM % ("milkdrop-texture-pack", "6368812f27bc747b517218fbf89d21d59afce4d9"), "textures/", SHARE / "milkdrop/textures"),
    ],
    "iconos": [("kde:2094078:1", "", SHARE / "icons/Win7-plasma5up-scalable-icontheme-blackysgate.de")],
}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def fetch(url, limit=LIMIT):
    if url.startswith("kde:"):  # KDE Store y OpenDesktop: el enlace se pide cada vez
        _, item, number = url.split(":")
        info = json.loads(fetch(f"https://api.kde-look.org/ocs/v1/content/data/{item}?format=json"))
        url = info["data"][0]["downloadlink" + number]
    if not url.startswith(("https://", "http://")):
        raise ValueError("dirección rara: " + url)
    request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (CrackShell Aero)"})
    for wait in (2, 5, None):  # los sitios a veces tropiezan
        try:
            with urllib.request.urlopen(request, timeout=30) as answer:
                data = answer.read(limit + 1)
            break
        except (OSError, http.client.HTTPException) as error:
            if wait is None or getattr(error, "code", 500) in (403, 404, 410) or isinstance(getattr(error, "reason", None), socket.gaierror):
                raise  # no existe, o no hay red: insistir no sirve
            time.sleep(wait)
    if len(data) > limit:
        raise ValueError("pesa demasiado")
    return data


def archive(data):
    """{nombre: contenido} de un zip o un tar, sin escribir nada en el disco."""
    if zipfile.is_zipfile(io.BytesIO(data)):
        with zipfile.ZipFile(io.BytesIO(data)) as z:
            out = {}
            for info in z.infolist():
                if info.is_dir() or info.file_size > LIMIT:
                    continue
                name = info.orig_filename
                for info.orig_filename in (name, name.replace("\\", "/")):  # hay zips con un nombre de cada forma
                    try:
                        out[info.filename.replace("\\", "/")] = z.read(info)
                        break
                    except (zipfile.BadZipFile, RuntimeError, NotImplementedError):
                        pass  # el de Need for Speed trae uno dañado, que no se usa
            return out
    with tarfile.open(fileobj=io.BytesIO(data)) as t:
        # Sin la primera carpeta: en GitHub lleva el número de la versión.
        return {m.name.split("/", 1)[-1]: t.extractfile(m).read() for m in t if m.isfile() and m.size <= LIMIT}


def in_downloads(pattern):
    """Lo que la persona bajó a mano: archivos o carpetas."""
    try:
        folder = subprocess.run(["xdg-user-dir", "DOWNLOAD"], capture_output=True, text=True).stdout.strip()
    except OSError:
        folder = ""
    places = {Path(p) for p in (folder, Path.home() / "Downloads", Path.home() / "Descargas") if p}
    return [found for place in places for found in sorted(place.glob(pattern))]


def by_hash(paths):
    """{huella: contenido} de unos zips o carpetas."""
    out = {}
    for found in paths:
        if found.is_dir():
            out.update((sha(d), d) for f in found.rglob("*") if f.is_file() and f.stat().st_size < LIMIT for d in [f.read_bytes()])
        elif zipfile.is_zipfile(found):
            out.update((sha(d), d) for d in archive(found.read_bytes()).values())
    return out


def member(files, name, opened):
    """'a.gadget!/images/x.png': un archivo que está dentro de otro."""
    outer, _, inner = name.partition("!/")
    if not inner:
        return files[outer]
    if outer not in opened:
        opened[outer] = archive(files[outer])
    return opened[outer][inner]


def put(path, data):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(target.name + ".bajando")
    temporary.write_bytes(data)
    temporary.replace(target)


def there(path):
    return os.path.lexists(ROOT / path)


def convert(kind, data, targets):
    """Lo que no se usa tal como viene: los mismos conversores con que se hizo."""
    with tempfile.TemporaryDirectory() as folder:
        folder = Path(folder)
        if kind.startswith("wmz:"):  # una skin de Windows Media Player
            skin = kind[4:]
            for name, content in archive(data).items():
                inside = (folder / "skin" / name).resolve()
                if folder.resolve() not in inside.parents:
                    raise ValueError("ruta rara: " + name)
                inside.parent.mkdir(parents=True, exist_ok=True)
                inside.write_bytes(content)
                # En Windows daba igual, y cada skin escribe los nombres a su manera.
                inside.with_name(inside.name.lower()).write_bytes(content)
            source = next((folder / "skin").rglob("*.[wW][mM][sS]"), folder / "skin/x").parent
            # Escribe dos carpetas más arriba también; aquí sólo interesa el arte.
            tool = folder / "a/b/wmp-import.py"
            tool.parent.mkdir(parents=True)
            (folder / "modules/infoPanel/tabs/media/skin").mkdir(parents=True)
            tool.write_bytes((ICONS / "wmp-import.py").read_bytes())
            subprocess.run([sys.executable, "-I", "-W", "ignore", tool, skin, source], check=True, capture_output=True)
            for path in targets:
                put(path, (tool.parent / skin / Path(path).name).read_bytes())
        elif kind == "ico":  # el más grande y de más colores de los que trae
            from PIL import Image

            icon = Image.open(io.BytesIO(data))
            size = max(icon.ico.sizes())
            out = io.BytesIO()
            icon.ico.getimage(size).convert("RGBA").save(out, "PNG")
            for path in targets:
                put(path, out.getvalue())


def collection(url, inside, target):
    """Una carpeta entera. Se arma al lado y se pone de una vez: o queda completa o no queda."""
    if os.path.lexists(target):
        return f"  {target.name}: ya estaba"
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent, prefix=".bajando-") as folder:
        ready, count = Path(folder) / "listo", 0
        ready.mkdir()
        with tarfile.open(fileobj=io.BytesIO(fetch(url, 400_000_000))) as t:
            for m in t:
                name = m.name.partition("/")[2]
                # Suelto en la raíz del tema viene un instalador y otras cosas que no hacen falta.
                if not name.startswith(inside) or not name[len(inside):] or (url.startswith("kde:") and "/" not in name and m.isfile() and name != "index.theme"):
                    continue
                try:
                    t.extract(m.replace(name=name[len(inside):], deep=False), ready, filter="data")
                    count += m.isfile()
                except tarfile.FilterError:
                    pass  # enlaces a la carpeta de quien hizo el tema
        ready.rename(target)
    return f"  {target.name}: {count} archivos"


def nyan(pack, targets):
    """Con el mismo importador del panel de música."""
    spec = importlib.util.spec_from_file_location("nyan", ICONS / "nyan/import.py")
    tool = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(tool)
    with tempfile.TemporaryDirectory() as folder:
        sheet = tool.sheet_in(str(pack))
        if sheet is None:
            raise ValueError("no trae la hoja de sprites")
        try:
            tool.cut(sheet, folder)
        except SystemExit:  # así avisa cuando la hoja no le sirve
            raise ValueError("no es una hoja de sprites conocida") from None
        for path in targets:
            put(path, (Path(folder) / Path(path).name).read_bytes())


def download(source, wanted):
    """Una fuente y lo que hace falta de ella: {ruta: [dentro, huella]}."""
    wanted = {path: spec for path, spec in wanted.items() if not there(path)}
    if not wanted:
        return source["name"], 0, 0, None
    try:
        if "manual" in source:
            found = in_downloads(source["manual"])
            if not found:
                return source["name"], 0, 0, None
            if source.get("convert") == "nyan":
                nyan(found[0], list(wanted))
                return source["name"], len(wanted), 0, None
            data, files = None, by_hash(found)
        else:
            data = fetch(source["url"])
        if "convert" in source:
            if sha(data) != source["sha256"]:
                raise ValueError("no es el mismo archivo de siempre")
            convert(source["convert"], data, list(wanted))
            return source["name"], len(wanted), 0, None
        if data is not None:
            files = archive(data) if source.get("archive", True) else {"": data}
        opened, bad = {}, 0

        def original(inside, digest):
            content = member(files, digest if "manual" in source else inside, opened)
            if sha(content) != digest:
                raise ValueError("no es el mismo archivo de siempre")
            return content

        for path, (inside, *how) in wanted.items():
            try:
                if isinstance(inside, list):  # [[original, huella], …], retoque, sus números
                    from retoques import make

                    content = make(how[0], [original(*one) for one in inside], how[1:])
                else:
                    content = original(inside, how[0])
            except Exception:
                bad += 1
            else:
                put(path, content)
        return source["name"], len(wanted) - bad, bad, None
    except Exception as error:  # un sitio caído no detiene a los demás
        return source["name"], 0, len(wanted), f"{type(error).__name__}: {error}"


def gloss(names):
    """Relieve para los iconos de los programas instalados que nunca tuvieron versión antigua."""
    data = [Path.home() / ".local/share", Path("/var/lib/flatpak/exports/share"), Path("/usr/share")]
    done = misses = 0
    for name in names:
        target = APPS / f"256x256/apps/{name}.png"
        found = [f for d in data for size in ("512x512", "256x256", "scalable", "192x192", "128x128")
                 for f in (d / f"icons/hicolor/{size}/apps").glob(name + ".[ps][nv]g")]
        found += [f for f in (Path("/usr/share/pixmaps") / (name + e) for e in (".png", ".svg")) if f.exists()]
        if misses > 1:  # sin red, uv no tiene con qué: no insistir veinte veces
            break
        if target.exists() or not found or not shutil.which("uv"):
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory() as folder:
            logo = found[0]
            try:
                if logo.suffix == ".svg":
                    logo = Path(folder) / "logo.png"
                    subprocess.run(["rsvg-convert", "-a", "-w", "256", "-h", "256", found[0], "-o", logo], check=True, capture_output=True)
                ready = Path(folder) / "listo.png"
                subprocess.run(["uv", "run", "-q", "--script", APPS / "gloss.py", logo, ready], check=True, capture_output=True, timeout=120)
                put(target.relative_to(ROOT), ready.read_bytes())
                done += 1
            except (OSError, subprocess.SubprocessError):
                misses += 1  # se queda con el icono de siempre
    return done


def parts(manifest):
    """Las partes que están enteras; Skins.qml ofrece sólo esas."""
    have = [part for part, files in manifest["parts"].items() if all(there(f) for f in files)]
    text = json.dumps({"parts": sorted(have)}, indent=0) + "\n"
    if not PARTS.exists() or PARTS.read_text() != text:
        PARTS.write_text(text)
    return have


def main():
    for name in sys.argv[1:]:
        if name in COLLECTIONS:
            with ThreadPoolExecutor(4) as pool:
                for line in pool.map(lambda one: collection(*one), COLLECTIONS[name]):
                    print(line)
            return
    manifest = json.loads((ROOT / "assets.json").read_text())
    if "partes" not in sys.argv:
        jobs = {}
        for path, (source, *spec) in manifest["files"].items():
            if "--sin-grub" in sys.argv and path.startswith("grub/"):
                continue
            jobs.setdefault(source, {})[path] = spec
        sources = manifest["sources"]
        failed, totals = 0, {}
        with ThreadPoolExecutor(4) as pool:
            for name, done, bad, error in pool.map(lambda key: download(sources[key], jobs[key]), jobs):
                totals[name] = totals.get(name, 0) + done
                if bad:
                    failed += bad
                    print(f"  {name}: {bad} sin poner ({error or 'no coinciden con su huella'})")
        for name, done in totals.items():
            if done:
                print(f"  {name}: {done}")
        missing = [sources[key]["name"] for key, wanted in jobs.items() if "manual" in sources[key] and not all(map(there, wanted))]
        if missing:
            print("  A mano, si los quieres (el README dice cómo):", *missing, sep="\n    - ")
        for folder in {found.parent for found in in_downloads("*Nyan*- All files*")}:  # los que no vienen incluidos
            subprocess.run([sys.executable, ICONS / "nyan/import.py", "--all", folder])
        shiny = gloss(manifest["gloss"])
        if shiny:
            print(f"  iconos de programas con relieve: {shiny}")
        for path, target in manifest["links"].items():
            if not there(path) and (ROOT / path).parent.is_dir():
                os.symlink(target, ROOT / path)
        if failed:
            print("Lo que faltó queda con su versión libre. Se puede volver a intentar.")
    have = parts(manifest)
    print(f"Partes: {len(have)} de {len(manifest['parts'])}")


if __name__ == "__main__":
    main()
