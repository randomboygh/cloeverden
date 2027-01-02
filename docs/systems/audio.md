# Sound and music

Status: ACTIVE. A Russian copy: [audio_RU.md](audio_RU.md).

**Purpose.** Buses and volumes from the settings, the player's ear (it turns with the camera), one-off sounds
from a place or from the interface, loops (wind, rain) and sounds from places (fire, a river), the beasts'
voices, steps, quiet music from notes.

**Files**
- `src/client/audio/sound.gd` (its first part `sound_base.gd`: the records, one-off sounds and the buttons' clicks, all the main
  menu's own scene has; the buses and their volumes: `volumes.gd`) — `play(id, pos)` (`pos` = INF — from nowhere), `play_later`, `stop(id)` (the
  voices of the world playing it: a blow held on struck cuts its rising `blow_charge`), `loop`
  (everywhere), `spot` (from a place), `work`, `resolve(id)`, `far(id, pos, reach)` (a sound heard beyond `HEAR_RANGE`, a
  bell: from `FAR_SPOT` units towards it, fading to nothing at `reach`); the world around the player is looked over once
  per `Sound.TICK` (0.25 s), not every frame; several voices per world (`VOICES`), a repeat within `MIN_GAP`
  is not doubled; `play` can pick a variant and a second to start at; `duck(depth, seconds)` holds the
  weather's loops (`DUCKED`: rain, hail, wind, blizzard) down while a peal of thunder roars.
- `src/client/audio/nature.gd` — weather, water, a spring's gurgle from its pool (`spring`, from `SpringEffects.near`, none frozen over), the rustle of a whirl of wind (`whirl`, from `WhirlAir.near`), a campfire, birds by day, an owl at night, crickets (a barely heard far chorus loop and now and then one or two near ones, each with its own place, pitch and pace, short songs and long rests, hushed when the player comes close); duller
  under a roof. A ground blizzard hisses with the blizzard's loop, quietly (`BLOWN_HISS`). Thunder (`thunder(strength, struck)`): late and quieter as the flash is far; with the bolt on
  the screen at once, at full loudness, from the peal's peak (`ThunderShape.peak`); either way it ducks the rain. A felt peal also shakes the camera (`Nature._quake`, `CameraRig.shake`, 1 to 2.5 low-res px over 0.9 s by how near it is; the setting «Screen shake» turns it off).
  A meteorite's booms (`meteor_boom` far off, `meteor_strike` near by, played by `MeteorView`, [phenomena.md](phenomena.md)) are built from
  how loud each band of a recorded salute among hills is from moment to moment (`tools/sound/blast_bands.py` → `blast_bands.gd`).
