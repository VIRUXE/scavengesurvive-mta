#!/usr/bin/env python3
"""Fetch the drive-in films (cinema resource) from Wikimedia Commons into /srv/films on nasa. Copy it there and run
it detached: setsid nohup python3 fetch_films.py >> fetch_films.log 2>&1 < /dev/null &

For each film: search Commons, keep the longest video over 55 minutes whose licence is public domain, download its
480p VP9 WebM (or the original when it is already 480p or less and WebM), make the soundtrack as constant-bitrate
MP3 (MTA seeks streamed sounds by byte, which is only exact at a constant bitrate), and record it in manifest.json.
Commons rate-limits: requests are spaced out and a 429 waits as long as it asks. Safe to run again: done films are
skipped, partial downloads resume.
"""
import json, os, subprocess, sys, time, urllib.error, urllib.parse, urllib.request

ROOT = "/srv/films"
UA = {"User-Agent": "ss-cinema/1.0 (drive-in film fetch)"}
API = "https://commons.wikimedia.org/w/api.php?"

FILMS = [  # slug, Commons search, display title
    ("night_of_the_living_dead_1968", "Night of the Living Dead 1968", "Night of the Living Dead (1968)"),
    ("carnival_of_souls_1962", "Carnival of Souls 1962 Herk Harvey", "Carnival of Souls (1962)"),
    ("the_last_man_on_earth_1964", "Last Man on Earth 1964", "The Last Man on Earth (1964)"),
    ("white_zombie_1932", "White Zombie 1932", "White Zombie (1932)"),
    ("nosferatu_1922", "Nosferatu 1922", "Nosferatu (1922)"),
    ("dementia_13_1963", "Dementia 13 1963", "Dementia 13 (1963)"),
    ("the_brain_that_wouldnt_die_1962", "Brain That Wouldn't Die 1962", "The Brain That Wouldn't Die (1962)"),
    ("the_little_shop_of_horrors_1960", "Little Shop of Horrors 1960", "The Little Shop of Horrors (1960)"),
    ("plan_9_from_outer_space_1959", "Plan 9 from Outer Space", "Plan 9 from Outer Space (1959)"),
    ("the_terror_1963", "The Terror 1963", "The Terror (1963)"),
    ("the_phantom_of_the_opera_1925", "Phantom of the Opera 1925", "The Phantom of the Opera (1925)"),
    ("metropolis_1927", "Metropolis 1927 Fritz Lang", "Metropolis (1927)"),
    ("killers_from_space_1954", "Killers from Space 1954", "Killers from Space (1954)"),
    ("robot_monster_1953", "Robot Monster 1953", "Robot Monster (1953)"),
    ("teenagers_from_outer_space_1959", "Teenagers from Outer Space 1959", "Teenagers from Outer Space (1959)"),
    ("the_hitch_hiker_1953", "The Hitch-Hiker 1953", "The Hitch-Hiker (1953)"),
    ("detour_1945", "Detour 1945 Ulmer", "Detour (1945)"),
    ("charade_1963", "Charade 1963", "Charade (1963)"),
    ("the_general_1926", "The General 1926 Keaton", "The General (1926)"),
    ("revolt_of_the_zombies_1936", "Revolt of the Zombies 1936", "Revolt of the Zombies (1936)"),
    ("last_woman_on_earth_1960", "Last Woman on Earth 1960", "Last Woman on Earth (1960)"),
    ("five_1951", "Five 1951 Arch Oboler", "Five (1951)"),
    ("house_on_haunted_hill_1959", "House on Haunted Hill 1959", "House on Haunted Hill (1959)"),
    ("the_day_of_the_triffids_1962", "Day of the Triffids 1962", "The Day of the Triffids (1962)"),
]


def log(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


def api(params):
    url = API + urllib.parse.urlencode(params | {"format": "json"})
    for attempt in range(12):
        time.sleep(5)
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60))
        except urllib.error.HTTPError as e:
            if e.code != 429:
                raise
            wait = int(e.headers.get("Retry-After") or 60) + 5
            log(f"  429, waiting {wait}s")
            time.sleep(wait)
    raise RuntimeError("Commons kept refusing")


