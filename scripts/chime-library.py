#!/usr/bin/env python3
"""Search openly licensed audio through Openverse (no API key), classify licenses,
and optionally download a candidate while recording its source and license.

Subcommands:
  search    query Openverse audio and write library/candidates.json + candidates.md
  classify  print the license class of one license code
  fetch     download one candidate by Openverse id and append notes/sources.md

Standard library only. Nothing here calls a paid service.
"""
import argparse
import datetime as _dt
import hashlib
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.openverse.org/v1/audio/"
UA = "chime-library/0.1 (local skill; python-urllib)"

# License classes. "code" is the Openverse license slug.
CLASSES = {
    "cc0": ("public-domain", "no attribution required; record source anyway"),
    "pdm": ("public-domain", "public domain mark; no attribution required; record source anyway"),
    "by": ("attribution", "allowed if attribution is written into notes/sources.md and delivered with the video"),
    "by-sa": ("share-alike", "attribution plus share-alike; only with --allow-sa and user agreement, because edits may have to carry the same license"),
    "by-nd": ("no-derivatives", "no derivatives; trimming, mixing or layering is an edit, so do not use in a mix"),
    "by-nc": ("non-commercial", "forbids commercial use; only with --allow-nc when the user confirms non-commercial use"),
    "by-nc-sa": ("non-commercial", "forbids commercial use and adds share-alike; only with --allow-nc when the user confirms non-commercial use"),
    "by-nc-nd": ("non-commercial", "forbids commercial use and derivatives; do not use in a mix"),
    "nc-sampling+": ("non-commercial", "sampling license with non-commercial terms; do not use"),
    "sampling+": ("unknown", "sampling license; terms differ; treat as not cleared"),
}


def norm(code):
    c = (code or "").strip().lower()
    for prefix in ("cc-", "cc "):
        if c.startswith(prefix):
            c = c[len(prefix):]
    return c.replace(" ", "-")


def classify(code):
    c = norm(code)
    if c in CLASSES:
        return CLASSES[c]
    return ("unknown", "license not recognized; do not use until the license is confirmed on the source page")


def usable(cls, allow_sa=False, allow_nc=False):
    if cls in ("public-domain", "attribution"):
        return True
    if cls == "share-alike":
        return allow_sa
    if cls == "non-commercial":
        return allow_nc
    return False


def http_get(url, timeout=30):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    return urllib.request.urlopen(req, timeout=timeout)