- The steps, the splashes, the strokes and the work (`chop`, `hit_stone`, `dig`) are built from free recordings measured by
  `tools/sound/step_sounds.py` → `step_sounds.gd`: how loud each narrow band is every 4 ms. `make_sounds.gd` `_heard_step`
  builds one again out of noise, `step_tame` (1.0, the user's pick 2027-01-02: 0.5 was still too real) makes it simpler and
  softer than the recording, `_as_step` brings all to one loudness. A stroke is mostly a soft swell with a little real
  lapping in it. The river, the fire, the rustle of leaves and the cracking ice are built the same way (`_water`, `_fire`, `_rustle`, `_ice_crack`). Six variants a surface; `play` never repeats the variant heard last of three and more.
- `src/client/audio/steps.gd` — steps by what the feet stand on (the material's `step`; under the open sky `step_snow` in deep snow, `step_leaves` where fallen leaves are drawn, `RoofMap.leafy` and `Sky.litter`, and `step_mud` on bare earth, `step_dirt`, in rain and while puddles stand), softer at a slower pace (`CREEP`), a splash, strokes, a jump; on skates on ice a blade's push (`skate`, bundle `tools/skates`) every `SKATE_STRIDE` while the stick pushes, quiet when coasting.
- `src/client/audio/voices.gd` — the beasts' voices (`calls`) and fright (`alarm`). A species with frames of its cry
  (`call`: a rooster, a sheep, a cow, a wolf) is seen crying (`Creatures.cry`) for as long as the voice lasts (`Sound.lasts`), and
  so calls on the screen only as it stands in peace (not in a state of `BUSY`). A songbird (`sings`) calls `DAWN_SONG` 5 times as often as the day breaks. One that `crows` (a rooster)
  says its `calls` as an event: about every `CRY_EVERY` 150 s by day, every `DAWN_EVERY` 20 s at
  daybreak, standing, heard from `FAR_REACH` with no mark at the screen's edge; however many of them, no two within
  `CRY_GAP` 40 s (`DAWN_GAP` 4 s at daybreak). The others call as often as any beast; the voices of a yard's beasts that
  graze (a bleat, a moo) come no nearer one another than `BLEAT_GAP` 30 s, each kind's by itself.
- Milking is heard in the bucket: two jets a jug (`milk_jet`) spread over the time it takes (`Controls._did`).
- A gesture with a `sound` (the whistle that calls one's animals, `Gestures.LIST`) is heard as it begins: one's own at once,
  the others' from their `people` record (`Sound.gesture`); a bird call sounds as the item in the hand does.
- A flock on the wing (a species with `aloft`) is heard from `FLOCK_REACH` 60 units, before it is seen, by day and by night, on the bus
  Nature: each of its birds says something, a few calls long, about once in `FLOCK_CALLS` seconds, no two begin within `GAP`, so a longer wedge is livelier.
  The voices of the geese, the cranes and the swans are built from calls of real birds, measured in free recordings by
  `tools/sound/bird_voices.py` (every 5 ms the pitch, how loud each harmonic is and the breath between them →
  `bird_voices.gd`): `make_sounds.gd` `_call` builds one call again, higher or lower, longer or shorter, and `_goose`,
  `_crane`, `_swan` put a few of them together, two birds answering one another. The bird call is the goose's honk out of a wooden pipe.
- The other animals' voices are built the same way from `tools/sound/animal_voices.py` → `animal_voices.gd`: `make_sounds.gd` `_said`
  builds one measured call again, `_row` puts calls in a row. The variable `tame` (0.5, the user's pick) keeps them a little softer than
  the recordings: less breath and sharpness, a smoother pitch; 0 is as real as measured. An animal with no free recording borrows a
  near one's, higher or lower: the fox, the deer and the squirrel a dog's bark, the wolf's growl a dog's, the horse a foal's
  neigh, the donkey's foal a grown one's bray, the snorts and the hedgehog a pig's breath, the rabbit a pig's squeal.
  The flocks are as `tame` as the rest. A throat that rolls (the raven, the heron) beats unevenly (`_rolled`): an even tremble
  sounds like a machine. The ostrich is a bull's bellow with only its deep tones left, the grouse a hen's clucks and a breath.
- How loud a voice is: equal peaks are not equally loud, so `Synth.heard` measures the loudest fifth of a second as the ear
  hears it, and `_level` brings the variants of one voice within `UNEVEN` dB. With the sound's `volume` a big beast's call is
  about -22 dB, a middle one's -23, a small or a young one's -25 to -27, a snort -28, a rustle -33; those heard from afar
  (a rooster, a howl, cranes) -17 to -19. A new voice's `volume` is set to fit these.
- `src/client/audio/music_moments.gd` — the moments the music watches for (the first part of `music.gd`): an
  evening by a campfire (8 s by a lit fire at night), a clear night under the stars (a minute standing still), the
  northern lights (15 s of them at night), a rainbow, the first snow of a winter, the sky clearing after a storm, rain
  heard from indoors (30 s, not in a cave), a cave, coming home (own land after 10 minutes away), the first morning of a
  season, a summit (20 s still, the land round 4 cells lower), a boat (30 s afloat), fishing (20 s of a line in the
  water), friends near (another player within 8 units for a minute), falling asleep; dawn, sunset, a new kind of land;
  skating (15 s), swimming (20 s), a long way on foot (3 minutes), a beach (30 s still), a wood (90 s on foot in a
  biome of tree chance 0.1 and more), work (40 s of the build or the farming mode working by itself); the menu, and
  rarely by itself. Each theme's `tier` (music.yaml) is the setting «Как часто» from which its moment plays: «редко»
  only the big ones (sleep, fire, the first snow, a season, a summit, home, the northern lights), «иногда» (the
  default) also the stars, a cave, a boat, after a storm, dawn, sunset, a new place, a rainbow, rain indoors, friends,
  fishing, «часто» everything; its `rest` is the minutes before it comes again, times `RESTS` by the setting (×1.5,
  ×1, ×0.7); any two pieces at least `QUIET` apart; only music by itself waits for the gap of «Как часто».
- `src/client/audio/music.gd` — plays the pieces. A piece swells in over `FADE_IN`; when its moment ends (`_lasts`:
  away from the fire, out of the cave, off the boat, awake, out of the water) or the player is hurt, `let_go` drops the
  notes still to come and glides the held tone out. The piece by a fire is seeded by the fire's place and the day, so
  all who sit there hear the same one. The instruments' notes (pipe, gusli, drum) are played as their items say
  (`instrument.octave`, `instrument.hold`: the pipe's held note is cut at its length), `Score.STAND_INS` when their bundle is off;
  a voice whose note is over is the first taken for a new one.
- `src/client/audio/music_score.gd` — composes a piece from a theme (kind `music`): a random key and pace, one of the
  theme's motifs and its meter (4/4, a 3/4 waltz, a rocking 6/8) and mode, phrases taking turns between the motif
  (varied when it comes back) and answers made up from the scale, a bass and a held tone a bar; a phrase may be
  strummed (the gusli's chords on the meter's beats, an oom-pah-pah in 3/4) or broken into a kalimba's run, sung by a
  second voice a third below; a drum may keep the beat (its own pitch, a little roll into a phrase), the middle may
  move to another key and come home; now and then a sung chord or a high note, an echo. These came from the video
  scores of 2026-12-18 (`tools/promo/weekly/*.score.yaml`), whose tunes are motifs of the themes.
  `tools/music_preview.gd` writes pieces into WAV files to hear the themes without the game (voices taken as the
  game takes them).
- `src/client/audio/cave_echo.gd` — in which bus the sounds of the world echo while the player is in a cave («Echo in caves» below).
- `default_bus_layout.tres` — the buses and the echoes' effects; `tools/make_sounds.gd` + `tools/sound/synth.gd` — the synthesis of
  all `.wav`; `tools/web_patch.py` — the patch of the web build for sound.

**Data.** The kind `sounds` (`variants`, `volume`, `loop`), the files in the bundle's `sounds/`: `<name>.wav`
or `<name>_N.wav` per variant. The code asks for a sound by a bare name (`play("chop")`): `Sound.resolve` takes
the record of the last loaded mod with this name, none — silence. A sound lives at its owner (`chop` — at
wood, `swish` — at a sword, `bird` — at a sparrow); the game's own sounds are the mod `content/sounds/`
(bundles nature, player, ui), the notes and the themes (kind `music`, `data/music.yaml`) — `content/music/`; a material's `step` and `hit`, a creature's
`calls` and `alarm` say who sounds. A reference to a sound does not link bundles.

- `Volumes.hush(level)` turns the buses Sounds and Music down (a death, `DeathFx`) in steps of `HUSH_STEP_DB`;
  UI, which is under Sounds, is lifted by as much, so the interface's own sounds stay as loud. A death's
  sounds (`death`, `death_<look>`, bundle `sounds/player`) are the interface's. So is a tool breaking in the hand (`tool_break`, the server's
  «[broke]» line, `Character.say`), heard with the buzz.
- `Volumes.daze(power)` dulls Nature and Music after a heavy blow taken, up to `DAZE_DB`, back by itself (`HurtFx` steps it).

**Rules**
- Nothing sounds before the first tap or key (`Sound.unlocked`, the browser's autoplay rule); the files load
  a few per frame after that (the journal tells how many, in how long, the slowest; a sound loaded only when
  first played, 20 ms or longer, is told apart).
- The sound's frame is timed by part for the perf panel's freezes and the benchmark (`Sound._part`: «sound
  loads», «music», «steps», «animal voices», «nature sounds», «sound» for the loops and the rest); a buzz that
  took 20 ms or more to ask the device for, longer than any before, is told in the journal (`Vibration._timed`).
  A benchmark case timed each sound's load and first play and a few weak buzzes on the device (the Huawei's
  «sound 205 ms» on arriving at a new place, 2026-12-11): a load 2 ms, a first play 0.02 ms, a buzz 4.4 ms, nothing
  near the stall, so it was dropped from the benchmark (2026-12-13); a freeze that names a sound part again points
  at that part.
- The web export plays samples (no AudioStreamGenerator), so music is notes (8 voices and one held tone);
  every playing sample gives garbage to the page, keep the loops few.

**Echo in caves** (the user's pick 2026-12-29: repeats and a rumble). While the first roof over the player is natural
ground, the one-off sounds from places (steps, blows, voices of beasts) and the players' instruments go through the bus
`Grotto` or, where the walls are `CaveEcho.HALL_FROM` cells off or more on the average of eight ways, `Hall` (both under
Sounds; `Sound.echo_bus`). The loops (fire, water), the music and the interface do not echo: a steady sound only gets
muddy. A voice under way keeps its bus, so an echo rings out after its cave is left. A beast's voice leaves the bus
Nature so, and takes the music's hold on it along (`Volumes.nature_duck`).
- Each bus has an `AudioEffectDelay` (its feedback only: repeats, each duller) and an `AudioEffectReverb` after it. A
  browser plays samples past the engine's effects, so `tools/web_patch.py` hands the numbers of
  `default_bus_layout.tres` to the page, where `tools/web_echo.js` makes the same echo of a delay, a filter and a
  convolver when the first sound goes through the bus; within about 1 dB of the engine's in the first second. It knows these two
  effects and, of the delay, the feedback only. A misspelt property in the `.tres` is ignored in silence (`feedback_active`,
  not `feedback/active`): the test looks at the effects as loaded. The engine writes the file anew on an import and leaves out
  the values that are its own defaults: `web_patch.py` knows them (`DEFAULTS`; look again on an engine upgrade).
- The price with four sounds at once, of one core of a desktop: 0.6 % in the browser (on the browser's sound thread, not
  the game's), 0.5 % in the engine; a convolver of two channels and two seconds cost 2.5 %.

**In the background.** `src/client/away.gd` mutes the Master bus while the game is in the background (a
hidden browser tab: the page's `visibilitychange`; Android: `APPLICATION_PAUSED`/`RESUMED`; a PC window that
lost focus) and opens the pause menu over a game on this device, which stops and saves it (unless «Pause when the
game loses focus» in «Settings → Game» is off, `pause_away`, or the benchmark runs: under the menu it stood, its
shaders' warm-up waiting for the game's frames, 2026-12-16; it leaves the time away out of its cases itself,
`Away.time_away`); a server game only goes quiet. The browser plays its samples by itself, without the engine's frames, so without the mute the
loops went on sounding from a hidden tab. A canvas blur in the browser (the address bar, the keyboard's input)
is no leaving. Both ways it tells the chunk streamer (`forget_gap`) that the time since its last
frame was spent away: the first frame back would otherwise build the world over all of it (the loading
budget stretches up to `LOAD_MAX_US`, a second), and an Android app stayed black that long.

**Pitfalls**
- The interface's voices (`UI_VOICES`) are created at once in `Sound._init`, the world's voices — in `build`
  with the world: on PC sound is on from the start, and a click of a main-menu button before the world took a
  voice from an empty list — a release build crashed from it (in debug it is only a SCRIPT ERROR). A script
  error that is harmless in the editor can crash the game in a release export: check the PC build with sound
  (on Linux with no sound card the driver is Dummy, and `Sound.mute` silences everything — PulseAudio with
  `module-null-sink` is needed).
- The buses are only in `default_bus_layout.tres`: the web build copies them at start, a bus from
  `AudioServer.add_bus` later is mute in a browser. An effect on any other bus is not heard there either.
- The engine's web player loops a sound by starting it again at its end, late; `tools/web_patch.py` makes the
  source node looped and stops the engine copying the whole sample at every start. On an engine upgrade
  re-check the patch.
- Every write of `volume_db` or `pitch_scale` of a sounding player in a browser passes the page the voice's
  name and arrays of volumes — garbage for the collector; so `_fade` writes a loop's volume only when it
  changes by more than `VOLUME_STEP_DB`. `tools/web_patch.py` also writes the engine's time without BigInt
  and finds the names of voices and of the browser's functions among those read earlier, making no new
  strings.
- The engine's own mix is silence in a browser (the page plays the samples itself), yet it is sent to the page's
  worklet all the same: every 128 frames of sound, some 300 messages a second, until `tools/web_patch.py` had it sent
  half a buffer at a time (36 a second, 2026-12-23). A sound that needs the mix (a generator's) still comes through it.


## Players' instruments (decision 210)

- The bundle `content/tools/instruments/` (a pipe, a frame drum, gusli, a flute, a kalimba, a lyre, bells): an item with `instrument.sound` is an instrument
  (`Tools.use_of` "play"); held, the action button says «Играть» and opens the music window (`MusicWindow`,
  [ui/hud.md](ui/hud.md)), or «Подыграть» when someone within `Music.JOIN_REACH` plays a melody (`Instruments.lead_near`).
- The rule is the server's `src/shared/game/people/music.gd` (a module of the session, `Session.music`): live keys held and
  let go (`PLAY_NOTE` [semitone above C4, on]: within the item's `instrument.lowest`..`instrument.highest`, at most C3..C7
  `Melody.LOWEST_SEMI`..`HIGHEST_SEMI`; at most `NOTES_A_SECOND` struck a second and `MOST_KEYS` held; none while
  playing along with another's melody; put away or joining, the instrument lets them go), a melody of the player's from a step (`PLAY_MELODY`
  [slot, step]: a paused one goes on), joining one (`PLAY_JOIN`: from where it is, on the joiner's instrument's track
  when the melody has one, else the tune), `PLAY_STOP`, and the player's melodies, up to `Melody.MOST_MELODIES`
  (`MELODY_SAVE` into a place or past the last as a new one, `MELODY_DELETE`, `Melody.clean`; `Character.melodies`, kept
  in the player's record by a server and by single player alike, `Music.to_saved` and `from_saved`; a new character
  gets the bundles' `melodies` records, `Music.presets`, once: `melodies_given`; an old save's empty slots are
  dropped). `PlayerLink._music_events` tells every player the
  melodies within `Music.HEARD` cells (`MUSIC` with the seconds since it began and whose melody it plays along with,
  `MUSIC_STOP`; also the server's second it began at, `since`), live keys held and let
  go as `MUSIC_NOTE` [id, item, semitone, on] (the player's own sound at once on their device). One who plays in the dark
  unseen is heard all the same, but under a made-up number and from about there: `MUSIC_AT` [number, place] by steps of
  3 units (`PlayerLink._place_heard`, `Instruments.take_place`; [network/server.md](network/server.md) «Strangers in the dark»).
- In time on every device: the client reads the server's clock (`src/client/net/server_time.gd`, `Instruments.clock`:
  a `TIME` request every 1 s for the first 4 answers, then every 10 s; of the last 8 the quickest gives the offset,
  half its way there, half back) and starts a melody at `since` on its own clock, so every listener, and a player
  joined to a melody, are at the same step whatever the network's delay; a melody heard before the clock is known
  starts by the message's seconds and is put right once it is (`_retime`, never back a step); more than
  `Instruments.MOST_SKEW` (2 s) apart, the message's seconds win. `Instruments` keeps real time (`ServerTime.now`), not
  the frames' sum, so a game paused (its menu, the app in the background) or a slow frame does not shift a melody:
  the notes missed (`LATE`, 0.25 s) are left out. Single player's server is in the same process: `since` as it is.
  Left: a note sounds at the frame it is due (±1 frame) and after the device's audio buffer; live keys come as the
  network brings them.
- A melody's note is [step, row, length, sign, loudness]: a row of a white key from C4 (`Melody.semi_of`), C3..C7
  (`LOWEST_ROW`..`HIGHEST_ROW`), a sharp or a flat of it (user 2026-12-15: a black key is a white row's sign, drawn on
  the note's head in the editor) and a level of `Melody.LOUD` (ppp..fff, `MF` when not given); the last two are left
  out while plain (`Melody.make`), so old saves and the presets' text keep their [step, row, length]. A melody is up
  to `MOST_STEPS` (1024) steps, `MOST_NOTES` a track, `MOST_MELODY_NOTES` in all (under the server socket's inbound
  buffer); a player keeps `MOST_KEPT_NOTES` in all their melodies (`Music.save` refuses more, the window says so).
  Shared between players (copied, shared, pasted) it is ABC notation, standard 2.1 (`src/shared/game/people/melody_abc.gd`, user
  2026-12-15): `MelodyAbc.write` gives X, T (the name), M:4/4, L:1/8 (a step an eighth), Q:1/4= the pace, the voices
  named in the head (a voice a track: `main`, `pipe`, `gusli`, `drum` with `clef=perc`, `flute`, `kalimba`, `lyre`, `bells`; overlapping notes, or notes of
  another loudness, in more voices, `main2` …), K:C, then each voice's bars after `[V:id]`, so the text still reads
  with its line ends lost (a phone's paste field drops them); a sign where the bar does not give it yet, `!p!`, `!f!`
  where the loudness changes. `MelodyAbc.read` takes the first tune of any ABC text, `TEXT_MOST` 65536 letters of it at most (a message round it, lines run
  together) and plays all of it (user 2026-12-15, the test piece `tests/unit/sound/carol_of_the_bells.abc`): fields, inline
  fields, voices (named as a track → that track, a percussion one → the drum, others → the tune, a note two voices
  play in unison kept once), the key's and the bar's accidentals (kept as the sharps and flats written), lengths,
  chords (each note its own length, the chord as long as its first), rests, ties, broken rhythm, tuplets, repeats with
  endings, the jumps (a «to coda» in words or `!dacoda!`/`!coda!` taken the repeat's last time, `!D.C.!`/`!D.S.!` and
  their words al Fine or al Coda, once), dynamics, fermatas (`H`, `!fermata!`: every voice waits, `FERMATA` times as
  long); lyrics, annotations, spacers and stray marks are passed over. It picks the step (an eighth, a sixteenth or a
  quarter) the notes fit best at a pace the editor keeps, moves the tune by octaves into range, and tells what did not
  fit: moved, notes dropped (out of range, doubled), the length cut at `MOST_STEPS`, rhythm rounded. The game's own
  music is not exported (user 2026-12-15: its themes are composed anew each time).
- The client's `src/client/audio/instruments.gd` (`Main.instruments`) plays the notes (a track's notes indexed by
  their step once a melody starts, so a long one costs a lookup a step): the item's sample at the
  note's pitch (`Melody.semi`), its loudness times the sample's volume (`instrument.octave`, `instrument.bend`, `instrument.high` for a drum's rim), 3D from the musician, on the Sounds bus;
  a `instrument.hold` note (the pipe, the flute) is cut at 92% of its length with an 80 ms fade, the others ring out. While any is
  heard the game's own music keeps quiet (`Music.think` lets go). The editor's ▶ and the grid's cells held play only
  here. The main menu's music editor has an `Instruments` of its own, `flat`: with no world and no ear its notes come
  from no place (`AudioStreamPlayer`), a melody as a band plays it (`listen_band`). A live key sounds while held (`hold`, `release`: an 80 ms fade; at most `MOST_HOLD` seconds when a let-go is lost).
- The figure plays its item's `instrument.anim` (player.yaml `play_pipe`, `play_drum`, `play_gusli`, `play_flute`…, drawn by `tools/art/player/player_moves_art.gd`) as a gesture
  while standing (`Gestures.of` knows the `play_` names); the instrument is drawn in the frame, not held.
- Those near may dance to it, each in time with the melody: [body.md](character/body.md) «Dances».
- Little notes rise over a musician, seen by everyone near (`player.gd` `tunes`, `tune_up`, `_show_tunes`): one at each
  note heard (`Instruments._rise`, not for the editor's own notes), at most one each `TUNE_GAP` (0.25 s), and one each
  `TUNE_EVERY` (0.6 s) while the figure holds a `play_` pose and none came (sound not yet unlocked). A ♪ or ♫ in turn,
  in three inks, sways up over `TUNE_TIME` (1.8 s) and fades; a pool of 4 sprites a figure, the 6 pictures made once.
  Over another player they start over the name (`Player.tune_high`, set by Others). Shot `music-notes`.
- By a burning fire with music within `Music.FIRE_NEAR` (8 cells) of it, stamina comes back at rest
  `Music.FIRE_REST` (×1.5) faster (`Character.music_rest`).
- Tunes from the sea: a third of the message bottles (`resources/bottle`, `opens.other_chance`) hold a sheet of notes
  (`resources:sea_tune`) instead of the traveller's note. It comes with a number as its slot's text
  (`Treasure.open`), from which `src/shared/game/people/sea_tune.gd` composes the same melody on the server and on every
  client (`Treasure.tune_of`, named one of the sheet's `tune_titles` by the number): the game's music's ways
  (`music_score.gd`) with a motif of its own, a random key, mode (major, minor, dorian, the two pentatonics), meter
  (4/4, 3/4, 6/8) and pace, 8–16 bars, the tune plus the gusli's chords (strummed or broken), the pipe's held tones and
  second voice and, in about half, the drum, so players can play it together. Read in the bag it opens
  `src/client/ui/things/tune_window.gd` (Hud.open_note): its name, length and instruments, the tune drawn on a staff, ▶
  (`Instruments.listen_band`: each track on its instrument, only here) and «Сохранить в мои мелодии» (`MELODY_SAVE`
  past the last; «Уже в моих мелодиях» once the same name and notes are there). The sheet stays: it can be given on.
  A change of `sea_tune.gd` changes the tunes of sheets already found (the melodies saved stay). Hear tunes with
  `tools/music_preview.gd -- --tune <number> <out.wav>`; shots `bottle-tune`, `bottle-tune-kept`.
- The flute, the kalimba, the lyre and the bells play the notes of the game's own music (`music:note_flute`, `note_kalimba`,
  `note_pluck`, `note_bell`); with the mod "Music" off the gusli's stands in (`Score.STAND_INS`).
- A note is several files an octave apart (`variants` and `pitches` of its sound's record: semitones over the note it is
  named for): `Score.pick` takes the nearest, for the players' instruments and the game's music alike, so none is played
  more than half an octave off within its range (a note stretched far sounds like a toy). The drums' files are alike and
  go by chance.
- The samples are made by `tools/make_sounds.gd` `_instrument` from numbers measured in free recordings
  (`tools/sound/instrument_notes.py` writes `instrument_notes.gd`: each partial's loudness in time and the noise between
  them; no recording is in the repo) (`pipe_note` named for C5, `gusli_note` for C4, `drum_boom`,
  `drum_tap`; `ivory_note` for C5, the soft breathy voice of the ivory flute, `content/tools/ivory/`, an `instrument` that plays
  the pipe's part); the previews and the presets' source are in the library's `cloeverden-builds/sound/instruments/`.
- The ball (`ball_kick`, three variants, louder the faster it goes: `BallView`) and the tall clock's stroke (`clock_strike`, `GardenDecor`) are
  made there too.

**Tests.** `tests/unit/sound/sound_test.gd`, `music_test.gd` (instruments), `security_test.gd` (`_test_requests_music`), `save_test.gd` (`_run_away`), `tools/validate.gd` (every sound has files for all variants).

**In more detail.** The READMEs of the mods `content/sounds/` and `content/music/`, decisions 89 and 143 in
`plan/decisions.md`.

- Music ducks nature: while a piece plays, the Nature bus is held `MUSIC_DUCK_DB` (-10 dB) down (1.5 s in, 3 s out, `Volumes`, `src/client/common/volumes.gd`); steps, voices of the player and the UI are untouched.
