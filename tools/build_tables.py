# Builds game/rando_data.rb from an unpacked BLACK SOULS Data folder and data/locations.json
import json
import struct
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from rbmarshal import load, text

DATA = Path(sys.argv[1])
OUT = ROOT / "game" / "rando_data.rb"

# area, parent, rule
REGIONS = [
    ("Holy Forest", None, None),
    ("Watched River", "Holy Forest", None),
    ("Red Hood's House", "Watched River", None),
    ("Forest of the Abandoned", "Holy Forest", None),
    ("Dust Sea", "Forest of the Abandoned", None),
    ("Forest of Sabbath", "Dust Sea", None),
    ("Sewers", "Forest of the Abandoned", None),
    ("Rotten Burg", "Sewers", None),
    ("Rotten Burg Locked Rooms", "Rotten Burg", None),
    ("Old Rotten Burg", "Rotten Burg", None),
    ("Fort Ivern", "Rotten Burg", None),
    ("Lost Empire", "Fort Ivern", "princesses"),
    ("Behemoth Ranch", "Holy Forest", None),
    ("Jacob's Disused Mine", "Behemoth Ranch", None),
    ("Valley Checkpoint", "Jacob's Disused Mine", None),
    ("Gothel's Tower", "Valley Checkpoint", None),
    ("Helsa Desert", "Behemoth Ranch", None),
    ("Garden of Snow", "Helsa Desert", None),
    # the rabbit hole only drops you into Wonderland, nothing in Wonderland leads back up
    ("Wonderland", "Rabbit Hole", "drop"),
    ("Alice's Library", "Wonderland", None),
    # the road south from the Holy Forest passes Rops' Smithy on its way down to Graveyard Town
    ("Graveyard Town Elixir", "Rops' Smithy", None),
    ("Elixir Locked House", "Graveyard Town Elixir", None),
    ("Skeleton Maze", "Graveyard Town Elixir", None),
    ("Abandoned Beach", "Skeleton Maze", None),
    # Atlantica Shore is the beach after the Invitation, its west edge walks into the sunken city
    ("Atlantica", "Atlantica Shore", None),
    ("Atlantica Locked House", "Atlantica", None),
    ("Hotel Poseidon", "Atlantica", None),
    ("Hotel Poseidon Locked Room", "Hotel Poseidon", None),
    ("Wilhelm Bridge", "Graveyard Town Elixir", None),
    ("Secret Garden", "Wilhelm Bridge", None),
    # the bog opens after the Fort Ivern dragon, the prologue win is never assumed
    ("Tainted Bog", "Wilhelm Bridge", "ivern"),
    ("Kun-Yan", "Tainted Bog", None),
    ("Atlantica Shore", "Abandoned Beach", "invitation"),
    ("Rabbit Hole", "Garden of Snow", None),
    # the passage below the Holy Forest with the basement, the smith Lops and his bonfire, it is listed last so
    # the other areas keep their numbers in older saves
    ("Rops' Smithy", "Holy Forest", None),
]
# maps that are their own region inside an area, their pickups follow them
MAP_REGION_OVERRIDES = {74: "Atlantica Shore", 56: "Rabbit Hole", 14: "Rops' Smithy", 114: "Rops' Smithy"}
PRINCESS_REGIONS = ["Tainted Bog", "Atlantica", "Gothel's Tower", "Garden of Snow"]

PRINCESSES = [
    dict(name="Princess Frog", map=82, ev=44, troop=156, ret=[82, 18, 5]),
    dict(name="Rapunzel", map=66, ev=5, troop=157, ret=[66, 12, 23]),
    dict(name="Snow White", map=53, ev=5, troop=158, ret=[53, 41, 25]),
    dict(name="Little Mermaid", map=76, ev=43, troop=159, ret=[76, 10, 23]),
]

# the recruit encounters that can change hands
# trigger switches and the learn call are what the encounter grants, hub switches are what the real
# character needs to appear at her vanilla spot, learn None means her hub event teaches the summon itself
# needs is a companion whose recruit the encounter waits on, after are switches the spot sets for its own
# heroine whoever it grants, lost are her death and capture switches, kept apart from the real character
# deadline are [map, event] outside the encounter that decide her fate, only Victoria has one, taken is the switch
# they set for the encounter itself, so a missed deadline never hides the real Victoria, dead are switches
# that mean she really died, an old save with one of them is never repaired
COMPANIONS = [
    dict(actor=13, name="Leaf", main=71, fight=71, learn=59, hub=[3001], triggers=[], cond=None,
         slot_map=15, slot_events=[6, 11], sprite_maps=[15], chars=[["妖精小", 3]], hub_event=[10, 27]),
    dict(actor=19, name="Dorothy", main=224, fight=223, learn=63, hub=[111], triggers=[111], cond=111,
         slot_map=22, slot_events=[8], sprite_maps=[22], chars=[["$ドロシー", 0]], hub_event=[10, 28]),
    dict(actor=21, name="Elma", main=151, fight=None, learn=None, hub=[118], triggers=[118], cond=None,
         slot_map=32, slot_events=[7], sprite_maps=[32], chars=[["$マッチ売り", 0], ["$マッチ売りpng", 0]], hub_event=[11, 16]),
    # leaving the Rotten Burg north before beating the Naked King, or beating La Belle before recruiting Victoria, takes Victoria
    dict(actor=18, name="Victoria", main=228, fight=None, learn=147, hub=[122], triggers=[122], cond=122,
         lost=[162], deadline=[[27, 58], [27, 59], [27, 60], [34, 32]], taken=98, dead=[191, 425],
         slot_map=111, slot_events=[2, 4], sprite_maps=[111], chars=[["$メイド", 0]], hub_event=[10, 29]),
    dict(actor=17, name="Goose", main=226, fight=226, learn=None, hub=[125], triggers=[124], cond=125,
         slot_map=37, slot_events=[55], sprite_maps=[37], chars=[["$グース", 0]], hub_event=[11, 15]),
    dict(actor=12, name="Jeanne", main=227, fight=None, learn=167, hub=[212], triggers=[212], cond=212,
         slot_map=119, slot_events=[10], sprite_maps=[98, 99, 100, 119], chars=[["jnu", 0]], hub_event=[10, 30]),
    dict(actor=15, name="Miranda", main=192, fight=192, learn=172, hub=[217], triggers=[217], cond=217,
         slot_map=82, slot_events=[41, 42], sprite_maps=[82], chars=[["$ミランダ", 0]], hub_event=[11, 17]),
    # paying her the second time upstairs is the recruit, Poro beside her leaves with it
    dict(actor=20, name="Red Hood", main=231, fight=None, learn=205, hub=[408], triggers=[408], cond=408,
         lost=[309, 310], slot_map=5, slot_events=[11, 10], sprite_maps=[3, 5], chars=[["紅", 1]], hub_event=[10, 32]),
    # the cathedral scene where she summons Jeanne, so it waits on Jeanne's encounter rather than the real Jeanne
    dict(actor=16, name="Catherine", main=197, fight=None, learn=None, hub=[214], triggers=[214], cond=214, needs=12,
         lost=[194, 158], slot_map=68, slot_events=[66, 67], sprite_maps=[68, 113], chars=[["Actor5", 5]],
         hub_event=[10, 21]),
    # her hub event is the soul shop, so handing her the ring by the lake is the encounter
    dict(actor=28, name="Elisabeth", main=221, fight=None, learn=157, hub=[156], triggers=[155], cond=155,
         after=[157], lost=[193], slot_map=15, slot_events=[13], sprite_maps=[15], chars=[["$ごすろり", 0]],
         hub_event=[10, 26]),
]
# heroine fights outside a recruit encounter stay as they are, the real character is in them
COMPANION_TROOPS = {71, 224, 223, 151, 228, 226, 221, 222, 197, 199, 227, 192, 231, 232}

