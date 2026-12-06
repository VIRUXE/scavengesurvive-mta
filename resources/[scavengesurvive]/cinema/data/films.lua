-- The programme, played in this order and then again. Every film is public domain, taken from Wikimedia Commons
-- (the file page is in /srv/films/manifest.json on nasa) by fetch_films.py, which also makes the soundtrack.
-- file: the name under the filmBase setting, as <file>.webm (VP9/Opus 480p: MTA's browser has no H.264 or AAC)
-- and <file>.mp3 (constant-bitrate mono, the 3D sound); seconds: running time. Only films with sound are kept.
return {
    { file = "night_of_the_living_dead_1968", title = "Night of the Living Dead (1968)", seconds = 5753 },
    { file = "carnival_of_souls_1962", title = "Carnival of Souls (1962)", seconds = 4663 },
}
