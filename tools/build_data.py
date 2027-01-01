#!/usr/bin/env python3
"""Writes mods/SecretSense/Scripts/data.lua: every one-time find in the game, with its save IDs.

Run again after a game update:  python3 -I tools/build_data.py [game folder]
Needs gcc, and takes about ten minutes (most of it in rooms/, which works out what is behind locked gates).
Only reads the game's files. Names are left out on purpose, so the data file holds no item spoilers,
except the keys of the locked chests: the save only knows those by name.
"""
import collections
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "extractor"), os.path.join(HERE, "rooms")]
import extract as X  # noqa: E402
from qd_asset import ObjRef  # noqa: E402
from qd_pak import Pak  # noqa: E402
import rooms  # noqa: E402

GAME = os.path.expanduser("~/.local/share/Steam/steamapps/common/QueensDomain")
OUT = os.path.join(HERE, "..", "mods", "SecretSense", "Scripts", "data.lua")

# the extractor's categories -> the types the panel shows
KIND = {
    "wall": "door", "chest": "chest", "key": "key",
    "weapon": "gear", "throwable": "gear", "accessory": "gear",
    "upgrade": "upgrade", "meal": "upgrade", "energy": "upgrade", "fragment": "upgrade", "data": "upgrade", "ink": "upgrade",
    "skull": "relic", "egg": "relic", "treasure": "relic", "lizard": "relic",
}
# Second part of a section's title, where one region has several sections.
PART = {
    "110_GR_dungeon": "Dungeon", "120_GR_goldenroom": "Side room", "125_GR_CubeHall": "Hall", "130_GR_outerisles": "Outer isles",
    "210_AQ_underground": "Underground", "310_LIB_exterior": "Exterior", "320_LIB_basement": "Basement",
    "400_MAUS_entrance": "Entrance", "420_MAUS_mid": "Middle", "450_MAUS_darkmaze": "Depths",
    "510_AUT_droptunnel": "Tunnel", "610_Castle_Ext": "Exterior",
}


# The outdoor terrain shell is a map of its own; what lies on it belongs to the isle.
MERGE = {"070_UpperShell": "100_GR"}


def rotate(rot, v):
    """v turned by an Unreal rotator (pitch, yaw, roll in degrees)."""
    sp, sy, sr = (math.sin(math.radians(d)) for d in rot)
    cp, cy, cr = (math.cos(math.radians(d)) for d in rot)
    x, y, z = v
    return (x * cp * cy + y * (sr * sp * cy - cr * sy) - z * (cr * sp * cy + sr * sy),
            x * cp * sy + y * (sr * sp * sy + cr * cy) + z * (cy * sr - cr * sp * sy),
            x * sp - y * sr * cp + z * cr * cp)


def fix_attached(game, finds):
    """The extractor reads positions relative to the parent; follow the parents of attached actors."""
    moved = 0
    by_map = collections.defaultdict(list)
    for e in finds:
        by_map[e["a"].map].append(e["a"])
    for m, actors in by_map.items():
        pkg = game.package(X.MAP_DIR + m)
        roots = {x.name: pkg.props(x).get("RootComponent") for x in pkg.exports if x.name in {a.name for a in actors}}
        for a in actors:
            root = roots.get(a.name)
            if not isinstance(root, ObjRef) or root.index <= 0:
                continue
            start = pkg.props(pkg.export(root.index)).get("RelativeLocation") or (0.0, 0.0, 0.0)
            shift = tuple(a.loc[i] - start[i] for i in range(3))
            pos, comp, hops = start, pkg.props(pkg.export(root.index)).get("AttachParent"), 0
            while isinstance(comp, ObjRef) and comp.index > 0 and hops < 20:
                p = pkg.props(pkg.export(comp.index))
                scale = p.get("RelativeScale3D") or (1.0, 1.0, 1.0)
                pos = rotate(p.get("RelativeRotation") or (0.0, 0.0, 0.0), tuple(pos[i] * scale[i] for i in range(3)))
                base = p.get("RelativeLocation") or (0.0, 0.0, 0.0)
                pos = tuple(pos[i] + base[i] for i in range(3))
                comp, hops = p.get("AttachParent"), hops + 1
            if hops:
                a.loc = tuple(pos[i] + shift[i] for i in range(3))
                moved += 1
        game._pkg_cache.pop(X.MAP_DIR + m, None)
    print(moved, "attached finds repositioned")