def cmd_search(a):
    params = {"q": a.query, "page_size": str(a.limit)}
    if a.license:
        params["license"] = a.license
    elif not (a.allow_nc or a.include_all):
        params["license_type"] = "commercial"
    if a.source:
        params["source"] = a.source
    if a.duration:
        params["length"] = a.duration
    url = API + "?" + urllib.parse.urlencode(params)
    try:
        with http_get(url) as r:
            data = json.load(r)
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as e:
        print(f"search failed: {e}", file=sys.stderr)
        print(f"query url: {url}", file=sys.stderr)
        return 3
    rows = []
    for r in data.get("results", []):
        cls, why = classify(r.get("license"))
        dur = r.get("duration")
        rows.append({
            "id": r.get("id"),
            "title": r.get("title"),
            "creator": r.get("creator"),
            "license": norm(r.get("license")),
            "license_version": r.get("license_version"),
            "license_url": r.get("license_url"),
            "license_class": cls,
            "usable_by_default": usable(cls),
            "license_note": why,
            "source": r.get("source"),
            "landing_url": r.get("foreign_landing_url"),
            "file_url": r.get("url"),
            "duration_s": round(dur / 1000, 2) if isinstance(dur, (int, float)) else None,
            "attribution": r.get("attribution"),
        })
    order = {"public-domain": 0, "attribution": 1, "share-alike": 2, "non-commercial": 3, "no-derivatives": 4, "unknown": 5}
    rows.sort(key=lambda x: order.get(x["license_class"], 9))
    os.makedirs(a.out, exist_ok=True)
    meta = {
        "query": a.query,
        "query_url": url,
        "searched_at": _dt.datetime.now().astimezone().isoformat(timespec="seconds"),
        "result_count_reported": data.get("result_count"),
        "results": rows,
    }
    with open(os.path.join(a.out, "candidates.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
    lines = [
        f"# Library candidates: {a.query}",
        "",
        f"- searched_at: {meta['searched_at']}",
        f"- query_url: {url}",
        f"- results on this page: {len(rows)} (reported total: {meta['result_count_reported']})",
        "- file_url from Openverse is often a preview file (for Freesound, an mp3 preview). Check quality before use.",
        "- License comes from the index. Confirm it on the landing page before the file goes into a delivered video.",
        "",
        "| # | title | creator | license | class | usable by default | duration s | source | landing |",
        "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for i, x in enumerate(rows, 1):
        title = (x["title"] or "").replace("|", "/")
        lines.append(
            f"| {i} | {title} | {x['creator'] or ''} | {x['license']} {x['license_version'] or ''} | {x['license_class']} | "
            f"{'yes' if x['usable_by_default'] else 'no'} | {x['duration_s'] if x['duration_s'] is not None else ''} | {x['source'] or ''} | {x['landing_url'] or ''} |"
        )
        lines.append(f"<!-- id {x['id']} -->")
    with open(os.path.join(a.out, "candidates.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print(f"wrote {os.path.join(a.out, 'candidates.json')} and candidates.md ({len(rows)} results)")
    for x in rows:
        print(f"  {x['id']}  {x['license']:<9} {x['license_class']:<14} {x['title']}")
    return 0


def cmd_classify(a):
    for code in a.codes:
        cls, why = classify(code)
        print(f"{code}\t{cls}\t{'usable by default' if usable(cls) else 'not usable by default'}\t{why}")
    return 0


def cmd_fetch(a):
    cand_path = os.path.join(a.candidates, "candidates.json")
    with open(cand_path, encoding="utf-8") as f:
        meta = json.load(f)
    hit = next((x for x in meta["results"] if x["id"] == a.id), None)
    if not hit:
        print(f"id {a.id} not in {cand_path}", file=sys.stderr)
        return 2
    cls = hit["license_class"]
    if not usable(cls, a.allow_sa, a.allow_nc) or (cls == "non-commercial" and hit["license"] == "by-nc-nd"):
        print(f"refusing to download: license {hit['license']} is {cls}. {hit['license_note']}", file=sys.stderr)
        return 4
    if not hit.get("file_url"):
        print("candidate has no file url", file=sys.stderr)
        return 2
    os.makedirs(a.dest, exist_ok=True)
    ext = os.path.splitext(urllib.parse.urlparse(hit["file_url"]).path)[1] or ".bin"
    raw = os.path.join(a.dest, f"{a.id}{ext}")
    try:
        with http_get(hit["file_url"], timeout=60) as r, open(raw, "wb") as f:
            f.write(r.read())
    except (urllib.error.URLError, TimeoutError) as e:
        print(f"download failed: {e}", file=sys.stderr)
        return 3
    sha = hashlib.sha256(open(raw, "rb").read()).hexdigest()
    wav = os.path.join(a.dest, f"{a.id}.wav")
    rc = os.system(f'ffmpeg -y -hide_banner -loglevel error -i "{raw}" -ac 2 -ar 48000 -c:a pcm_s16le "{wav}"')
    if rc != 0:
        print("ffmpeg could not convert the download", file=sys.stderr)
        return 3
    attribution_required = cls != "public-domain"
    record = dict(hit, downloaded_file=raw, wav_file=wav, sha256=sha,
                  downloaded_at=_dt.datetime.now().astimezone().isoformat(timespec="seconds"),
                  used_for=a.used_for or "")
    with open(os.path.join(a.dest, f"{a.id}.source.json"), "w", encoding="utf-8") as f:
        json.dump(record, f, ensure_ascii=False, indent=2)
    log = a.sources
    os.makedirs(os.path.dirname(log) or ".", exist_ok=True)
    new = not os.path.exists(log)
    with open(log, "a", encoding="utf-8") as f:
        if new:
            f.write("# Sources and licenses\n\nEvery downloaded sound or music file used in this session.\n\n")
            f.write("| file | title | creator | license | class | attribution required | landing | used for | sha256 |\n")
            f.write("| --- | --- | --- | --- | --- | --- | --- | --- | --- |\n")
        title = (hit["title"] or "").replace("|", "/")
        f.write(f"| {wav} | {title} | {hit['creator'] or ''} | {hit['license']} {hit['license_version'] or ''} | {cls} | "
                f"{'yes' if attribution_required else 'no (record anyway)'} | {hit['landing_url'] or ''} | {a.used_for or ''} | {sha[:16]} |\n")
    print(f"downloaded {raw}\nwrote {wav}\nrecorded in {log}")
    if attribution_required:
        print("attribution required. Credit line:")
        print("  " + (hit.get("attribution") or f'"{hit["title"]}" by {hit["creator"]}, {hit["license"]}'))
    return 0


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("search")
    s.add_argument("query")
    s.add_argument("--out", default="library")
    s.add_argument("--limit", type=int, default=20)
    s.add_argument("--license", help="comma list of Openverse license slugs, e.g. cc0,pdm or cc0,by")
    s.add_argument("--source", help="e.g. freesound, jamendo")
    s.add_argument("--duration", help="short (<30s), medium, long")
    s.add_argument("--allow-nc", action="store_true", help="do not restrict to commercial-use licenses")
    s.add_argument("--include-all", action="store_true", help="show every license, for review only")
    c = sub.add_parser("classify")
    c.add_argument("codes", nargs="+")
    d = sub.add_parser("fetch")
    d.add_argument("id")
    d.add_argument("--candidates", default="library")
    d.add_argument("--dest", default="library/files")
    d.add_argument("--sources", default="notes/sources.md")
    d.add_argument("--used-for", default="")
    d.add_argument("--allow-sa", action="store_true")
    d.add_argument("--allow-nc", action="store_true")
    a = p.parse_args()
    return {"search": cmd_search, "classify": cmd_classify, "fetch": cmd_fetch}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
