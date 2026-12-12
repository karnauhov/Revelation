"""Read-only structural checks for one Revelation manuscript page. See verification.md."""

import argparse
import json
import math
import sqlite3
import sys
from contextlib import closing
from itertools import combinations
from pathlib import Path


def require(condition, message):
    if not condition:
        raise ValueError(message)


def index(value):
    return type(value) is int and value >= 0


def unit(value):
    return type(value) in (float, int) and 0 <= value <= 1


def intersect(a, b, inclusive=False):
    """Intersection of axis-aligned bounding boxes, optionally including edges."""
    x = max(a[0], b[0]), min(a[2], b[2])
    y = max(a[1], b[1]), min(a[3], b[3])
    if inclusive:
        return x[0] <= x[1] and y[0] <= y[1]
    return x[0] < x[1] and y[0] < y[1]


def strips(points, label):
    """Validate a simple orthogonal ring and split it into disjoint horizontal strips."""
    require(isinstance(points, list) and len(points) >= 4, f"{label} short ring")
    require(all(isinstance(p, list) and len(p) == 2 and all(map(unit, p))
                for p in points), f"{label} invalid point")
    if points[0] == points[-1]:
        points = points[:-1]
    edges = []
    for (x, y), (u, v) in zip(points, points[1:] + points[:1]):
        require((x == u) != (y == v), f"{label} diagonal or zero edge {(x, y)}")
        edges.append((min(x, u), min(y, v), max(x, u), max(y, v)))
    for (i, a), (j, b) in combinations(enumerate(edges), 2):
        if j == i + 1 or (i == 0 and j == len(edges) - 1):
            # Collinear neighbours may share an endpoint, never a segment.
            require(max(a[0], b[0]) == min(a[2], b[2]) and
                    max(a[1], b[1]) == min(a[3], b[3]), f"{label} folded edge {i}")
        else:
            require(not intersect(a, b, True), f"{label} crossing edges {i}, {j}")
    levels = sorted({p[1] for p in points})
    result = []
    for top, bottom in zip(levels, levels[1:]):
        xs = sorted(x for x, y, u, v in edges if x == u and y <= top and bottom <= v)
        require(xs and len(xs) % 2 == 0, f"{label} invalid strip {top}")
        result.extend((l, top, r, bottom) for l, r in zip(xs[::2], xs[1::2]))
    require(result, f"{label} empty interior")
    return result