# final bosses and fights whose battle script drives the story
FIXED_TROOPS = {161, 315, 236, 313, 257}
# the Mimic stays a Mimic, it only moves with the final bosses option
UNSHUFFLED = {119}
PRINCESS_TROOPS = {p["troop"] for p in PRINCESSES}
EVENT_ENEMIES = {3, 7, 14, 23, 26, 27, 28, 49, 50, 55, 62, 203, 204, 205, 208, 291, 292, 293, 296, 308}
# consumables with many sources, the two key items are placed by logic
SHARED_ITEMS = {1, 3, 4, 25, 47, 49, 52}
BOOK_IDS = set(range(273, 305))
HANSEL_TROOP = 136
BEAUTY_TROOP = 150
# the Hyena of Hunger is the wolf of the Three Little Pigs, the book is the flame past his arena
HYENA_TROOP = 137
# the tortoise and hare pair, their book is the flame in the garden where they stand
KNIGHTS_TROOP = 189
# the favor rings of the princesses, Baphomet and Cinderella
COVENANT_RINGS = {105, 106, 107, 108, 113, 128}
# quest items handed out in several spots
QUEST_STACKS = {(0, 53), (0, 54)}
PROLOGUE_MAPS = {98, 99}
DEBUG_MAP = 29
# events that wipe and restore the whole inventory
WIPE_COMMONS = {266, 267, 268, 201}
PRINCESS_KEYS = {f"{p['map']}:{p['ev']}:" for p in PRINCESSES}

troops = load(DATA / "Troops.rvdata2")
enemies = load(DATA / "Enemies.rvdata2")
infos = load(DATA / "MapInfos.rvdata2")
commons = load(DATA / "CommonEvents.rvdata2")
maps = {mid: load(DATA / f"Map{mid:03d}.rvdata2") for mid in infos}

refs = set()
event_troops = set()
encounter_troops = set()


def scan_refs(cmds):
    for c in cmds:
        p = c["parameters"]
        if c["code"] == 111 and p[0] in (8, 9, 10):
            refs.add((p[0] - 8, p[1]))
        elif c["code"] in (126, 127, 128) and p[1] == 1:
            refs.add((c["code"] - 126, p[0]))
        elif c["code"] == 122 and p[3] == 3 and p[4] in (0, 1, 2):
            refs.add((p[4], p[5]))


for mid, m in maps.items():
    if mid != DEBUG_MAP:
        for enc in m["encounter_list"] or []:
            encounter_troops.add(enc["troop_id"])
    for ev in (m["events"] or {}).values():
        for page in ev["pages"]:
            if page["condition"]["item_valid"]:
                refs.add((0, page["condition"]["item_id"]))
            scan_refs(page["list"])
            if mid != DEBUG_MAP:
                for c in page["list"]:
                    if c["code"] == 301 and c["parameters"][0] == 0:
                        event_troops.add(c["parameters"][1])
for i, ce in enumerate(commons):
    if ce and i not in WIPE_COMMONS:
        scan_refs(ce["list"])
locations = json.loads((ROOT / "data" / "locations.json").read_text(encoding="utf-8"))
KINDS = {"item": 0, "weapon": 1, "armor": 2}
sources = Counter((KINDS[l["kind"]], l["id"]) for l in locations)
# only quest pieces stay put, gear and crafting items still exist wherever they land
keep_items = {r for r in refs if r[0] != 1 and r[1] not in SHARED_ITEMS and sources[r] <= 1} | QUEST_STACKS


def troop_stats(tid):
    t = troops[tid] if 0 < tid < len(troops) else None
    if not t or not t["members"]:
        return None
    mem = [enemies[x["enemy_id"]] for x in t["members"]]
    hp = sum(e["params"][0] for e in mem)
    if hp <= 0:
        return None
    visible = max(1, sum(0 if x["hidden"] else 1 for x in t["members"]))
    return [tid, hp, max(max(e["params"][2], e["params"][4]) for e in mem) or 1,
            max(max(e["params"][3], e["params"][5]) for e in mem) or 1,
            max(e["params"][6] for e in mem) or 1, sum(e["gold"] for e in mem), visible, len(mem), text(mem[0]["name"])]