def kind_of(game, a):
    cat = X.category(game, a)
    if cat:
        return KIND[cat]
    if "/Coins/" in a.class_pkg:
        # shimmer coins are part of a quest prop, not something to find
        return None if a.cls.startswith("Coin_Shimmer") else "coin"
    if a.class_pkg.startswith("/Game/Items/Consumables/"):
        return "supply"
    return None


def build(game):
    actors = X.scan_maps(game, lambda _s: None)
    by_name = {(a.map, a.name): a for a in actors}
    finds, crates = [], {}
    for a in actors:
        kind = kind_of(game, a)
        if not kind or a.loc is None or X.unobtainable(a):
            continue
        e = {"k": kind, "a": a, "later": X.difficulty(a) == "later", "inside": [], "switches": None}
        if kind == "door":
            e["switches"] = X.switch_opened(a)
        if X.is_true(a.prop("RequireActivation")):
            # Inside a chest, crate, or similar: only there to find once that is open.
            for name, guids in a.activated_by:
                if not guids:
                    continue
                e["inside"] += guids
                holder = by_name[(a.map, name)]
                if not kind_of(game, holder):
                    crates[(holder.map, holder.name)] = holder
        finds.append(e)
    for h in crates.values():
        if h.loc is not None:
            finds.append({"k": "crate", "a": h, "later": False, "inside": [], "switches": None})
    fix_attached(game, finds)
    for e in finds:
        e["map"] = MERGE.get(e["a"].map, e["a"].map)
    finds.sort(key=lambda e: (e["map"], e["k"], e["a"].name))
    return finds


def shut_in(game, finds):
    """Marks finds behind locked gates with the space they are in. Returns those gates, and the keys that can be taken out again.

    Space 0 is the open world. A sealed space that touches no locked gate counts as the open world too."""
    spots = [e["a"].loc if e["a"].map not in rooms.ELSEWHERE else None for e in finds]
    actors = X.scan_maps(game, lambda _s: None)
    where, gates, touch = rooms.spaces(game, actors, spots)
    world = collections.Counter(w for w in where if w).most_common(1)[0][0]
    number, out = {world: 0}, []
    for g, t in zip(gates, touch):
        sides = sorted((s for s, cells in t.items() if cells >= 40), key=t.get)
        if len(sides) > 2 and sides[0] == world:
            sides = sides[1:]  # a door between two rooms that also touches the hollow behind the walls
        if any(s != world for s in sides):
            for s in sides:
                number.setdefault(s, len(number))
            out.append({**g, "sides": sorted(number[s] for s in sides)})
    for e, w in zip(finds, where):
        e["space"] = number.get(w, 0)
    for o in (o for g in out for o in g["openers"]):
        o["space"] = number.get(o["space"], 0) if o.get("space") else None
    # the sealed rooms leak in the level's geometry, so they are matched by hand: the find they hold, and what lies next to it
    for a in (a for a in actors if a.cls == rooms.SEAL):
        held = min((e["a"].loc for e in finds if e["a"].map == a.map and X.category(game, e["a"]) == "data"), key=lambda p: math.dist(p, a.loc))
        number[a.name, a.map] = room = len(number)
        for e in finds:
            if e["a"].map == a.map and math.dist(e["a"].loc, held) < 300:
                e["space"] = room
        out.append({"sides": [0, room], "ids": a.guids, "loose": False, "need": 1,
                    "openers": [{"c": k, "g": [], "space": None} for k in rooms.key_items(game, a)]})
    print(sum(e["space"] > 0 for e in finds), "finds behind", len(out), "locked gates")
    return out, rooms.loose_keys(game, actors)


