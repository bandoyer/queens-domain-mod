"""Which finds are shut in behind a locked gate? Used by ../build_data.py.

Takes the walls from the level's meshes, closes every gate that needs a key, lever or puzzle, and lets flood.c
fill the open space. Finds in the same space can be reached from each other without opening such a gate.
Bars and small holes let the flood through, so when in doubt a find counts as reachable.
"""
import array
import collections
import math
import os
import re
import struct
import subprocess
import tempfile

import extract as X
from qd_asset import ObjRef

HERE = os.path.dirname(os.path.abspath(__file__))
# not walls: effect volumes, sky, water, decals, helper shapes
NOT_WALL = re.compile(r"PPC|sky|water|decal|fog|collision|navarea|enemywall|hint|aurora|shadowbox|lightcrack|dome|collider|^(cylinder|cube|plane|sphere)$", re.I)
# worlds of their own that would overlap the real one
ELSEWHERE = {"Intro_Level_00", "998_QueenCutscenes", "900_SipehaWorld"}
DOORISH = re.compile(r"gate|door|barricade|bosswall", re.I)
NOT_DOOR = re.compile(r"Key_|Key_BP|Audio|SecretWall|Lock_BP")
# opens once each of its save IDs is set, by things that happen elsewhere
ALL_IDS = {"AquaBossDoor_BP_C"}
# openers that work as soon as the player stands in front of them
LEVER = re.compile(r"Lever|DaggerButton")
# a wall that asks for a key, each with a small room behind it that holds one find of the category "data"
SEAL = "ScienceSecretWall_C"
# slots for keys that can be taken out again and used elsewhere
LOOSE = "AQR_KeyRecepticle_BP_C"
# an animated door whose shape is not read here: middle and half sizes, from the box that blocks enemies
ANIMATED = {"SecretZoneDoor": ((0, 0, 190), (20, 140, 200))}
NOT_LEAF = re.compile(r"frame|key|lock|recept|crown|necklace|light|glow|rune|break|bust", re.I)


def mesh_points(pak, path, cache={}):
    """(points, triangle corner indices) of a mesh's most detailed version."""
    if path in cache:
        return cache[path]
    cache[path] = None
    name = "QueensDomain/Content/" + path[len("/Game/"):]
    for ext in (".uexp", ".ubulk"):
        if name + ext not in pak.entries:
            continue
        b, i = pak.read(name + ext), 0
        while True:
            i = b.find(b"\x0c\0\0\0", i)
            if i < 0 or i + 16 > len(b):
                break
            _, n, size, n2 = struct.unpack_from("<4i", b, i)
            end = i + 16 + 12 * n
            if size == 12 and n == n2 and n > 2 and end <= len(b):
                v = array.array("f", b[i + 16:end])
                j = end
                while j < len(b) - 12:
                    wide, one, m = struct.unpack_from("<3i", b, j)
                    if wide in (0, 1) and one == 1 and m >= 6 and j + 12 + m <= len(b) and m % (12 if wide else 6) == 0:
                        idx = array.array("I" if wide else "H", b[j + 12:j + 12 + m])
                        if max(idx) < n:
                            cache[path] = ([tuple(v[k:k + 3]) for k in range(0, len(v), 3)], idx)
                            return cache[path]
                    j += 1
            i += 1
    return None


def place(p, loc, rot, scale):
    return tuple(c + o for c, o in zip(rotate(rot, tuple(a * s for a, s in zip(p, scale))), loc))


def rotate(rot, v):
    sp, sy, sr = (math.sin(math.radians(d)) for d in rot)
    cp, cy, cr = (math.cos(math.radians(d)) for d in rot)
    x, y, z = v
    return (x * cp * cy + y * (sr * sp * cy - cr * sy) - z * (cr * sp * cy + sr * sy),
            x * cp * sy + y * (sr * sp * sy + cr * cy) + z * (cy * sr - cr * sp * sy),
            x * sp - y * sr * cp + z * cr * cp)


def transform(p):
    return (p.get("RelativeLocation") or (0.0, 0.0, 0.0), p.get("RelativeRotation") or (0.0, 0.0, 0.0),
            p.get("RelativeScale3D") or (1.0, 1.0, 1.0))