def side_effects(tid):
    for page in troops[tid]["pages"]:
        for c in page["list"]:
            if c["code"] == 121 and not (c["parameters"][0] in (23, 24, 27) and c["parameters"][1] in (23, 24, 27)):
                return True
            if c["code"] in (201, 353, 126, 127, 128, 355):
                return True
    return False


enemy_ids = sorted(t for t in (encounter_troops | EVENT_ENEMIES) - FIXED_TROOPS - PRINCESS_TROOPS
                   - UNSHUFFLED - {73}
                   if troop_stats(t) and not side_effects(t))
boss_ids = sorted(t for t in event_troops - set(enemy_ids) - FIXED_TROOPS - PRINCESS_TROOPS - UNSHUFFLED if troop_stats(t))
PROLOGUE_TROOPS = sorted({e["troop_id"] for e in maps[99]["encounter_list"]} | {3, 134})

def troop_enemy_ids(tid):
    ids = [m["enemy_id"] for m in troops[tid]["members"]]
    for page in troops[tid]["pages"]:
        for c in page["list"]:
            if c["code"] == 336:
                ids.append(c["parameters"][1])
    return ids


# fairytale bosses only trade arenas with each other, a book comes from the drop or the win branch
def books_dropped(tid):
    return {d["data_id"] for e in troop_enemy_ids(tid) for d in enemies[e]["drop_items"]
            if d["kind"] == 1 and d["data_id"] in BOOK_IDS}


# a developer chest in an unreachable map corner that hands out everything
DEV_CHEST = (10, 37)

book_sources = {}
for t in event_troops:
    if troops[t]:
        for b in books_dropped(t):
            book_sources.setdefault(b, set()).add(f"troop {t}")


def scan_book_grants(label, cmds):
    for c in cmds:
        if c["code"] == 126 and c["parameters"][1] == 0 and c["parameters"][2] == 0 and c["parameters"][0] in BOOK_IDS:
            book_sources.setdefault(c["parameters"][0], set()).add(label)


for mid, m in maps.items():
    if mid != DEBUG_MAP:
        for eid, ev in (m["events"] or {}).items():
            if (mid, eid) == DEV_CHEST:
                continue
            for page in ev["pages"]:
                scan_book_grants(f"map {mid} event {eid}", page["list"])
for i, ce in enumerate(commons):
    if ce and i not in WIPE_COMMONS:
        scan_book_grants(f"common {i}", ce["list"])


book_grant_troops = set()
for m in maps.values():
    for ev in (m["events"] or {}).values():
        for page in ev["pages"]:
            cmds = page["list"]
            for i, c in enumerate(cmds):
                if c["code"] != 301 or c["parameters"][0] != 0:
                    continue
                for d in cmds[i + 1:]:
                    if d["indent"] < c["indent"] or (d["indent"] == c["indent"] and d["code"] == 604):
                        break
                    if d["code"] == 126 and d["parameters"][1] == 0 and d["parameters"][0] in BOOK_IDS:
                        book_grant_troops.add(c["parameters"][1])
# a book with a second source can be skipped in the normal game, so its fight may never happen
# and any book moved onto that fight could be lost, those fights keep paying out their own book
shared_books = {b: s for b, s in book_sources.items() if len(s) > 1}
boss_ids = [t for t in boss_ids if t not in COMPANION_TROOPS]
fairy_bosses = sorted(t for t in boss_ids if books_dropped(t) and not books_dropped(t) & set(shared_books))
# the witch's house flame hands out the book of whoever moved in, so skipping that fight loses nothing
# every way to the Beauty and Beast book goes through her fight, so a book moved there is safe
# the wolf and the tortoise and hare pair carry their flame books the same way
fairy_bosses = sorted(set(fairy_bosses) | {HANSEL_TROOP, BEAUTY_TROOP, HYENA_TROOP, KNIGHTS_TROOP})
fairy_books = {t: sorted(books_dropped(t))[0] for t in fairy_bosses if books_dropped(t)}

# boss rewards only trade with boss rewards so regular enemies cannot be farmed for them
boss_enemies = {e for t in boss_ids + sorted(PRINCESS_TROOPS) for e in troop_enemy_ids(t)}
vanilla_enemies = {e for t in FIXED_TROOPS | UNSHUFFLED for e in troop_enemy_ids(t)}
# enemies some fight in the game uses, the rest are spare copies nobody can meet
fought_enemies = set()
fought_lists = [ce["list"] for ce in commons if ce]
for m in maps.values():
    for enc in m["encounter_list"] or []:
        fought_enemies.update(troop_enemy_ids(enc["troop_id"]))
    for ev in (m["events"] or {}).values():
        for page in ev["pages"]:
            fought_lists.append(page["list"])
for cmds in fought_lists:
    for c in cmds:
        if c["code"] == 301 and c["parameters"][0] == 0 and 0 < c["parameters"][1] < len(troops) and troops[c["parameters"][1]]:
            fought_enemies.update(troop_enemy_ids(c["parameters"][1]))

drops = []
for e in enemies:
    if not e or e["id"] in vanilla_enemies - boss_enemies:
        continue
    # an item moved onto an enemy nobody can fight would be lost
    if e["id"] not in fought_enemies:
        continue
    for index, d in enumerate(e["drop_items"]):
        if not d["kind"]:
            continue
        kind = d["kind"] - 1
        # quest drops are listed too, the randomizer only moves them with quest items in chests on
        if kind == 0 and (d["data_id"] in BOOK_IDS or d["data_id"] in (47, 52)):
            continue
        drops.append([e["id"], index, kind, d["data_id"], 1 if d["denominator"] <= 1 else 0, 1 if e["id"] in boss_enemies else 0])

