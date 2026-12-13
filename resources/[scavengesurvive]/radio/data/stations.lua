-- luacheck: ignore 631
-- Broadcast stations of the radio resource. Every audio file is public domain or CC0; the licence line of each track is
-- the statement shown on its source page. Files are transcoded to mp3 into radio/files/ (see the download list in the report).
-- site is the power site (power/data/sites.lua) that feeds the station's transmitter: it is on air only while that
-- site is lit (nil: always on air, the emergency loop). x, y, z is the transmitter, one of the world's masts
-- (data/masts.lua): the Big Ear for the emergency loop and Midnight Readings, the LS and LV airport radars, Area 69
-- and Missionary Hill.

-- lang:begin
local NAMES = {
    emergency_broadcast = "radio.station.emergencyBroadcast",
    capitol_wire = "radio.station.capitolWire",
    static_orbit = "radio.station.staticOrbit",
    jazz_age_ballroom = "radio.station.jazzAgeBallroom",
    blue_parlor = "radio.station.blueParlor",
    midnight_readings = "radio.station.midnightReadings",
}
-- lang:end

return {
    -- Emergency Broadcast, 88.3 MHz, 4 tracks, 53 min. Looping civil defense instruction films (US government works), always on air.
    --   01 Duck and Cover, 555s
    --        source: https://archive.org/details/DuckandC1951
    --        licence: http://creativecommons.org/licenses/publicdomain/ (Public Domain); 1951 Federal Civil Defense Administration film
    --   02 Survival Under Atomic Attack, 526s
    --        source: https://archive.org/details/Survival1951
    --        licence: http://creativecommons.org/licenses/publicdomain/ (Public Domain); creator on page: U.S. Office of Civil Defense, 1951
    --   03 Shock Troops of Disaster, 657s
    --        source: https://archive.org/details/ShockTro1938
    --        licence: http://creativecommons.org/licenses/publicdomain/ (Public Domain); creator on page: U.S. Work Projects Administration, 1938
    --   04 About Fallout, 1413s
    --        source: https://archive.org/details/AboutFal1963
    --        licence: http://creativecommons.org/licenses/publicdomain/ (Public Domain); creator on page: U.S. Department of Defense, Office of Civil Defense, 1963
    {
        id = "emergency-broadcast",
        name = NAMES.emergency_broadcast,
        freq = 88.3,
        site = nil,
        x = -303.5,
        y = 1281.3,
        z = 37.6,
        reach = 6000,
        tracks = {
            { file = "emergency-broadcast/01-duck-and-cover.mp3", seconds = 555, title = "Duck and Cover" },
            {
                file = "emergency-broadcast/02-survival-under-atomic-attack.mp3",
                seconds = 526,
                title = "Survival Under Atomic Attack",
            },
            {
                file = "emergency-broadcast/03-shock-troops-of-disaster.mp3",
                seconds = 657,
                title = "Shock Troops of Disaster",
            },
            { file = "emergency-broadcast/04-about-fallout.mp3", seconds = 1413, title = "About Fallout" },
        },
    },
    -- Capitol Wire, 91.7 MHz, 4 tracks, 89 min. Fireside chats of President Roosevelt, 1939 to 1943 (US government works).
    --   01 Fireside Chat on the European War, 1939, 656s
    --        source: https://archive.org/details/1September31939FiresideChat14OnTheEuropeanWarFDR
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); speech by the US President, a US federal government work
    --   02 Fireside Chat on the War with Japan, 1941, 1644s
    --        source: https://archive.org/details/6December91941FiresideChat19OnTheWarWithJapanFRD
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); speech by the US President, a US federal government work
    --   03 Fireside Chat on the Coal Crisis, 1943, 1333s
    --        source: https://archive.org/details/11May21943FiresideChat24OnTheCoalCrisisFDR
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); speech by the US President, a US federal government work
    --   04 Fireside Chat on the Home Front, 1942, 1709s
    --        source: https://archive.org/details/10October121942FiresideChat23OnTheHomeFrontFDR
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); speech by the US President, a US federal government work
    {
        id = "capitol-wire",
        name = NAMES.capitol_wire,
        freq = 91.7,
        site = "pump_ls",
        x = 1663.6,
        y = -2362.7,
        z = 31.7,
        reach = 6000,
        tracks = {
            {
                file = "capitol-wire/01-fireside-chat-on-the-european-war-1939.mp3",
                seconds = 656,
                title = "Fireside Chat on the European War, 1939",
            },
            {
                file = "capitol-wire/02-fireside-chat-on-the-war-with-japan-1941.mp3",
                seconds = 1644,
                title = "Fireside Chat on the War with Japan, 1941",
            },
            {
                file = "capitol-wire/03-fireside-chat-on-the-coal-crisis-1943.mp3",
                seconds = 1333,
                title = "Fireside Chat on the Coal Crisis, 1943",
            },
            {
                file = "capitol-wire/04-fireside-chat-on-the-home-front-1942.mp3",
                seconds = 1709,
                title = "Fireside Chat on the Home Front, 1942",
            },
        },
    },
    -- Static Orbit, 95.2 MHz, 5 tracks, 50 min. NASA Apollo 11 onboard audio highlights: voices out of the dark.
    --   01 Apollo 11 onboard audio, highlight clip 1, 354s
    --        source: https://archive.org/details/Apollo11Audio
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); creator on page: NASA, a US federal government work
    --   02 Apollo 11 onboard audio, highlight clip 2, 717s
    --        source: https://archive.org/details/Apollo11Audio
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); creator on page: NASA, a US federal government work
    --   03 Apollo 11 onboard audio, highlight clip 3, 908s
    --        source: https://archive.org/details/Apollo11Audio
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); creator on page: NASA, a US federal government work
    --   04 Apollo 11 onboard audio, highlight clip 4, 252s
    --        source: https://archive.org/details/Apollo11Audio
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); creator on page: NASA, a US federal government work
    --   05 Apollo 11 onboard audio, highlight clip 5, 778s
    --        source: https://archive.org/details/Apollo11Audio
    --        licence: http://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); creator on page: NASA, a US federal government work
    {
        id = "static-orbit",
        name = NAMES.static_orbit,
        freq = 95.2,
        site = "pump_vm",
        x = 210.4,
        y = 1822.7,
        z = 7.6,
        reach = 6000,
        tracks = {
            {
                file = "static-orbit/01-apollo-11-onboard-audio-highlight-clip-1.mp3",
                seconds = 354,
                title = "Apollo 11 onboard audio, highlight clip 1",
            },
            {
                file = "static-orbit/02-apollo-11-onboard-audio-highlight-clip-2.mp3",
                seconds = 717,
                title = "Apollo 11 onboard audio, highlight clip 2",
            },
            {
                file = "static-orbit/03-apollo-11-onboard-audio-highlight-clip-3.mp3",
                seconds = 908,
                title = "Apollo 11 onboard audio, highlight clip 3",
            },
            {
                file = "static-orbit/04-apollo-11-onboard-audio-highlight-clip-4.mp3",
                seconds = 252,
                title = "Apollo 11 onboard audio, highlight clip 4",
            },
            {
                file = "static-orbit/05-apollo-11-onboard-audio-highlight-clip-5.mp3",
                seconds = 778,
                title = "Apollo 11 onboard audio, highlight clip 5",
            },
        },
    },
    -- Jazz Age Ballroom, 101.4 MHz, 22 tracks, 67 min. Instrumental ragtime, jazz and dance records, 1910s to 1924 (Library of Congress National Jukebox).
    --   01 Two-step medley no. 10, 215s
    --        source: https://archive.org/details/loc-jukebox-224493-two-step-medley-no-10
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1911" (Library of Congress National Jukebox mirror)
    --   02 Ramshackle rag, 183s
    --        source: https://archive.org/details/loc-jukebox-646422-ramshackle-rag
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1911" (Library of Congress National Jukebox mirror)
    --   03 Ramshackle rag, 142s
    --        source: https://archive.org/details/loc-jukebox-131069-ramshackle-rag
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1911" (Library of Congress National Jukebox mirror)
    --   04 Omena intermezzo, 155s
    --        source: https://archive.org/details/loc-jukebox-260318-omena-intermezzo
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1912" (Library of Congress National Jukebox mirror)
    --   05 A Rhinewine rag, 145s
    --        source: https://archive.org/details/loc-jukebox-424773-a-rhinewine-rag
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1912" (Library of Congress National Jukebox mirror)
    --   06 Hungarian rag, 161s
    --        source: https://archive.org/details/loc-jukebox-133500-hungarian-rag
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1913" (Library of Congress National Jukebox mirror)
    --   07 Desecration rag (A classic nightmare), 184s
    --        source: https://archive.org/details/loc-jukebox-134701-desecration-rag-a-classic-nightmare
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1914" (Library of Congress National Jukebox mirror)
    --   08 Meadowbrook, 224s
    --        source: https://archive.org/details/loc-jukebox-11176-meadowbrook
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1914" (Library of Congress National Jukebox mirror)
    --   09 It's tulip time in Holland, 202s
    --        source: https://archive.org/details/loc-jukebox-187813-it-s-tulip-time-in-holland
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1915" (Library of Congress National Jukebox mirror)
    --   10 Graveyard blues, 205s
    --        source: https://archive.org/details/loc-jukebox-713061-graveyard-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1918" (Library of Congress National Jukebox mirror)
    --   11 Skeleton jangle, 176s
    --        source: https://archive.org/details/loc-jukebox-28585-skeleton-jangle
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1918" (Library of Congress National Jukebox mirror)
    --   12 Just blue, 185s
    --        source: https://archive.org/details/loc-jukebox-30498-just-blue
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1918" (Library of Congress National Jukebox mirror)
    --   13 Mystery!, 199s
    --        source: https://archive.org/details/loc-jukebox-188628-mystery
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1919" (Library of Congress National Jukebox mirror)
    --   14 Venetian moon, 195s
    --        source: https://archive.org/details/loc-jukebox-35285-venetian-moon
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1920" (Library of Congress National Jukebox mirror)
    --   15 Rose of Washington Square, 197s
    --        source: https://archive.org/details/loc-jukebox-35904-rose-of-washington-square
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1920" (Library of Congress National Jukebox mirror)
    --   16 I'd love to fall asleep and wake up in my mammy's arms, 171s
    --        source: https://archive.org/details/loc-jukebox-38084-i-d-love-to-fall-asleep-and-wake-up-in-my-mammy-s-arms
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1920" (Library of Congress National Jukebox mirror)
    --   17 My little bimbo down on the Bamboo Isle, 171s
    --        source: https://archive.org/details/loc-jukebox-327172-my-little-bimbo-down-on-the-bamboo-isle
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1920" (Library of Congress National Jukebox mirror)
    --   18 Rose, 172s
    --        source: https://archive.org/details/loc-jukebox-39353-rose
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1921" (Library of Congress National Jukebox mirror)
    --   19 Bright eyes, 180s
    --        source: https://archive.org/details/loc-jukebox-39372-bright-eyes
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1921" (Library of Congress National Jukebox mirror)
    --   20 Toddle, 186s
    --        source: https://archive.org/details/loc-jukebox-40546-toddle
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1921" (Library of Congress National Jukebox mirror)
    --   21 Rosy posy, 192s
    --        source: https://archive.org/details/loc-jukebox-667674-rosy-posy
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1922" (Library of Congress National Jukebox mirror)
    --   22 Struttin' at the strutter's ball, 178s
    --        source: https://archive.org/details/loc-jukebox-63051-struttin-at-the-strutter-s-ball
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1922" (Library of Congress National Jukebox mirror)
    {
        id = "jazz-age-ballroom",
        name = NAMES.jazz_age_ballroom,
        freq = 101.4,
        site = "pump_lv",
        x = 1294.9,
        y = 1502.5,
        z = 26.0,
        reach = 6000,
        tracks = {
            {
                file = "jazz-age-ballroom/01-two-step-medley-no-10.mp3",
                seconds = 215,
                title = "Two-step medley no. 10",
            },
            { file = "jazz-age-ballroom/02-ramshackle-rag.mp3", seconds = 183, title = "Ramshackle rag" },
            { file = "jazz-age-ballroom/03-ramshackle-rag.mp3", seconds = 142, title = "Ramshackle rag" },
            { file = "jazz-age-ballroom/04-omena-intermezzo.mp3", seconds = 155, title = "Omena intermezzo" },
            { file = "jazz-age-ballroom/05-a-rhinewine-rag.mp3", seconds = 145, title = "A Rhinewine rag" },
            { file = "jazz-age-ballroom/06-hungarian-rag.mp3", seconds = 161, title = "Hungarian rag" },
            {
                file = "jazz-age-ballroom/07-desecration-rag-a-classic-nightmare.mp3",
                seconds = 184,
                title = "Desecration rag (A classic nightmare)",
            },
            { file = "jazz-age-ballroom/08-meadowbrook.mp3", seconds = 224, title = "Meadowbrook" },
            {
                file = "jazz-age-ballroom/09-it-s-tulip-time-in-holland.mp3",
                seconds = 202,
                title = "It's tulip time in Holland",
            },
            { file = "jazz-age-ballroom/10-graveyard-blues.mp3", seconds = 205, title = "Graveyard blues" },
            { file = "jazz-age-ballroom/11-skeleton-jangle.mp3", seconds = 176, title = "Skeleton jangle" },
            { file = "jazz-age-ballroom/12-just-blue.mp3", seconds = 185, title = "Just blue" },
            { file = "jazz-age-ballroom/13-mystery.mp3", seconds = 199, title = "Mystery!" },
            { file = "jazz-age-ballroom/14-venetian-moon.mp3", seconds = 195, title = "Venetian moon" },
            {
                file = "jazz-age-ballroom/15-rose-of-washington-square.mp3",
                seconds = 197,
                title = "Rose of Washington Square",
            },
            {
                file = "jazz-age-ballroom/16-i-d-love-to-fall-asleep-and-wake-up-in-m.mp3",
                seconds = 171,
                title = "I'd love to fall asleep and wake up in my mammy's arms",
            },
            {
                file = "jazz-age-ballroom/17-my-little-bimbo-down-on-the-bamboo-isle.mp3",
                seconds = 171,
                title = "My little bimbo down on the Bamboo Isle",
            },
            { file = "jazz-age-ballroom/18-rose.mp3", seconds = 172, title = "Rose" },
            { file = "jazz-age-ballroom/19-bright-eyes.mp3", seconds = 180, title = "Bright eyes" },
            { file = "jazz-age-ballroom/20-toddle.mp3", seconds = 186, title = "Toddle" },
            { file = "jazz-age-ballroom/21-rosy-posy.mp3", seconds = 192, title = "Rosy posy" },
            {
                file = "jazz-age-ballroom/22-struttin-at-the-strutter-s-ball.mp3",
                seconds = 178,
                title = "Struttin' at the strutter's ball",
            },
        },
    },
    -- Blue Parlor Radio, 104.6 MHz, 22 tracks, 68 min. Vocal blues and popular songs, 1910s to 1924 (Library of Congress National Jukebox).
    --   01 Ain't that a shame, 166s
    --        source: https://archive.org/details/loc-jukebox-3235-ain-t-that-a-shame
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1901" (Library of Congress National Jukebox mirror)
    --   02 Ain't that a shame, 176s
    --        source: https://archive.org/details/loc-jukebox-2900-ain-t-that-a-shame
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1902" (Library of Congress National Jukebox mirror)
    --   03 Jolly jingles, 306s
    --        source: https://archive.org/details/loc-jukebox-129897-jolly-jingles
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1911" (Library of Congress National Jukebox mirror)
    --   04 Chinese blues, 188s
    --        source: https://archive.org/details/loc-jukebox-15547-chinese-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1915" (Library of Congress National Jukebox mirror)
    --   05 The Honolulu blues, 163s
    --        source: https://archive.org/details/loc-jukebox-17426-the-honolulu-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1916" (Library of Congress National Jukebox mirror)
    --   06 Money blues, 149s
    --        source: https://archive.org/details/loc-jukebox-19693-money-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1916" (Library of Congress National Jukebox mirror)
    --   07 Paradise blues, 176s
    --        source: https://archive.org/details/loc-jukebox-19337-paradise-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1916" (Library of Congress National Jukebox mirror)
    --   08 Livery stable blues, 188s
    --        source: https://archive.org/details/loc-jukebox-186254-livery-stable-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1917" (Library of Congress National Jukebox mirror)
    --   09 Livery stable blues, 172s
    --        source: https://archive.org/details/loc-jukebox-657649-livery-stable-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1917" (Library of Congress National Jukebox mirror)
    --   10 Mournin' blues, 173s
    --        source: https://archive.org/details/loc-jukebox-185943-mournin-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1918" (Library of Congress National Jukebox mirror)
    --   11 Lullaby blues (In the evening), 168s
    --        source: https://archive.org/details/loc-jukebox-31826-lullaby-blues-in-the-evening
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1919" (Library of Congress National Jukebox mirror)
    --   12 Left all alone again blues, 189s
    --        source: https://archive.org/details/loc-jukebox-35462-left-all-alone-again-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1920" (Library of Congress National Jukebox mirror)
    --   13 Home again blues, 166s
    --        source: https://archive.org/details/loc-jukebox-40650-home-again-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1921" (Library of Congress National Jukebox mirror)
    --   14 Jazz me blues, 185s
    --        source: https://archive.org/details/loc-jukebox-40212-jazz-me-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1921" (Library of Congress National Jukebox mirror)
    --   15 Early in the morning blues, 184s
    --        source: https://archive.org/details/loc-jukebox-63330-early-in-the-morning-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1922" (Library of Congress National Jukebox mirror)
    --   16 Down hearted blues, 207s
    --        source: https://archive.org/details/loc-jukebox-670189-down-hearted-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    --   17 Farewell blues, 190s
    --        source: https://archive.org/details/loc-jukebox-66438-farewell-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    --   18 Mama's got the blues, 178s
    --        source: https://archive.org/details/loc-jukebox-670761-mama-s-got-the-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    --   19 'Taint nobody's biz-ness if I do, 169s
    --        source: https://archive.org/details/loc-jukebox-66971-taint-nobody-s-biz-ness-if-i-do
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    --   20 Triflin' blues, 179s
    --        source: https://archive.org/details/loc-jukebox-66972-triflin-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    --   21 Family trouble blues, 207s
    --        source: https://archive.org/details/loc-jukebox-670905-family-trouble-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    --   22 Midnight blues, 197s
    --        source: https://archive.org/details/loc-jukebox-671101-midnight-blues
    --        licence: https://creativecommons.org/publicdomain/mark/1.0/ (Public Domain Mark 1.0); page rights: "Public domain. Sound recording first published 1923" (Library of Congress National Jukebox mirror)
    {
        id = "blue-parlor",
        name = NAMES.blue_parlor,
        freq = 104.6,
        site = "pump_sf",
        x = -2501.8,
        y = -701.2,
        z = 227.1,
        reach = 6000,
        tracks = {
            { file = "blue-parlor/01-ain-t-that-a-shame.mp3", seconds = 166, title = "Ain't that a shame" },
            { file = "blue-parlor/02-ain-t-that-a-shame.mp3", seconds = 176, title = "Ain't that a shame" },
            { file = "blue-parlor/03-jolly-jingles.mp3", seconds = 306, title = "Jolly jingles" },
            { file = "blue-parlor/04-chinese-blues.mp3", seconds = 188, title = "Chinese blues" },
            { file = "blue-parlor/05-the-honolulu-blues.mp3", seconds = 163, title = "The Honolulu blues" },
            { file = "blue-parlor/06-money-blues.mp3", seconds = 149, title = "Money blues" },
            { file = "blue-parlor/07-paradise-blues.mp3", seconds = 176, title = "Paradise blues" },
            { file = "blue-parlor/08-livery-stable-blues.mp3", seconds = 188, title = "Livery stable blues" },
            { file = "blue-parlor/09-livery-stable-blues.mp3", seconds = 172, title = "Livery stable blues" },
            { file = "blue-parlor/10-mournin-blues.mp3", seconds = 173, title = "Mournin' blues" },
            {
                file = "blue-parlor/11-lullaby-blues-in-the-evening.mp3",
                seconds = 168,
                title = "Lullaby blues (In the evening)",
            },
            {
                file = "blue-parlor/12-left-all-alone-again-blues.mp3",
                seconds = 189,
                title = "Left all alone again blues",
            },
            { file = "blue-parlor/13-home-again-blues.mp3", seconds = 166, title = "Home again blues" },
            { file = "blue-parlor/14-jazz-me-blues.mp3", seconds = 185, title = "Jazz me blues" },
            {
                file = "blue-parlor/15-early-in-the-morning-blues.mp3",
                seconds = 184,
                title = "Early in the morning blues",
            },
            { file = "blue-parlor/16-down-hearted-blues.mp3", seconds = 207, title = "Down hearted blues" },
            { file = "blue-parlor/17-farewell-blues.mp3", seconds = 190, title = "Farewell blues" },
            { file = "blue-parlor/18-mama-s-got-the-blues.mp3", seconds = 178, title = "Mama's got the blues" },
            {
                file = "blue-parlor/19-taint-nobody-s-biz-ness-if-i-do.mp3",
                seconds = 169,
                title = "'Taint nobody's biz-ness if I do",
            },
            { file = "blue-parlor/20-triflin-blues.mp3", seconds = 179, title = "Triflin' blues" },
            { file = "blue-parlor/21-family-trouble-blues.mp3", seconds = 207, title = "Family trouble blues" },
            { file = "blue-parlor/22-midnight-blues.mp3", seconds = 197, title = "Midnight blues" },
        },
    },
    -- Midnight Readings, 107.2 MHz, 4 tracks, 87 min. LibriVox readings of public domain horror stories.
    --   01 The Tell-Tale Heart (Edgar Allan Poe), 940s
    --        source: https://archive.org/details/ghost_and_horror_17_1208_librivox
    --        licence: http://creativecommons.org/publicdomain/zero/1.0/ (CC0 1.0 Universal Public Domain Dedication, as shown on the page); LibriVox volunteer recording of a public domain text
    --   02 The Monkey's Paw (W. W. Jacobs), 1794s
    --        source: https://archive.org/details/ghost_and_horror_17_1208_librivox
    --        licence: http://creativecommons.org/publicdomain/zero/1.0/ (CC0 1.0 Universal Public Domain Dedication, as shown on the page); LibriVox volunteer recording of a public domain text
    --   03 The Statement of Randolph Carter (H. P. Lovecraft), 975s
    --        source: https://archive.org/details/ghost_and_horror_17_1208_librivox
    --        licence: http://creativecommons.org/publicdomain/zero/1.0/ (CC0 1.0 Universal Public Domain Dedication, as shown on the page); LibriVox volunteer recording of a public domain text
    --   04 An Occurrence at Owl Creek Bridge (Ambrose Bierce), 1536s
    --        source: https://archive.org/details/ghost_and_horror_17_1208_librivox
    --        licence: http://creativecommons.org/publicdomain/zero/1.0/ (CC0 1.0 Universal Public Domain Dedication, as shown on the page); LibriVox volunteer recording of a public domain text
    {
        id = "midnight-readings",
        name = NAMES.midnight_readings,
        freq = 107.2,
        site = "fc_drivein",
        x = -303.5,
        y = 1281.3,
        z = 37.6,
        reach = 6000,
        tracks = {
            {
                file = "midnight-readings/01-the-tell-tale-heart-edgar-allan-poe.mp3",
                seconds = 940,
                title = "The Tell-Tale Heart (Edgar Allan Poe)",
            },
            {
                file = "midnight-readings/02-the-monkey-s-paw-w-w-jacobs.mp3",
                seconds = 1794,
                title = "The Monkey's Paw (W. W. Jacobs)",
            },
            {
                file = "midnight-readings/03-the-statement-of-randolph-carter-h-p-lov.mp3",
                seconds = 975,
                title = "The Statement of Randolph Carter (H. P. Lovecraft)",
            },
            {
                file = "midnight-readings/04-an-occurrence-at-owl-creek-bridge-ambros.mp3",
                seconds = 1536,
                title = "An Occurrence at Owl Creek Bridge (Ambrose Bierce)",
            },
        },
    },
}
