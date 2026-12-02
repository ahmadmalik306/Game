# Frontier Beylik: game concept

*Working title. Pick a final name before making the Steam page.*

## Pitch

A 3D action-strategy game with a high-angle third-person camera, about the rise of the Ottoman beylik, from
Ertuğrul's arrival on the Seljuk–Byzantine frontier (c. 1230s) to Osman's
victory at Bapheus (1302), with a later expansion through the capture of Bursa
(1326). You ride as a Turkmen horse archer, defend your tribe's camp in
real time, and between battles grow a nomad camp into a small principality.

## Why this works on Steam

- **Clear niche with a known audience.** Interest in this period is large in
  Turkey, Central Asia, Pakistan, the Gulf and the wider Muslim world, and
  very few games cover it. Mount & Blade mods about this era are popular,
  which shows demand.
- **Proven genre.** "Defend the base, upgrade between waves" (the core of
  games like Kingdom, Thronefall and Bad North) sells well and is scoped
  right for one developer.
- **Cheap to localise.** Text is short story cards and UI. Ship English and
  Turkish at launch; add Urdu, Arabic, Azerbaijani and Russian later.
- **Price point.** $9.99–$14.99 for 4–8 hours of campaign plus an endless mode.

## Core loop

1. **Story card.** A short, historically grounded scene sets up the chapter.
2. **Battle.** Ride around the camp, shoot with the bow, slash with the sword.
   Enemies come from the hills and target the tents, the hero, or your Alps.
3. **Camp.** Spend the silver you took: recruit Alps (AI warriors), improve
   the bow, horse and palisade, mend the tents.
4. Next chapter. Ertuğrul's chapters end with his death (c. 1280), and the
   player continues as Osman.

## Scope for the full game (solo dev, roughly 9–15 months)

| Area | Prototype (this PR) | Full game |
|---|---|---|
| Chapters | 6, one battle each | 3 acts, ~20 battles, branching map between battles |
| Units | 4 enemy types, 1 ally type | ~12 enemy types, 4–5 ally types (archers, cavalry, dervish healers) |
| Camp | Upgrade menu; the palisade appears in 3D | Placeable buildings (yurts, pens, palisade, smithy) on the battlefield |
| Hero | Bow + sword | Skill tree, horses with stats, gear |
| Art | Low-poly placeholder models built from primitives in code | Stylised low-poly 3D models (made in Blender, or bought packs with a commercial licence) with proper animation |
| Audio | None | Original score using period instruments (kopuz, ney, davul) |
| Modes | Campaign | Campaign + endless survival + Steam achievements |

## Engine: Godot 4 (3D)

Why 3D works here: it looks better in Steam screenshots and trailers, and horse riding reads well in 3D. To keep it shippable for one person, the art style is stylised low-poly (simple shapes, flat colours) rather than realistic. Realistic characters and animation are the most expensive part of game development.


- Free and open source (MIT). No royalties or revenue share, which matters for
  a commercial Steam release.
- Exports to Windows, macOS and Linux. Steam Deck runs the Linux build.
- Steam integration (achievements, cloud saves) through the free
  [GodotSteam](https://godotsteam.com) plugin.

## History and IP: what we can and can't use

Ertuğrul, Osman, Orhan, the Kayı tribe, Söğüt, the tekfurs, Bapheus (1302) and
Bursa (1326) are real history and free for anyone to use.

The TV series *Diriliş: Ertuğrul* and *Kuruluş: Osman* are copyrighted works.
The game must **not** use their invented characters (for example the series'
companions and villains), actors' faces, dialogue, music, logos, titles,
costume designs or the series' visual look. Valve removes games that infringe,
and the rights holder could file a DMCA claim. Everything in this repository is
original: the 3D models are built from primitives in code, the text is written from the historical
record, and there is no third-party audio.

Rules going forward:

- Name only historical people, or invent new characters ourselves.
- Mark legendary material as tradition (the sources for Ertuğrul's life are
  thin and mostly written a century or more later).
- Use only original assets, or assets with a licence that allows commercial
  use (CC0, or bought with a commercial licence). Keep a `CREDITS.md`.

## Road to Steam

1. Finish a vertical slice (one act, final-quality art for it).
2. Pay the Steam Direct fee ($100 per game, recoupable after $1,000 revenue),
   set up the Steamworks account and tax info.
3. Put up the "Coming Soon" store page early to collect wishlists. Needs a
   capsule image, screenshots and a short trailer.
4. Demo for a Steam Next Fest.
5. Release, then patch based on reviews.