def pick(query):
    r = api({"action": "query", "generator": "search", "gsrsearch": query + " filetype:video", "gsrnamespace": 6,
             "gsrlimit": 10, "prop": "videoinfo|info", "inprop": "url", "viprop": "url|size|extmetadata|derivatives"})
    best = None
    for p in (r.get("query", {}).get("pages") or {}).values():
        v = p["videoinfo"][0]
        secs = float(v.get("duration") or 0)
        lic = v.get("extmetadata", {}).get("LicenseShortName", {}).get("value", "")
        if secs < 55 * 60 or "public domain" not in lic.lower():
            continue
        if best is None or secs > best["secs"]:
            src = next((d["src"] for d in v.get("derivatives", []) if d.get("transcodekey") == "480p.vp9.webm"), None)
            if not src and p["title"].lower().endswith(".webm") and (v.get("height") or 9999) <= 576:
                src = v["url"]
            best = {"commons": p["title"], "page": p.get("fullurl"), "licence": lic, "secs": secs, "src": src,
                    "height": v.get("height")}
    return best


def download(url, path):
    for attempt in range(40):
        if subprocess.call(["curl", "-sS", "-A", UA["User-Agent"], "-C", "-", "-o", path, url]) == 0:
            return True
        time.sleep(15)
    return False


def duration(path):
    out = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path])
    return float(out)


def main():
    os.chdir(ROOT)
    manifest_path = os.path.join(ROOT, "manifest.json")
    manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
    for slug, query, title in FILMS:
        if slug in manifest.get("_skipped", {}) and manifest["_skipped"][slug].startswith("no sound"):
            log(f"{slug}: has no sound, skipped")
            continue
        if slug in manifest and os.path.exists(slug + ".webm") and os.path.exists(slug + ".mp3"):
            log(f"{slug}: already done")
            continue
        log(f"{slug}: searching")
        best = pick(query)
        if not best:
            log(f"{slug}: no full-length public-domain video on Commons, skipped")
            manifest.setdefault("_skipped", {})[slug] = "not on Commons"
            continue
        if not best["src"]:
            log(f"{slug}: {best['commons']} has no 480p WebM ({best['height']}p original), skipped")
            manifest.setdefault("_skipped", {})[slug] = f"no 480p WebM: {best['commons']}"
            continue
        if os.path.exists(slug + ".webm"):
            log(f"{slug}: {best['commons']} already here")
        else:
            log(f"{slug}: {best['commons']} ({best['secs'] / 60:.0f} min, {best['licence']}) downloading")
            if not download(best["src"], slug + ".webm.part"):
                log(f"{slug}: download failed, try again later")
                continue
            os.replace(slug + ".webm.part", slug + ".webm")
        # only films with sound: an upload with no audio track (a silent film without a score) is dropped
        streams = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "stream=codec_type", "-of",
                                           "csv=p=0", slug + ".webm"]).decode().split()
        if "audio" not in streams:
            os.remove(slug + ".webm")
            log(f"{slug}: {best['commons']} has no sound, skipped")
            manifest.setdefault("_skipped", {})[slug] = f"no sound: {best['commons']}"
            json.dump(manifest, open(manifest_path, "w"), indent=2)
            continue
        subprocess.check_call(["nice", "ffmpeg", "-v", "error", "-y", "-i", slug + ".webm", "-vn", "-ac", "1",
                               "-ar", "44100", "-c:a", "libmp3lame", "-b:a", "64k", slug + ".mp3"])
        manifest[slug] = {"title": title, "seconds": round(duration(slug + ".webm")), "commons": best["commons"],
                          "page": best["page"], "licence": best["licence"]}
        manifest.get("_skipped", {}).pop(slug, None)
        json.dump(manifest, open(manifest_path, "w"), indent=2)
        log(f"{slug}: done, {manifest[slug]['seconds']}s")
    json.dump(manifest, open(manifest_path, "w"), indent=2)
    log("all done")


if __name__ == "__main__":
    sys.exit(main())