def in_world(pkg, p):
    """Puts a point of a component into the world: through the component and everything it is attached to."""
    chain = [transform(p)]
    while len(chain) < 20:
        up = p.get("AttachParent")
        if not isinstance(up, ObjRef) or up.index <= 0:
            break
        p = pkg.props(pkg.export(up.index))
        chain.append(transform(p))

    def put(q):
        for t in chain:
            q = place(q, *t)
        return q
    return put


def walls(game, pak, maps):
    """World triangles of every level mesh."""
    for m in maps:
        pkg = game.package(X.MAP_DIR + m)
        for e in pkg.exports:
            if pkg.class_of(e)[0] != "StaticMeshComponent":
                continue
            p = pkg.props(e)
            s = p.get("StaticMesh")
            if not isinstance(s, ObjRef) or not s.path:
                continue
            path = s.path.split(".")[0]
            if NOT_WALL.search(path.split("/")[-1]) or not path.startswith("/Game/"):
                continue
            mesh = mesh_points(pak, path)
            if not mesh:
                continue
            pts, idx = mesh
            put = in_world(pkg, p)
            w = [put(q) for q in pts]
            if max(max(q[k] for q in w) - min(q[k] for q in w) for k in range(3)) < 300:
                continue
            for k in range(0, len(idx), 3):
                yield w[idx[k]] + w[idx[k + 1]] + w[idx[k + 2]]
        game._pkg_cache.pop(X.MAP_DIR + m, None)


def door_leaves(game, cls_pkg, seen=None):
    """The moving parts of a door type, or else of the types it builds on: (mesh path, place in the door)."""
    seen = seen or set()
    seen.add(cls_pkg)
    pkg, out = game.package(cls_pkg), []
    for e in pkg.exports:
        if "StaticMeshComponent" in pkg.class_of(e)[0]:
            p = pkg.props(e)
            s = p.get("StaticMesh")
            if isinstance(s, ObjRef) and s.path and not NOT_LEAF.search(s.path.split("/")[-1]):
                out.append((s.path.split(".")[0], transform(p)))
    if not out:
        for n in pkg.names:
            if re.match(r"/Game/.*(Door|Gate)\w*$", n) and n not in seen and not re.search(r"Items|Key|Lock|_SM$|_MI$|_Cue$|_Montage$", n):
                try:
                    out += door_leaves(game, n, seen)
                except (KeyError, FileNotFoundError):
                    continue  # not a type of its own
    return out


def cdo(game, cls_pkg, cache={}):
    if cls_pkg not in cache:
        pkg = game.package(cls_pkg)
        cache[cls_pkg] = next((pkg.props(e) for e in pkg.exports if e.name.startswith("Default__")), {})
    return cache[cls_pkg]


def key_items(game, a):
    """Names of the items a door asks for."""
    return [str(k.path).rsplit(".", 1)[-1] for k, _ in a.prop("KeyItems") or cdo(game, a.class_pkg).get("KeyItems") or ()]