def compare_plan(plan, source, page, words, parts, verses, outside, order, errors):
    require(isinstance(plan, dict) and (plan["source"], plan["page"]) == (source, page),
            "Wrong source or page in plan")
    expected = []
    require(isinstance(plan["verses"], list), "Invalid plan verse list")
    for item in plan["verses"]:
        ref, ids = item["ref"], item["words"]
        require(isinstance(ref, str) and isinstance(ids, list) and all(map(index, ids)),
                "Invalid planned verse")
        expected.append((ref, ids))
    if [v[0] for v in expected] != [v[0] for v in verses]:
        errors.append(f"Verse sequence differs from plan. Expected {[v[0] for v in expected]}")
    for ref, ids in expected:
        actual = dict(verses).get(ref)
        if ids != actual:
            errors.append(f"{ref} expected {ids}, got {actual}")
    other = plan["outside"]
    require(isinstance(other, list) and all(map(index, other)), "Invalid outside list")
    if sorted(other) != outside:
        errors.append(f"Outside verses expected {other}, got {outside}")
    if "order" in plan:
        require(isinstance(plan["order"], list) and all(map(index, plan["order"])),
                "Invalid navigation order")
        if plan["order"] != order:
            errors.append("Navigation differs from planned order")
    if "readings" in plan:
        require(isinstance(plan["readings"], dict), "Invalid readings")
        for key, reading in plan["readings"].items():
            require(isinstance(reading, list) and len(reading) == 2 and
                    isinstance(reading[0], str) and (reading[1] is None or index(reading[1])),
                    f"Invalid reading for word {key}")
        for key in sorted(set(plan["readings"]) | set(words)):
            wanted, got = plan["readings"].get(key), words.get(key)
            if wanted != got:
                errors.append(f"Word {key} expected {wanted}, got {got}")
    joins, separate = plan["joins"], plan.get("separate_edges", [])
    require(isinstance(joins, list) and isinstance(separate, list), "Invalid edge lists")
    seen = set()

    def check_edges(pair, expected_x=None):
        require(isinstance(pair, list) and len(pair) == 4 and all(map(index, pair)),
                f"Invalid join {pair}")
        left, lp, right, rp = pair
        a, b = parts.get((left, lp)), parts.get((right, rp))
        require(left != right and tuple(pair) not in seen, f"Repeated or self join {pair}")
        seen.add(tuple(pair))
        if a is None or b is None:
            errors.append(f"Join {pair} references a missing part")
        elif expected_x is not None:
            if [a[2], b[0]] != expected_x:
                errors.append(f"Separate edges {pair} expected {expected_x}, got {[a[2], b[0]]}")
        elif a[2] != b[0]:
            errors.append(f"Join {pair} has different X values {a[2]} and {b[0]}")

    for pair in joins:
        check_edges(pair)
    # Distinct edges preserve a letter in each crop. Check both reviewed values.
    for item in separate:
        require(isinstance(item, dict), "Invalid separate edge entry")
        pair, xs, reason = item["parts"], item["x"], item["reason"]
        require(isinstance(xs, list) and len(xs) == 2 and all(map(unit, xs))
                and xs[0] != xs[1], f"Expected two distinct X values for {pair}")
        require(isinstance(reason, str) and reason.strip(), f"Missing reason for {pair}")
        check_edges(pair, xs)
    return len(joins), len(separate)