def out_of_reach():
    """out_of_reach.txt: {save ID: how many wind dashes it takes, 99 for flying}"""
    with open(os.path.join(HERE, "out_of_reach.txt"), encoding="utf-8") as f:
        lines = [ln.split("#")[0].split() for ln in f]
    return {ln[0]: int(ln[1]) for ln in lines if ln}


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else GAME
    game = X.Game(Pak(X.find_pak(root)))
    finds = build(game)
    gates, (names, slots) = shut_in(game, finds)
    far = out_of_reach()
    missing = set(far) - {g for e in finds for g in e["a"].guids}
    if missing:
        sys.exit(f"out_of_reach.txt names finds that are not in the game: {sorted(missing)}")
    q = lambda gs: "{" + ",".join(f'"{g}"' for g in gs) + "}"  # noqa: E731
    sections = sorted({e["map"] for e in finds})
    out = ["-- Generated by tools/build_data.py. Do not edit by hand.",
           "-- k type, m section, x y z position, g save IDs, l tagged 'accessible later' by the game,",
           "-- o a weapon XP orb, i save IDs of the container it is in, s / n switches that open a door and how many it takes,",
           "-- w a creature that walks around, and the game object that keeps track of it,",
           "-- u a secret door that opens from one side only, and its game object,",
           "-- c a locked chest, and the item that opens it,",
           "-- r the space it is in when that is behind a locked gate,",
           "-- d how many wind dashes it takes to get there (99: only by flying).",
           "-- gates: t the spaces a gate connects (0 is the open world), g its save IDs,",
           "-- o what opens it (g save IDs, c the item that fits, v the space of a lever) and n how many of those it takes,",
           "-- loose: it takes n of the keys that can be taken out again, in slots in the spaces v. keys: those, c their names and g the save IDs of all slots.",
           "return {", "  sections = {"]
    for m in sections:
        out.append(f'    ["{m}"] = {{ name = {X.lua_str(X.area_name(m) or "Unknown")}, part = {X.lua_str(PART.get(m, ""))} }},')
    out += ["  },", "  finds = {"]
    for e in finds:
        a = e["a"]
        s = f'    {{k="{e["k"]}",m="{e["map"]}",x={a.loc[0]:.0f},y={a.loc[1]:.0f},z={a.loc[2]:.0f},g={q(a.guids)}'
        if X.category(game, a) == "lizard":
            s += f',w="{a.map}.{a.map}:PersistentLevel.{a.name}"'
        if e["k"] == "door" and not e["switches"] and X.is_true(a.prop("OneSided")):
            s += f',u="{a.map}.{a.map}:PersistentLevel.{a.name}"'
        if e["k"] == "chest" and a.prop("RequiredKey"):
            s += f',c="{str(a.prop("RequiredKey")).rsplit(".", 1)[-1]}"'
        if e["later"]:
            s += ",l=true"
        elif a.guids and a.guids[0] in far:
            s += f",d={far[a.guids[0]]}"
        if "/WeaponXPOrb/" in a.class_pkg:
            s += ",o=true"
        if e["inside"]:
            s += f',i={q(e["inside"])}'
        if e["space"]:
            s += f',r={e["space"]}'
        if e["switches"]:
            groups, need = e["switches"]
            s += ",s={" + ",".join(q(g) for g in groups) + f"}},n={need}"
        out.append(s + "},")
    out += ["  },", "  gates = {"]
    for g in gates:
        s = f'    {{t={{{",".join(map(str, g["sides"]))}}},g={q(g["ids"])}'
        if g["loose"]:
            s += f",loose=true,n={g['need']}"
            inside = sorted({o["space"] for o in g["openers"]} - {0})
            if inside:
                s += f",v={{{','.join(map(str, inside))}}}"
        elif g["openers"]:
            o = [",".join(([f"g={q(i['g'])}"] if i["g"] else []) + ([f'c="{i["c"]}"'] if i.get("c") else [])
                          + ([f"v={i['space']}"] if i["space"] is not None else [])) for i in g["openers"]]
            s += ",o={" + ",".join(f"{{{i}}}" for i in o) + f"}},n={g['need']}"
        out.append(s + "},")
    out += ["  },", f"  keys = {{c={q(names)},g={q(slots)}}},", "}"]
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print(len(finds), "finds in", len(sections), "sections:", dict(collections.Counter(e["k"] for e in finds)))


if __name__ == "__main__":
    main()