rows = []
kept = Counter()
region_index = {r[0]: i for i, r in enumerate(REGIONS)}
for loc in locations:
    key = loc["key"]
    if any(key.startswith(k) for k in PRINCESS_KEYS):
        continue
    kind = KINDS[loc["kind"]]
    is_book = kind == 0 and loc["id"] in BOOK_IDS
    # quest items are flagged, they stay put unless quest items in chests is on
    quest_item = (kind, loc["id"]) in keep_items and not is_book
    if quest_item:
        kept[loc["item"]] += 1
    src_map = int(key.split(":")[0])
    flags = (1 if loc["quest"] else 0)
    flags |= (4 if src_map in PROLOGUE_MAPS else 0) | (8 if is_book else 0)
    flags |= 16 if kind == 2 and loc["id"] in COVENANT_RINGS else 0
    flags |= 32 if quest_item else 0
    area = MAP_REGION_OVERRIDES.get(src_map, loc["area"])
    # a pickup in a map of its own area is named after that area
    name = loc["name"].replace("Fort Ivern - Prologue", "Prologue -").replace(loc["area"] + " - ", area + " - ", 1)
    rows.append([[key] + loc.get("alt_keys", []), region_index[area], kind, loc["id"], loc["amount"], flags, name])

# the maps of each region, the same table the Archipelago world uses
REGION_MAPS = {
    "Holy Forest": [10, 11, 13, 15],
    "Rops' Smithy": [14, 114],
    "Watched River": [85, 86],
    "Red Hood's House": [1, 3, 5, 89],
    "Forest of the Abandoned": [18, 19, 20, 16, 21, 22],
    "Dust Sea": [115, 116, 117, 118],
    "Forest of Sabbath": [136, 137],
    "Sewers": [23, 24, 25, 26],
    "Rotten Burg": [27, 28, 30, 31, 33, 131, 144, 149, 150],
    "Rotten Burg Locked Rooms": [32, 111],
    "Old Rotten Burg": [134, 135],
    "Fort Ivern": [9, 6, 2, 34],
    "Lost Empire": [88, 95, 96, 87, 90, 91, 92, 93],
    "Behemoth Ranch": [35, 36, 37, 38, 50, 51, 102],
    "Jacob's Disused Mine": [39, 40, 41, 42, 43, 108],
    "Valley Checkpoint": [45, 46, 103],
    "Gothel's Tower": [60, 62, 63, 64, 65, 66],
    "Helsa Desert": [49, 47],
    "Garden of Snow": [52, 48, 54, 55, 53],
    "Wonderland": [56, 83, 107, 138],
    "Alice's Library": [101, 104],
    "Graveyard Town Elixir": [67, 68],
    "Elixir Locked House": [57],
    "Skeleton Maze": [69, 70, 73, 75, 110, 113, 119, 142],
    "Abandoned Beach": [71],
    "Atlantica": [72, 78, 76, 74],
    "Atlantica Locked House": [143],
    "Hotel Poseidon": [77],
    "Hotel Poseidon Locked Room": [84],
    "Wilhelm Bridge": [79],
    "Secret Garden": [81, 80, 94],
    "Tainted Bog": [82],
    "Kun-Yan": [4, 8, 12, 17, 130, 132, 133],
}
map_region = {}
for name, region_maps in REGION_MAPS.items():
    for mid in region_maps:
        map_region[mid] = region_index[name]
for mid, name in MAP_REGION_OVERRIDES.items():
    map_region[mid] = region_index[name]
# a map missing from the table belongs to the region of its pickups, or of the map it sits under
for loc in locations:
    map_region.setdefault(int(loc["key"].split(":")[0]), region_index[loc["area"]])


def region_of_map(mid):
    seen = set()
    while mid in infos and mid not in seen:
        if mid in map_region:
            return map_region[mid]
        seen.add(mid)
        mid = infos[mid]["parent_id"]
    return None


# every region an enemy is fought in, from encounters and battle events
enemy_regions = {}
for mid, m in maps.items():
    if mid == DEBUG_MAP:
        continue
    region = region_of_map(mid)
    if region is None:
        continue
    fought = [enc["troop_id"] for enc in m["encounter_list"] or []]
    for ev in (m["events"] or {}).values():
        for page in ev["pages"]:
            for c in page["list"]:
                if c["code"] == 301 and c["parameters"][0] == 0:
                    fought.append(c["parameters"][1])
    for tid in fought:
        if 0 < tid < len(troops) and troops[tid]:
            for eid in troop_enemy_ids(tid):
                enemy_regions.setdefault(eid, set()).add(region)
for d in drops:
    d.append(sorted(enemy_regions.get(d[0], set())))

# area links the entrance shuffle may move, plain two way walks with no key, item or story condition
# the Invitation circle, the Lost Empire, Kun-Yan, the Watched River turning into Red Hood's House,
# the Behemoth route checkpoint and the Tainted Bog gate stay as they are
# a side can list two regions that are one place, the beach before and after the Invitation
SHUFFLED_LINKS = [
    ("Holy Forest", "Forest of the Abandoned"), ("Holy Forest", "Behemoth Ranch"), ("Rops' Smithy", "Graveyard Town Elixir"),
    ("Forest of the Abandoned", "Dust Sea"), ("Dust Sea", "Forest of Sabbath"), ("Sewers", "Rotten Burg"),
    ("Rotten Burg", "Fort Ivern"), ("Rotten Burg", "Old Rotten Burg"), ("Behemoth Ranch", "Helsa Desert"),
    ("Behemoth Ranch", "Jacob's Disused Mine"), ("Helsa Desert", "Garden of Snow"), ("Garden of Snow", "Rabbit Hole"),
    ("Wonderland", "Alice's Library"), ("Graveyard Town Elixir", "Skeleton Maze"),
    ("Graveyard Town Elixir", "Wilhelm Bridge"), ("Skeleton Maze", ("Abandoned Beach", "Atlantica Shore")),
    ("Wilhelm Bridge", "Secret Garden"), ("Atlantica Shore", "Atlantica"), ("Atlantica", "Hotel Poseidon"),
    # last so the links before it keep their numbers, it only moves with its own option
    ("Holy Forest", "Rops' Smithy"),
]