def locked_gates(game, pak, actors):
    """Every door that needs something first, with the box it fills when shut, and what opens it."""
    out, by_name = [], {(a.map, a.name): a for a in actors}
    for a in actors:
        if a.loc is None or not a.class_pkg.startswith("/Game/") or a.cls == SEAL:
            continue
        base = cdo(game, a.class_pkg)
        keys = key_items(game, a)
        if not keys and (not DOORISH.search(a.cls) or NOT_DOOR.search(a.cls)):
            continue
        flag = lambda k: X.is_true(a.prop(k)) if a.prop(k) is not None else X.is_true(base.get(k))  # noqa: E731,B023
        ids, openers, loose = a.guids, [], False
        if keys:  # with several keys: first the door's own save ID, then one for each key put in
            ids, put_in = a.guids[:1], a.guids[1:]
            openers = [{"c": k, "g": put_in[i:i + 1]} for i, k in enumerate(keys)]
        elif a.cls in ALL_IDS:
            ids, openers = [], [{"g": [g]} for g in a.guids]
        for name, guids in a.activated_by:
            by = by_name.get((a.map, name))
            if guids:
                openers.append({"g": guids, "at": by.loc if by and (LEVER.search(by.cls) or by.cls == LOOSE) else None})
                loose = loose or bool(by and by.cls == LOOSE)
        if not (flag("ScriptOpenable") or openers):
            continue
        pkg = game.package(X.MAP_DIR + a.map)
        actor = next(e for e in pkg.exports if e.name == a.name)
        root = pkg.props(actor).get("RootComponent")
        rt = transform(pkg.props(pkg.export(root.index))) if isinstance(root, ObjRef) and root.index > 0 else (a.loc, (0, 0, 0), (1, 1, 1))
        lo, hi = [1e30] * 3, [-1e30] * 3
        for path, (loc, rot, scale) in door_leaves(game, a.class_pkg):
            mesh = mesh_points(pak, path)
            for q in mesh[0] if mesh else ():
                q = place(q, loc, rot, scale)
                lo, hi = [min(x, y) for x, y in zip(lo, q)], [max(x, y) for x, y in zip(hi, q)]
        for name, (mid, half) in ANIMATED.items():
            if a.cls.startswith(name):
                lo, hi = [m - h for m, h in zip(mid, half)], [m + h for m, h in zip(mid, half)]
        if lo[0] > hi[0]:
            print("no shape for", a.cls, a.name)
            continue
        mid = [(x + y) / 2 for x, y in zip(lo, hi)]
        half = [(y - x) / 2 * abs(s) for x, y, s in zip(lo, hi, rt[2])]
        axes = [rotate(rt[1], v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]
        out.append({"a": a, "box": (place(mid, *rt), axes, half), "ids": ids, "openers": openers, "loose": loose,
                    "need": len(openers) if keys or a.cls in ALL_IDS else min(a.prop("ActivationsNeededForOpen") or 1, max(len(openers), 1))})
    return out


def loose_keys(game, actors):
    """The keys that can be taken out again: their names, and the save IDs of all slots for them."""
    slots = [a for a in actors if a.cls == LOOSE]
    names = [str(k.path).rsplit(".", 1)[-1] for k in cdo(game, slots[0].class_pkg)["ValidKeys"]]
    return names, [g for a in slots for g in a.guids]


def spaces(game, actors, places):
    """places: (x, y, z), or None to skip. -> the space each place is in (0 if unknown), the locked gates,
    and for each gate {space that touches it: how many cells}. Each lever and slot gets the space it is in."""
    pak = game.pak
    gates = locked_gates(game, pak, actors)
    levers, asked = [o for g in gates for o in g["openers"] if o.get("at")], len(places)
    places = places + [o["at"] for o in levers]
    known = [p for p in places if p]
    lo = [min(p[k] for p in known) - 10000 for k in range(3)]
    hi = [max(p[k] for p in known) + 10000 for k in range(3)]
    with tempfile.TemporaryDirectory() as tmp:
        exe, feed = os.path.join(tmp, "flood"), os.path.join(tmp, "in")
        subprocess.run(["gcc", "-O2", "-o", exe, os.path.join(HERE, "flood.c"), "-lm"], check=True)
        with open(feed, "w") as f:
            for t in walls(game, pak, sorted({a.map for a in actors} - ELSEWHERE)):
                if all(lo[i % 3] < v < hi[i % 3] for i, v in enumerate(t)):  # not the backdrops far away
                    f.write("T " + " ".join(f"{v:.1f}" for v in t) + "\n")
            for g in gates:
                c, axes, half = g["box"]
                f.write("G " + " ".join(f"{v:.4f}" for v in (*c, *axes[0], *axes[1], *axes[2], *half)) + "\n")
            for p in known:
                f.write("F " + " ".join(f"{v:.1f}" for v in p) + "\n")
        with open(feed) as f:
            lines = subprocess.run([exe], stdin=f, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, check=True).stdout.splitlines()
    found = iter(int(ln.split()[0]) for ln in lines[:len(known)])
    touch = [{int(s): int(n) for s, n in (x.split(":") for x in ln.split())} for ln in lines[len(known):]]
    where = [next(found) if p else 0 for p in places]
    for o, w in zip(levers, where[asked:]):
        o["space"] = w
    return where[:asked], gates, touch
