# dps_spawn

The first two screens a player sees: which character, and where do you want to start?

**This resource was called `dps_welcome` until v0.4.0.** It is our port of `qbx_spawn`, and DPS
ports keep the original's name with the `dps_` prefix. If you are updating: rename the folder
to `dps_spawn` and change `ensure dps_welcome` to `ensure dps_spawn` in `server.cfg`.

For Qbox servers on FiveM for GTAV Enhanced.

## Credit

This is a port of [qbx_spawn](https://github.com/Qbox-project/qbx_spawn) by the Qbox Project
(version 0.1.1). Their spawn logic is the base of this resource, and it is licensed GPL-3.0, as
this resource is.

The loading screen is a port of `bd_loadingscreen` by BebikDEV (GPL-3.0).

Loading screen video: ["FiveM Loadingscreen #16"](https://www.youtube.com/watch?v=zdLtv4EVWJc) by
Warraa_. Free to use with credit. The video file is not in this repository. See "The loading
video" below.

Loading screen music, on the DPS server. None of these files is in this repository.

- "Athena", "Iridium" and "White Tiger" by Karl Casey @ White Bat Audio, from the mix
  ["80's Synthwave Playlist - Neon Skylines"](https://www.youtube.com/watch?v=YrRhEWiHBjU). Free
  to use with credit.
- ["Aggressive Computer Gaming"](https://www.youtube.com/watch?v=wHa7dQWTvcQ) by Alex Productions,
  under the [Creative Commons Attribution 3.0](https://creativecommons.org/licenses/by/3.0/)
  licence. A fade in and a fade out were added.

## What it does

- **A character screen** in place of the plain menu box in `qbx_core`. A card for each
  character: a name at rest, and the rank, date of birth and job on the card you pull out. No
  money, no account number. The character stands on screen beside the list. `qbx_core` still
  lists, loads, creates and deletes the characters. See "Turn on the character screen".
- **A DPS screen** in place of the heist map. A list of cards on the left, the world on the right.
- **A camera over every spawn point.** Move down the list and the camera glides to the next place,
  so you see where you are going before you go.
- **Continue.** The top card is always where you left off.
- **A floor before you land (0.5.3).** A shell, a room or a map piece is only built once you are
  near it. So after the move you are held, frozen and still covered, until the game has
  something to stand on under your spot. If nothing comes in 15 seconds, you are sent to the
  first public place in the list. Nobody arrives before their room and falls.
- **Job spawns.** Police see their station, medics see their hospital. Nobody else sees those cards.
- **Homes.** Every home you own in `dps_housing` shows as a card, at its front door: houses,
  apartments and MLO homes. Log out inside a home and you wake up inside it. Without
  `dps_housing`, homes come from `qbx_properties`.
- **A welcome for new characters.** A slow flight in over the city, with the server's name, before
  the list opens.
- **A loading screen** in the same look, with the player's name, a progress block, news, server
  information, a staff list, links and music. Its settings are in `web/loading/config.js`.
- **An information screen (0.6.0).** No long dark screens that say nothing. While the game gets
  your characters, loads the one you picked, sets up a new one, or moves you to your spot, a
  quiet screen says so in one line ("Taking you to" and the place, "Loading your home"), with a
  moving bar. After 15 seconds it adds that it is still loading. It can be switched off with
  `infoScreen = false` in `config/client.lua`; the words are in `locales/en.json`. Not seen in
  game yet.
- **A clean start.** The game stays black from the first moment until the character screen is
  drawn, so nobody sees the stock start: the default character at the default spot. The stock
  auto spawn is kept off for that time. If the way to the character screen stops for 20 seconds,
  the black lets go, so nobody is left on a black screen. Needs the character screen turned on.

What they look like. The pictures are from the pages in a browser, not the game, so the game
world behind the lists is a plain backdrop and the people are made up.

| The character screen | The spawn screen |
|---|---|
| ![The character list, with one card pulled out](docs/character-screen.png) | ![The spawn list: continue, a job spawn, two public spawns and a home](docs/spawn-screen.png) |

The keys sit at the bottom of the screen:

![The keys on the character screen](docs/character-keys.png)

The loading screen, with no video file and nothing switched on in its settings:

![The loading screen](docs/loading-screen.png)

## The look

Both screens are drawn in version 2 of the
[DPS look](https://github.com/DPS-Enhanced/dps-enhanced/blob/main/docs/design-language.md), the
same as the [DPS HUD](https://github.com/DPS-Enhanced/dps_hud): short labels in a narrow slanted
face, blocks on haze with an orange edge and soft corners, the thing in focus lit cream.

- **The fonts ship inside the resource**, in `web/fonts`. Nothing in the look is loaded from the
  internet. Barlow Condensed is under the SIL Open Font License, and its licence is beside it.
- The progress bar on the loading screen is a block whose fill is the progress, with the step
  written inside it.
- Sizes follow the screen's height, so both screens scale as the HUD does.
- The colours are set in `web/style.css` and `web/loading/loading.css`. A loading screen runs
  before any resource has started, so it cannot take them from anywhere else.

## The loading video

The loading screen plays one video file behind everything: `loading.webm`, with the songs beside
it. They live in a pack of their own, `dps_loading_media` (0.7.0, not seen in game yet).

**Why a pack of its own.** The game packs a resource into one file. With an 88 MB video inside
`dps_spawn`, changing one line of its code made every player download 101 MB again. The media
pack only changes when the video or the music does.

**Make the pack on your server.** A folder `dps_loading_media` with your video and songs in it, and
this `fxmanifest.lua`:

```lua
fx_version 'cerulean'
game 'gta5'

files { '*.webm', '*.ogg', '*.mp3', '*.jpg', '*.png' }
```

Start it before this one: `ensure dps_loading_media`, then `ensure dps_spawn`. To keep the files in
`web/loading/` instead, set `mediaFrom: ''` in `web/loading/config.js`.

**The files are not in this repository.** A clip that is free to use is not always ours to
republish, so each server brings its own. Without them the screen shows its own dusk backdrop,
and nothing breaks. The game log says whether the video played: `[dps_spawn] loading video: ...`.

**To swap the video: replace that one file and keep its name.** Restart the server and players see
it the next time they join.

What the file should be:

| | |
|---|---|
| Format | `.webm`, VP9 |
| Sound | None. The video plays muted. Music is its own setting. |
| Loop | The last frame should match the first, so it does not jump when it starts again |
| Size | Every player downloads it on their first join. 1440p at 60 for under three minutes is about 100 MB. |

The background can also be pictures, or a YouTube video, set in `web/loading/config.js`. A
YouTube video is streamed from the internet each time and its owner can switch that off.

## Install

1. Put this folder in `resources/[dps]/`.
2. Do not run `qbx_spawn` as well. This resource answers to its name, so `qbx_core` needs no change.
3. `ensure dps_spawn` in `server.cfg`, after your loading media pack if you use one (see above).

Needs `ox_lib`, `oxmysql`, `qbx_core` and `dps_lib`.

When the server starts, look for this line in the console:

```
[dps_spawn] v0.5.3 ready, answering as qbx_spawn (started)
[dps_spawn] character screen: on (qbx_core useExternalCharacters = true)
```

If it is red instead, `qbx_core` cannot find the spawn screen. Check that `qbx_spawn` is not also
in your resources folder.

## Turn on the character screen

One setting, in `qbx_core/config/client.lua`:

```lua
characters = {
    useExternalCharacters = true,
```

That tells `qbx_core` not to draw its own menu. This resource then draws the screen and asks
`qbx_core` to do the work. Set it back to `false` and `qbx_core` draws its own menu again. The
two never run together.

The other settings in that block still apply: the rooms the character stands in (`locations`),
whether players can delete a character (`enableDeleteButton`), the date limits and the list of
nationalities.

Each card carries a photo of the character's face. The game makes it, the same way it makes the
pictures in its own contact lists, and nothing is uploaded. The photo is taken only once the face
and the clothes have finished loading, which on a first join can take a few seconds. The screen
then looks at it. A blank or missing photo is taken again, 3 times at most. The last good photo is
kept on the player's own PC and is used when no new one is good, so it can be one outfit behind.
With none saved, the card shows a plain head and shoulders. Deleting a character deletes its photo.

A character never shows another one's face (0.6.2, not seen in game yet). Every photo keeps its own
place in the game until all are taken, a photo that matches another character's is taken again, and
a character with no saved look gets the plain head, not the face of the body that stands in.

The stock `spawnmanager` can still be starting a player when the character screen opens, and it
then puts its own ped on over the first character. The ped is checked before and after each photo,
and the character is put back on when it is not theirs (0.7.2, not seen in game yet).

If the clothes cannot be put on, a ped with a face of its own still gets its photo, and the server
log says what went wrong (0.7.1). Only the two online bodies go without, because their face is part
of the saved look.

If a character's ped does not load within 10 seconds, a plain body stands in for it and the screen
opens as usual. The saved look is not touched.

On a test server (`setr dps:log 1`) the console says how many photos were made, for example
`[dps_spawn] character photos for player 1: 1 of 1`, and which one failed and why.

The clothes on the character come from `dps_appearance` or `illenium-appearance`, if one is running.

## Change it

Everything is in `config/client.lua`.

| Setting | What it changes |
|---|---|
| `serverName` | The name at the top of the screen and in the welcome |
| `infoScreen` | `true` shows the information screen in place of a plain dark screen. `false` leaves the dark screen. |
| `welcome` | Turn the new-character flight on or off, and where it starts. `lookAt` is the point the camera faces at the start, `vec3(-75.0, -820.0, 300.0)`. `flightMs` is how long the flight down to the first spawn point takes, `9000`. |
| `camera` | How far back and how high the camera sits, and how fast it glides. `fov` is the camera's field of view, `50.0`. `cutDistance` is `900` metres: to a spawn point further away than that, the screen fades and cuts, with no glide. |
| `spawns` | The spawn points |

### Add a spawn point

Stand where players should appear, face the way they should face, and note your position
(`/coords` in most admin menus). Then add a block to `spawns`:

```lua
{
    label = 'Del Perro Pier',
    detail = 'West side',
    coords = vec4(-1650.0, -1000.0, 13.0, 50.0),
},
```

### Make it a job spawn

Add `jobs`. Only players with that job see the card.

```lua
jobs = 'police',                       -- one job
jobs = { 'police', 'sheriff' },        -- any of these
jobs = { police = 2 },                 -- police at grade 2 or higher
onDuty = true,                         -- and only while on duty
```

### Change the colours

The colours are set in `web/style.css`, and in `web/loading/loading.css` for the loading screen.
The theme in `dps_lib` is not applied to these screens yet.

## How to use it in game

The character screen:

- **Up / Down** (or W / S): look at the next character.
- **Enter**: play that character. On an empty slot, create one.
- **Delete**: delete that character. It asks first.
- **Mouse**: click a card to look, click it again to play.

The spawn screen:

- **Up / Down** (or W / S): look at the next spawn point.
- **Enter**: start there.
- **Mouse**: click a card to look, click it again to start.

The loading screen, when music is set:

- **Space**: pause or play the music.
- **Left / Right**: the song before or the next song.
- **Up / Down**: volume.