def audit(db, source, page, plan=None):
    def records(table, key):
        return db.execute(f"SELECT * FROM {table} WHERE source_id=? AND page_name=? "
                          f"ORDER BY {key}", (source, page))

    errors, words, parts, unnumbered, unframed = [], {}, {}, [], []
    dictionary = {r[0] for r in db.execute("SELECT id FROM greek_words")}
    for row in records("primary_source_words", "word_index"):
        i, text, sn = row["word_index"], row["text"], row["strong_number"]
        require(index(i) and i == len(words), f"Unexpected word index {i} at {len(words)}")
        require(isinstance(text, str) and text.strip(), f"Empty word {i}")
        words[str(i)] = [text, sn]
        if sn is None:
            unnumbered.append(i)
        elif not index(sn) or sn == 0 or sn not in dictionary:
            errors.append(f"Word {i} unknown Greek Strong {sn}")
        if row["strong_pronounce"] not in (0, 1) or not math.isfinite(row["strong_x_shift"]):
            errors.append(f"Word {i} invalid pronunciation flag or shift")
        missing = json.loads(row["missing_char_indexes_json"])
        if not (isinstance(missing, list) and all(index(n) and n < len(text) for n in missing)
                and len(set(missing)) == len(missing)):
            errors.append(f"Word {i} invalid missing character indexes")
        boxes = json.loads(row["rectangles_json"])
        require(isinstance(boxes, list), f"Word {i} invalid rectangle list")
        if not boxes:
            unframed.append(i)
        for k, box in enumerate(boxes):
            if not (isinstance(box, list) and len(box) == 4 and all(map(unit, box))
                    and box[0] < box[2] and box[1] < box[3]):
                errors.append(f"Word {i} invalid part {k}, excluded from geometry checks")
                continue
            parts[i, k] = box
    require(words, f"No words on {source}/{page}")
    if unframed:
        errors.append(f"Words without rectangles ({len(unframed)}): {unframed}")
    owners, verses, rings = {}, [], {}
    skipped_rings = 0
    order = list(range(len(words)))
    for row in records("primary_source_verses", "verse_index"):
        ref = f"{row['chapter_number']}:{row['verse_number']}"
        require(ref not in dict(verses), f"Duplicate verse {ref}")
        if not all(map(unit, (row["label_x"], row["label_y"]))):
            errors.append(f"{ref} invalid label")
        ids = json.loads(row["word_indexes_json"])
        require(isinstance(ids, list) and all(map(index, ids)), f"{ref} invalid word list")
        if not ids:
            errors.append(f"{ref} empty word list")
        verses.append((ref, ids))
        for i in ids:
            if str(i) not in words:
                errors.append(f"{ref} missing word {i}")
            if i in owners:
                errors.append(f"Word {i} repeated in {owners[i]} and {ref}")
            owners[i] = ref
        # Mirror Page.wordReadingOrder. Flutter navigation still needs a real check.
        members = set(ids)
        if ids != sorted(ids) and members.issubset(order) and len(members) == len(ids):
            start = next(n for n, i in enumerate(order) if i in members)
            order = [i for i in order if i not in members]
            order[start:start] = ids
        contours = json.loads(row["contours_json"])
        require(isinstance(contours, list), f"{ref} invalid contour list")
        if not contours:
            errors.append(f"{ref} has no contours")
            continue
        # A corner can protrude past the contour. Require some area in common,
        # leaving actual stroke coverage to the visual pass.
        linked = {key: box for key, box in parts.items() if key[0] in members}
        covered = set()
        complete = True
        for k, points in enumerate(contours):
            label = f"{ref} ring {k}"
            try:
                rings[label] = strips(points, label)
            except ValueError as exc:
                errors.append(f"{exc}, excluded from overlap and coverage checks")
                skipped_rings += 1
                complete = False
                continue
            hits = {key for key, box in linked.items()
                    if any(intersect(box, strip) for strip in rings[label])}
            if not hits:
                errors.append(f"{label} misses all linked parts")
            covered.update(hits)
        if complete:
            for i, k in sorted(linked.keys() - covered):
                errors.append(f"{ref} word {i} part {k} outside all its contours")
    for (a, aa), (b, bb) in combinations(rings.items(), 2):
        if any(intersect(r, s) for r in aa for s in bb):
            errors.append(f"Overlapping interiors of {a} and {b}")
    outside = sorted(set(range(len(words))) - owners.keys())
    print(f"{source}/{page} words={len(words)} parts={len(parts)} verses={len(verses)} "
          f"linked={len(words) - len(outside)} contours={len(rings)} skipped={skipped_rings}")
    print(f"Outside verses={outside}  Without Strong={unnumbered}")
    if plan is not None:
        shared, separate = compare_plan(plan, source, page, words, parts, verses, outside, order, errors)
        print(f"Plan joins={shared} separate_edges={separate} "
              f"order={'order' in plan} readings={'readings' in plan}")
    else:
        print("No plan. Coverage, reading order, text, expected Strong and joins unchecked.")
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", type=Path, required=True)
    parser.add_argument("--source", required=True)
    parser.add_argument("--page", required=True)
    parser.add_argument("--plan", type=Path)
    args = parser.parse_args()
    try:
        plan = None
        if args.plan:
            plan = json.loads(args.plan.read_text(encoding="utf-8-sig"))
            require(isinstance(plan, dict), "Expected a JSON plan object")
        uri = args.db.resolve(strict=True).as_uri() + "?mode=ro"
        with closing(sqlite3.connect(uri, uri=True)) as db:
            db.row_factory = sqlite3.Row
            db.execute("PRAGMA query_only=ON")
            db.execute("BEGIN")
            errors = audit(db, args.source, args.page, plan)
    except (OSError, sqlite3.Error, ValueError, TypeError, KeyError) as exc:
        print(f"Audit incomplete: {exc}", file=sys.stderr)
        return 2
    for error in errors:
        print(error, file=sys.stderr)
    print(f"Discrepancies={len(errors)}. Check the image, sources and app separately.")
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