def sides(side):
    return [side] if isinstance(side, str) else list(side)


def link_doors(src, dst):
    """The touch events in src that walk you into dst, and the tile the first of them lands on."""
    src_regions = {region_index[r] for r in sides(src)}
    dst_regions = {region_index[r] for r in sides(dst)}
    doors = []
    landing = None
    for mid in sorted(maps):
        if mid == DEBUG_MAP or map_region.get(mid) not in src_regions:
            continue
        for ev in sorted((maps[mid]["events"] or {}).values(), key=lambda e: e["id"]):
            for page in ev["pages"]:
                for c in page["list"]:
                    q = c["parameters"]
                    if c["code"] == 201 and q[0] == 0 and map_region.get(q[1]) in dst_regions:
                        if [mid, ev["id"], q[1]] not in doors:
                            doors.append([mid, ev["id"], q[1]])
                        if landing is None:
                            landing = [q[1], q[2], q[3], q[4]]
    if not doors:
        raise SystemExit(f"no way from {src} to {dst}")
    return doors, landing


# how hard each region's regular enemies are, the median of its encounter groups [hp, attack, defense, agility]
# the shuffled area scaling compares these along the normal game's way out from the Holy Forest
def median(values):
    values = sorted(values)
    return values[len(values) // 2]


region_power = {}
for region in range(len(REGIONS)):
    groups = []
    for mid, m in maps.items():
        if mid == DEBUG_MAP or map_region.get(mid) != region:
            continue
        for enc in m["encounter_list"] or []:
            stats = troop_stats(enc["troop_id"])
            # the White Rabbits are a souls farm with a huge attack, they would make Wonderland look far harder
            if stats and stats[8] != "White Rabbit":
                groups.append(stats)
    if groups:
        region_power[region] = [median([g[i] for g in groups]) for i in (1, 2, 3, 4, 5)]

# the same for the weakest boss each region's maps start, its main boss and not an optional superboss, bosses
# climb far less steeply than regular enemies
boss_groups = {}
for mid, m in maps.items():
    region = map_region.get(mid)
    if mid == DEBUG_MAP or region is None:
        continue
    for ev in (m["events"] or {}).values():
        for page in ev["pages"]:
            for c in page["list"]:
                # the Bandersnatch is a souls farm worth a million souls, it would set the end of the curve
                if c["code"] == 301 and c["parameters"][0] == 0 and c["parameters"][1] in boss_ids and troop_stats(c["parameters"][1])[8] != "Bandersnatch":
                    boss_groups.setdefault(region, {})[c["parameters"][1]] = troop_stats(c["parameters"][1])
boss_power = {}
for region, found in boss_groups.items():
    weakest = min(found.values(), key=lambda g: g[1])
    boss_power[region] = weakest[1:6]


# landings past a boss land in front of it instead, the tile you reach the boss from in the normal game,
# so the area behind the boss always comes after the fight
BOSS_FRONTS = {
    (117, 36, 1): [117, 1, 27, 6],     # the Kraken guards the Sea of Trash's way to Sabbath
    (38, 15, 1): [38, 16, 68, 8],      # the Behemoth Ranch village boss, the way to the mine
    (79, 1, 17): [79, 88, 17, 4],      # the Rotting Drake on Wilhelm Bridge
    (30, 10, 1): [30, 10, 17, 8],      # the boss at the gate of Fort Ivern
    (107, 30, 26): [107, 30, 28, 8],   # the Bandersnatch on the doorstep of Alice's Library
}

# two ends per link, an end is [region, [[map, event, map it leads to]], where you land when you come in through it]
doors = []
for a, b in SHUFFLED_LINKS:
    out_a, land_b = link_doors(a, b)
    out_b, land_a = link_doors(b, a)
    land_a = BOSS_FRONTS.get(tuple(land_a[:3]), land_a)
    land_b = BOSS_FRONTS.get(tuple(land_b[:3]), land_b)
    doors.append([region_index[sides(a)[0]], out_a, land_a])
    doors.append([region_index[sides(b)[0]], out_b, land_b])


def walk_moves():
    """Map to map moves with no switch, item or variable condition, the way you can always walk."""
    moves = {}
    for mid, m in maps.items():
        for ev in (m["events"] or {}).values():
            for page in ev["pages"]:
                c0 = page["condition"]
                if c0["switch1_valid"] or c0["switch2_valid"] or c0["item_valid"] or c0["variable_valid"]:
                    continue
                for c in page["list"]:
                    q = c["parameters"]
                    if c["code"] == 201 and q[0] == 0 and q[1] != mid:
                        moves.setdefault(mid, set()).add(q[1])
    return moves


# every landing must reach every other door of its region on foot and must not stand on an event,
# otherwise the entrance shuffle could strand you, like the rabbit hole or the Bandersnatch's doorstep did
moves = walk_moves()
for e, end in enumerate(doors):
    land_map, x, y = end[2][:3]
    for ev in (maps[land_map]["events"] or {}).values():
        page = ev["pages"][0]
        if (ev["x"], ev["y"]) == (x, y) and page["priority_type"] == 1 and not page["through"] and page["trigger"] != 1:
            raise SystemExit(f"end {e} lands on event {ev['id']} of map {land_map}")
    seen = {land_map}
    todo = [land_map]
    while todo:
        for n in moves.get(todo.pop(), ()):
            if n not in seen and map_region.get(n) == end[0]:
                seen.add(n)
                todo.append(n)
    for f, other in enumerate(doors):
        if other[0] == end[0] and not seen & {d[0] for d in other[1]}:
            raise SystemExit(f"end {e} lands where you cannot walk to the doors of end {f}")


tilesets = load(DATA / "Tilesets.rvdata2")
GATE_TROOPS = set(boss_ids) | FIXED_TROOPS | UNSHUFFLED | PRINCESS_TROOPS


def cells(raw):
    """An RGSS Table as its x, y, z sizes and its cells."""
    _dim, xs, ys, zs, n = struct.unpack_from("<5i", raw, 0)
    return xs, ys, zs, struct.unpack_from(f"<{n}h", raw, 20)


def active_page(ev):
    """The page an event shows before any switch is on, the last page with no condition."""
    found = None
    for page in ev["pages"]:
        c0 = page["condition"]
        if not (c0["switch1_valid"] or c0["switch2_valid"] or c0["variable_valid"] or c0["self_switch_valid"]
                or c0["item_valid"] or c0["actor_valid"]):
            found = page
    return found


class Walk:
    """Tile by tile walking on one map, the same passage rules the game uses."""

    def __init__(self, mid):
        m = maps[mid]
        self.xs, self.ys, _zs, self.cells = cells(m["data"].data)
        self.flags = cells(tilesets[m["tileset_id"]]["flags"].data)[3]
        self.walls = set()
        self.jumps = {}
        self.doors = {}
        for ev in (m["events"] or {}).values():
            page = active_page(ev)
            if not page:
                continue
            spot = (ev["x"], ev["y"])
            # a locked door is a gate like a boss, you only ever arrive on the side you unlock it from
            if any(pg["condition"]["item_valid"] and pg["condition"]["item_id"] == 47 for pg in ev["pages"]):
                self.walls.add(spot)
                continue
            cmds = page["list"]
            if any(c["code"] == 301 and c["parameters"][0] == 0 and c["parameters"][1] in GATE_TROOPS for c in cmds):
                self.walls.add(spot)
                continue
            move = next((c["parameters"] for c in cmds if c["code"] == 201 and c["parameters"][0] == 0), None)
            if move and page["trigger"] in (1, 2):
                self.jumps[spot] = (move[1], move[2], move[3])
                self.doors[spot] = ev["id"]
            elif page["priority_type"] == 1 and not page["through"]:
                self.walls.add(spot)

    def passage(self, x, y, bit):
        for z in (2, 1, 0):
            flag = self.flags[self.cells[x + y * self.xs + z * self.xs * self.ys]]
            if flag & 0x10:
                continue
            return flag & bit == 0
        return False

    def steps(self, x, y):
        for dx, dy, out, back in ((0, 1, 1, 8), (-1, 0, 2, 4), (1, 0, 4, 2), (0, -1, 8, 1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < self.xs and 0 <= ny < self.ys and (nx, ny) not in self.walls:
                if self.passage(x, y, out) and self.passage(nx, ny, back):
                    yield nx, ny


walks = {}


def walk_from(land, region):
    """Every door event you reach on foot from a landing without going through a boss, inside its region."""
    reached = set()
    seen = set()
    # arriving on a door tile does not set it off, only stepping onto it does
    todo = [tuple(land[:3]) + (True,)]
    while todo:
        mid, x, y, arrived = todo.pop()
        if (mid, x, y) in seen or mid not in maps or map_region.get(mid) != region:
            continue
        seen.add((mid, x, y))
        w = walks.setdefault(mid, Walk(mid))
        if (x, y) in w.jumps:
            # landing on a door you can still step off and back onto it
            reached.add((mid, w.doors[(x, y)]))
            if not arrived:
                todo.append(w.jumps[(x, y)] + (True,))
                continue
        for nx, ny in w.steps(x, y):
            todo.append((mid, nx, ny, False))
    return reached


# the shuffle pairs a way out of an area (even ends) with another area's way in (odd ends), so every way in must
# land where you can walk on to the area's door toward the Holy Forest without passing a boss, a locked door or a
# one way passage, and every link must run from the parent area to its child
for k, (a, b) in enumerate(SHUFFLED_LINKS):
    if REGIONS[doors[2 * k + 1][0]][1] not in sides(a):
        raise SystemExit(f"link {a} to {b} does not run from the parent area to its child")
front_doors = {}
for name, parent, rule in REGIONS:
    # the rabbit hole only drops down and the shore after the Invitation is the beach itself, neither walks back
    if not parent or rule in ("drop", "invitation"):
        continue
    front_doors[region_index[name]] = {(d[0], d[1]) for d in link_doors(name, parent)[0]}
for e in range(1, len(doors), 2):
    end = doors[e]
    want = front_doors.get(end[0])
    if want and not walk_from(end[2], end[0]) & want:
        raise SystemExit(f"way in {e} to {REGIONS[end[0]][0]} lands past a boss or a locked door, {end[2]}")
# the Skeleton Maze's beach end sits past the Singing Bone, a walk that does not see that sees no gate at all
maze_beach = next(end for end in doors if end[2][0] == 73)
if walk_from(maze_beach[2], maze_beach[0]) & front_doors[maze_beach[0]]:
    raise SystemExit("the walk went past the Singing Bone")


# the doors set the weather as they walk you in, rain in Graveyard Town and snow in the Garden of Snow,
# a shuffled door sets the weather of where it really takes you, maps no door sets copy the map you walk in from
def map_weather():
    known = {}
    plain = []
    for mid in sorted(maps):
        if mid == DEBUG_MAP:
            continue
        for ev in sorted((maps[mid]["events"] or {}).values(), key=lambda e: e["id"]):
            for page in ev["pages"]:
                if page["trigger"] not in (1, 2):
                    continue
                sets = [[str(c["parameters"][0]), c["parameters"][1]] for c in page["list"] if c["code"] == 236]
                for c in page["list"]:
                    q = c["parameters"]
                    if c["code"] != 201 or q[0] != 0 or q[1] not in maps:
                        continue
                    if sets:
                        known.setdefault(q[1], sets[-1])
                    else:
                        plain.append((mid, q[1]))
    weather = dict(known)
    changed = True
    while changed:
        changed = False
        for src, dst in plain:
            if src in weather and dst not in weather:
                weather[dst] = weather[src]
                changed = True
    return weather


weather = map_weather()
for end in doors:
    end[2] = end[2][:4] + [weather.get(end[2][0], ["none", 0])]


def rb(v):
    if v is None:
        return "nil"
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("#", "\\#") + '"'
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, list):
        return "[" + ",".join(rb(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ",".join(f":{k}=>{rb(x)}" for k, x in v.items()) + "}"
    return str(v)


# the music and background an event sets up right before a fight belong to the boss, not the room
def battle_looks():
    music, backs = {}, {}
    lists = [m["events"][e]["pages"][p]["list"] for m in maps.values() for e in (m["events"] or {})
             for p in range(len(m["events"][e]["pages"]))]
    for cmds in lists:
        for i, c in enumerate(cmds):
            if c["code"] != 301 or c["parameters"][0] != 0:
                continue
            tid = c["parameters"][1]
            bgm = back = None
            for x in reversed(cmds[:i]):
                if bgm is None and x["code"] == 132:
                    b = x["parameters"][0]
                    bgm = (text(b["name"]), b["volume"], b["pitch"])
                if back is None and x["code"] == 283:
                    back = (text(x["parameters"][0]), text(x["parameters"][1]))
            music.setdefault(tid, set()).add(bgm)
            backs.setdefault(tid, set()).add(back)
    # only a fight that always looks the same is carried, an unset one keeps the room's
    pick = lambda found: {t: list(v.pop()) for t, v in sorted(found.items()) if len(v) == 1 and None not in v}
    return pick(music), pick(backs)


battle_music, battle_backs = battle_looks()


def shop_goods():
    """Everything a shop sells, in the order first seen, with the price a shop sets for it or 0 for its own price."""
    lists = []
    for m in maps.values():
        for e in (m["events"] or {}).values():
            for page in e["pages"]:
                lists.append(page["list"])
    for ce in commons:
        if ce:
            lists.append(ce["list"])
    found = {}
    for cmds in lists:
        for c in cmds:
            if c["code"] not in (302, 605):
                continue
            kind, item, set_price, price = c["parameters"][:4]
            found.setdefault((kind, item), 0)
            if set_price == 1:
                found[(kind, item)] = price
    return [[kind, item, price] for (kind, item), price in found.items()]


shops = shop_goods()


def synthesis_goods():
    """What the crow behind Red Hood's House makes from Candy, read from the recipes in the game's synthesis script,
    which sits in the scripts folder next to Data."""
    kinds = {"I": 0, "W": 1, "A": 2}
    found = []
    for file in sorted((DATA.parent / "scripts").glob("*.rb")):
        source = file.read_text(encoding="utf-8")
        if "WD_itemsynthesis_ini" not in source:
            continue
        for kind, item in re.findall(r"^\s*([IWA])_recipe\[(\d+)\]\s*=", source, re.M):
            found.append([kinds[kind], int(item)])
    if not found:
        raise SystemExit("no synthesis recipes found next to " + str(DATA))
    return found


synthesis = synthesis_goods()

# final bosses and the Mimic can join the boss shuffle by option
SPECIAL_TROOPS = sorted(FIXED_TROOPS | UNSHUFFLED)


def phase_switches(tid):
    """Switches a fight's own battle script turns on to run its phases. The game only ever turns them off outside
    battle, to reset them before the fight, so a moved boss gets the same reset."""
    out = []
    for page in troops[tid]["pages"]:
        for c in page["list"]:
            p = c["parameters"]
            if c["code"] == 121 and p[2] == 0:
                out += [sw for sw in range(p[0], p[1] + 1) if sw not in (23, 24, 27) and sw not in out]
    return out


companions = [dict(c, main_stats=troop_stats(c["main"]), fight_stats=troop_stats(c["fight"]) if c["fight"] else None)
              for c in COMPANIONS]
princesses = [dict(p, stats=troop_stats(p["troop"])) for p in PRINCESSES]
regions = [[r[0], region_index[r[1]] if r[1] else -1, r[2]] for r in REGIONS]

HEADER = """# Do not edit by hand. tools/build_tables.py writes this file from the game's own Data folder.
# It is a lookup table of troops, enemies, drops and pickups, the randomizer code that uses it is rando.rb.
#
# REGIONS      [name, parent region index or -1, what the way in needs or nil]
# PRINCESSES   one per demonic princess, her room map and event, her troop and the spot her room sends you back to
# COMPANIONS   one per recruit encounter, see the COMPANIONS comment in tools/build_tables.py for each field
# BOSSES and ENEMIES   [troop, hp, attack, defense, agility, gold, members you can see, members, first name]
# SPECIAL_BOSSES  the same rows for final bosses and the Mimic, they only move with their option on
# PHASE_SWITCHES  troop => the switches its battle script turns on for its phases, reset before a moved fight
# FAIRY_BOOKS  fairytale boss troop => the book item it drops
# BATTLE_MUSIC troop => [music file, volume, pitch] its fight event plays
# BATTLE_BACKS troop => [floor picture, wall picture] its fight event shows, some bosses are drawn in it
# MAP_REGIONS  map => the region it belongs to
# REGION_POWER region => [hp, attack, defense, agility, souls] of its typical encounter group
# BOSS_POWER   region => the same for the weakest boss its maps start
# DOORS        two ends per shuffled area link, [region, [[map, event, map it leads to]], [map, x, y, direction, weather] you
#              land on coming in through it, ends 0 and 1 are the first link, 2 and 3 the second and so on
# SHOP_GOODS   [kind 0 item 1 weapon 2 armor, item id, price a shop sets or 0 for its own price]
# SYNTHESIS_GOODS [kind, item id] the crow behind Red Hood's House makes from Candy
# DROPS        [enemy, drop slot, kind 0 item 1 weapon 2 armor, item id, always drops 1 or 0, boss 1 or 0,
#              region indexes the enemy is fought in]
# LOCATIONS    [[event keys], region index, kind, item id, amount, flags, name]
#              an event key joins the map, event, page and command numbers, flags add up 1 quest 4 prologue 8 book 16 covenant ring
#              32 quest item
# QUEST_ITEMS  [kind, item id] items an event asks for, found in the world or dropped by enemies"""


def table(name, items):
    return [f"  {name} = ["] + ["    " + rb(x) + "," for x in items] + ["  ]"]


lines = HEADER.split("\n") + ["module RandoData"]
lines += table("REGIONS", regions)
lines.append("  PRINCESS_REGIONS = " + rb([region_index[r] for r in PRINCESS_REGIONS]))
lines.append("  IVERN_REGION = " + str(region_index["Fort Ivern"]))
# the DLC areas, the Ending D dungeon and the forest past the Trashlord Kraken
lines.append("  DLC_REGIONS = " + rb([region_index["Kun-Yan"], region_index["Forest of Sabbath"]]))
lines += table("PRINCESSES", princesses)
lines += table("COMPANIONS", companions)
lines.append("  COMPANION_TROOPS = " + rb(sorted(COMPANION_TROOPS)))
lines += table("BOSSES", [troop_stats(t) for t in boss_ids])
lines += table("ENEMIES", [troop_stats(t) for t in enemy_ids])
lines += table("SPECIAL_BOSSES", [troop_stats(t) for t in SPECIAL_TROOPS if troop_stats(t)])
lines += ["  PHASE_SWITCHES = {"] + [f"    {t} => {rb(phase_switches(t))}," for t in SPECIAL_TROOPS if phase_switches(t)] + ["  }"]
lines.append("  PROLOGUE_TROOPS = " + rb(PROLOGUE_TROOPS))
lines.append("  FAIRY_BOSSES = " + rb(fairy_bosses))
lines.append("  FAIRY_BOOKS = {" + ", ".join(f"{t} => {b}" for t, b in fairy_books.items()) + "}")
lines += ["  BATTLE_MUSIC = {"] + [f"    {t} => {rb(v)}," for t, v in battle_music.items()] + ["  }"]
lines += ["  BATTLE_BACKS = {"] + [f"    {t} => {rb(v)}," for t, v in battle_backs.items()] + ["  }"]
lines.append("  MAP_REGIONS = {" + ", ".join(f"{m} => {r}" for m, r in sorted(map_region.items())) + "}")
lines.append("  REGION_POWER = {" + ", ".join(f"{r} => {rb(v)}" for r, v in sorted(region_power.items())) + "}")
lines.append("  BOSS_POWER = {" + ", ".join(f"{r} => {rb(v)}" for r, v in sorted(boss_power.items())) + "}")
lines += table("DOORS", doors)
lines += table("SHOP_GOODS", shops)
lines += table("SYNTHESIS_GOODS", synthesis)
lines += table("DROPS", drops)
lines += table("LOCATIONS", rows)
quest_items = sorted({(r[2], r[3]) for r in rows if r[5] & 32} | {(d[2], d[3]) for d in drops if (d[2], d[3]) in keep_items})
lines.append("  QUEST_ITEMS = " + rb([list(q) for q in quest_items]))
lines += ["end", ""]
OUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")

# walking sprites the overlay cards draw, the installer copies them out of the game archive
PRINCESS_SPRITES = {"Princess Frog": ("$カエル姫", 0), "Rapunzel": ("ラプンツェル", 0), "Snow White": ("$白雪姫", 0), "Little Mermaid": ("Spiritual", 1)}
sprites = {name: dict(sheet=sheet, index=index) for name, (sheet, index) in PRINCESS_SPRITES.items()}
for c in COMPANIONS:
    sprites[c["name"]] = dict(sheet=c["chars"][0][0], index=c["chars"][0][1])
for i, info in enumerate(sprites.values()):
    info.update(file=f"sprite{i}.png", big=info["sheet"].startswith("$"))
(ROOT / "game" / "overlay" / "sprites.js").write_text(
    "window.RANDO_SPRITES = " + json.dumps(sprites, ensure_ascii=False, indent=1) + ";\n", encoding="utf-8", newline="\n")
for label, ids in (("bosses", boss_ids), ("fairy", fairy_bosses), ("enemies", enemy_ids)):
    solo = [t for t in ids if troop_stats(t)[7] == 1]
    print(label, "solo", len(solo), "group", len(ids) - len(solo))
print("recruit fights", [(c["name"], c["fight"], troop_stats(c["fight"])[7] if c["fight"] else None, c["main"], troop_stats(c["main"])[7]) for c in COMPANIONS])
print(len(rows), "locations", sum(1 for r in rows if r[5] & 4), "prologue", len(boss_ids), "bosses", len(enemy_ids), "enemies")
print("quest items", dict(kept))
print(len(shops), "shop goods", len(synthesis), "synthesis goods")
print(len(drops), "drops", sum(1 for d in drops if d[5]), "from bosses", sum(1 for d in drops if d[2]), "gear")
print(len(fairy_bosses), "fairytale bosses", [text(troops[t]["name"])[:18] for t in fairy_bosses])
print("win branch books", sorted(book_grant_troops))
print("left out of the group", [t for t in boss_ids if books_dropped(t) and t not in fairy_bosses])
print("left out of the boss shuffle as companion fights", sorted(COMPANION_TROOPS))
