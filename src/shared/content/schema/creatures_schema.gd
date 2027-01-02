extends RefCounted
## The fields of `creatures` records (content_schema.gd).
const FIELDS := {
	"mass": {"type": "float", "min": 0.01},
	"diet": {"type": "list", "of": "enum", "values": ["plants", "meat"], "least": 1},
	"speed": {"type": "float", "min": 0.0},
	# How high a sheer ledge it walks up and down, in cells: 2 for a goat, that gets away over the rocks from what cannot
	# follow. A kept one told to stay goes up and down one alone (WildlifeMove._step_of).
	"step_cells": {"type": "int", "min": 1, "max": 3, "default": 1},
	"sight": {"type": "float", "min": 0.0},
	"human_wariness": {"type": "float", "min": 0.0, "max": 1.0},
	# 0.5 and more: kept off by fires and lights (an item's `scares`); fish do not care.
	"fire_wariness": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	"active": {"type": "enum", "values": ["day", "night", "any"]},
	# Its day (WildlifeDay): in how many days of the game a fed one is as hungry as can be; whether a walker goes to the
	# water at dawn and at dusk; how much of a day a plant eater of the day lies at noon (0: not at all).
	"hunger_days": {"type": "float", "min": 0.1, "max": 20.0, "default": 1.0},
	"waters": {"type": "bool", "default": true},
	"naps": {"type": "float", "min": 0.0, "max": 0.4, "default": 0.12},
	"count": {"type": "int", "min": 0, "default": 0},
	# Young a year for each grown one: how fast a district hunted short fills again in spring
	# (WildlifeHerds.step_herds; a rabbit's 4, a bear's 0.5).
	"brood": {"type": "float", "min": 0.0, "max": 20.0, "default": 1.0},
	"sprite": {"type": "string", "default": ""},
	"frames": {"type": "int", "min": 1, "default": 1},
	# How much darker its picture is drawn than it looks by day (1: as it looks): the game's sun would make a white
	# fleece one white blot. The book and its card show it by so much lighter (CreaturePictures.portrait).
	"shade": {"type": "float", "min": 0.1, "max": 1.0, "default": 1.0},
	# Of the frames after the first, how many are its walk, swim or wing beat (-1: all);
	# the last `hop` ones a flyer's hop on the ground (crouched, in the air; a flyer with
	# none, a butterfly, never goes about on the ground: Wildlife.sits_still); the rest
	# are idle ones played now and then as it stands (`idle_anim`: one animation played
	# through, else a pose at random); the last `attack` ones (after the hop) its attack
	# (shown as it leaps to bite, Wildlife._fight_step), kept out of the idles; after
	# those `call` ones of its cry (a rooster's crow, a bleat, a wolf's howl, `calls` heard with it; with
	# `call_aside` drawn from the side alone, it turns so to cry), `sit` ones of
	# it lying down (on its eggs in the first, asleep in the last), `run` ones of its gallop
	# (as it flees, hunts or charges), `hurt` ones of its
	# flinch at a blow and `death` ones (the last kept on its carcass till it is taken,
	# Creatures.show_bodies), then `leap` ones of its leap out of the water (rising, over, falling:
	# WildlifeRun). Rows of the picture: 1 the side alone, 3 the side, the front (coming at the
	# camera) and the back; one with `breeds` has them for each breed, one with `wool_looks` all
	# those for each look of its wool or its udder. While it warns a person off it holds the first of its `attack`
	# frames, or goes through the first `warns` of them over and over (a bull paws the ground). `limp`: frames
	# after the attack, a round of the walk of one badly hurt.
	# How it is cut in stone (StatueModel): `flat` one that lies along the ground, the same from every side, `none` never;
	# `horn_rows` rows from the top of its side view are horns, two of them, not a crest.
	"statue": {"type": "enum", "values": ["stands", "flat", "none"], "default": "stands"},
	"horn_rows": {"type": "int", "min": 0, "max": 40, "default": 0},
	"walk": {"type": "int", "min": -1, "default": -1},
	"views": {"type": "int", "min": 1, "max": 3, "default": 1},
	"hop": {"type": "int", "min": 0, "default": 0},
	"attack": {"type": "int", "min": 0, "default": 0},
	"warns": {"type": "int", "min": 1, "default": 1},
	"limp": {"type": "int", "min": 0, "default": 0},
	"call": {"type": "int", "min": 0, "default": 0},
	"call_aside": {"type": "bool", "default": false},
	# Seconds a frame of its `call`, over and over while the voice lasts (a beaver gnawing); 0: once through.
	"call_beat": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.0},
	"sit": {"type": "int", "min": 0, "default": 0},
	"run": {"type": "int", "min": 0, "default": 0},
	"hurt": {"type": "int", "min": 0, "default": 0},
	"death": {"type": "int", "min": 0, "default": 0},
	"leap": {"type": "int", "min": 0, "default": 0},
	"idle_anim": {"type": "bool", "default": false},
	# Seconds each of the idle frames shows, where they are not alike (a heron waits long and strikes quickly; []: all alike),
	# and whether it goes into its rings through its `kneel` frames before it warns or strikes (a viper).
	"idle_times": {"type": "list", "of": "float", "default": []},
	"coils": {"type": "bool", "default": false},
	# Of its idle frames those with its head down at the ground: [the first one's number in the row, how many], shown as
	# it drinks ([]: all the idle ones).
	"graze": {"type": "list", "of": "int", "default": []},
	# How many idle frames right before those of `graze` are its head on the way down (up again backwards); the idle ones
	# after them are small stirrings as it stands: its tail one way and the other, last its head up.
	"bow": {"type": "int", "min": 0, "default": 0},
	# Frames right before the `sit` ones of it going down to lie (getting up backwards); whether the last but one of the
	# `sit` ones is the last breathing in.
	"kneel": {"type": "int", "min": 0, "default": 0},
	"breathes": {"type": "bool", "default": false},
	# The way a round of its walk covers in its picture (world units; 0: by its mass). One that goes in leaps: from when to
	# when in a round (0..1) it is off the ground; it goes ahead then alone, though the rules move it evenly.
	"stride": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	"bounds": {"type": "list", "of": "float", "default": []},
	"flies": {"type": "bool", "default": false},
	# The creature the main menu shows sitting on the game's name (the first one marked).
	"menu": {"type": "bool", "default": false},
	"swims": {"type": "bool", "default": false},
	"ashore": {"type": "bool", "default": false},
	# The share of its strolls that take one that swims and comes `ashore` onto the bank (0: Wildlife.SHORE_SWIM, SHORE_HOP).
	"basks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# How deep under the surface its feet are as one that swims lies in the water, in cells (0: Wildlife.DIP, as a duck): a
	# crocodile shows its eyes and its back alone. In shallower water it is on the bed.
	"sinks": {"type": "float", "min": 0.0, "max": 16.0, "default": 0.0},
	# How deep the water is that one that does not swim walks through on the bed, in cells (a moose, a heron); 0: none.
	"wades": {"type": "int", "min": 0, "max": 3, "default": 0},
	# A bird that eats only what swims, going up to it on foot in the shallows it `wades`, where it likes to stand (WildlifeShore).
	"fishes": {"type": "bool", "default": false},
	# What a frightened one on land does instead of running: draws into its `shell`, or plays `dead` before one come right up
	# to it (WildlifeShore); shown by the last of its `sit` or `death` frames.
	"freezes": {"type": "enum", "values": ["", "shell", "dead"], "default": ""},
	"hops": {"type": "bool", "default": false},
	# A flyer whose `hop` frames are a walk on the ground, not a hop (the black grouse): played
	# by the path walked as a walker's steps, with no sitting frame between them.
	"walks": {"type": "bool", "default": false},
	"after_rain": {"type": "bool", "default": false},
	# Whether it is about in winter: a butterfly or a duck (gone south) is not
	# (Wildlife.wanted); those about at the first snow leave out of sight.
	"winter": {"type": "bool", "default": true},
	# The seasons it is about in (none listed: all): out of them it is not wanted
	# (Wildlife.wanted) and those about leave out of sight, as `winter` false does in winter.
	"seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
	# A fish's hours of biting (none listed: any): the parts of the day (Clock.day_part)
	# in which it comes to a float or a fish trap; out of them `off_hours` times as often
	# (a fifth by default: a slack bite, the user's pick 2026-12-17; Fishing.hours_chance). The book tells them once caught.
	"bites": {"type": "list", "of": "enum", "values": ["dawn", "day", "dusk", "night"], "default": []},
	"off_hours": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.2},
	# How many times oftener than other fish one comes to a float or a fish trap (Fishing.eagerness), and the chance a
	# leister takes it in shallow water and in its leap (Fishing.leister_chance): the salmon of the run is easy.
	"eager": {"type": "float", "min": 0.1, "max": 5.0, "default": 1.0},
	"speared": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.4},
	"flight": {"type": "float", "min": 1.0, "default": 28.0},
	# A bird of the flocks (`flocks` of `phenomena`): the picture it is drawn by in the air, sprites/creatures/<aloft>.png:
	# rows for the way it goes on the screen (right, down right, down, up right, up; the others mirrored), then as many of
	# its shadow from above; in each its `beats` wing beats, a glide and `brakes` beats of coming down with its feet out.
	# `flap`: frames a second; `glides`: the share of the time it glides between its beats; `rank`: how far apart they
	# keep in a wedge (world units).
	"aloft": {"type": "string", "default": ""},
	"beats": {"type": "int", "min": 1, "max": 32, "default": 8},
	"brakes": {"type": "int", "min": 0, "max": 16, "default": 4},
	"flap": {"type": "float", "min": 1.0, "max": 60.0, "default": 14.0},
	"glides": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"rank": {"type": "float", "min": 0.2, "max": 8.0, "default": 1.1},
	"tints": {"type": "list", "of": "color", "default": []},
	# Its breeds by name, the wild one first: its picture has the views' rows once for each, one under
	# another, and its live item (`trapped`) a picture for each, `<icon>_<breed>`. A tame one's young
	# are of a parent's (Yard).
	"breeds": {"type": "list", "of": "string", "default": []},
	# The wild ones of another breed than the first (a wolf black now and then, white in the tundra): the
	# `share` of them that is of `breed`, only on the land of `biome` where one is named. The shares add up;
	# past the whole the first named count (Wildlife._wild_look).
	"wild_breeds": {"type": "entries", "default": [], "fields": {
		"breed": {"type": "word"},
		"share": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"biome": {"type": "ref:biomes", "soft": true, "default": "", "rel": "lives_in"},
	}},
	# The one of its `breeds` it looks like all the winter (a ptarmigan turns white); drawn so by the client alone.
	"winter_breed": {"type": "string", "default": ""},
	# What comes off it when struck (Effects.tufts, client only): tufts of fur, feathers, or
	# nothing (a fish, a frog); coloured as its own picture.
	"coat": {"type": "enum", "values": ["none", "fur", "feathers", "scales", "shell"], "default": "none"},
	# The shape of the prints of the trail a wild one leaves for those who read trails (a skill's `trail_from`,
	# BeastWays, Trails.SHAPES); "" for none (what flies or swims, the small fry).
	"track": {"type": "enum", "values": ["", "hoof", "boar", "paw", "small_paw", "bear", "hare", "bird"], "default": ""},
	"flock": {"type": "list", "of": "int", "len": 2, "min": 1, "default": [1, 1]},
	# The share of a wild flock that is its `young` (calves among the cows); 0: its young are born in a yard alone.
	"wild_young": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Its home (WildlifeHomes): the thing (an item's `lair`) a family of it has on its land and sleeps in or on; "" for none.
	# `winters`: it sleeps there the whole winter, till a noise by it or a blow wakes it.
	"den": {"type": "ref:items", "soft": true, "default": "", "rel": "lives_in"},
	"winters": {"type": "bool", "default": false},
	# How many of its `young` a wild family has in spring, from and to ([0, 0]: none): they go with their
	# mother, are grown (`grows_to`) by autumn, and no blow hurts them. She keeps people off them, if she has a `bite`, else runs with them;
	# one that `bites_for_young` fights for nothing else. `mother`: which of the `breeds` she is, "" any.
	"litter": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [0, 0]},
	"mother": {"type": "string", "default": ""},
	"bites_for_young": {"type": "bool", "default": false},
	# A family keeps people off its home too while something lies in it: an ostrich off its eggs (what it `lays`, one every
	# `lays_days` into a `den` that has `storage`, up to its `clutch`).
	"guards_den": {"type": "bool", "default": false},
	# Where it sleeps: on the ground, up in a tree, or (`coop`) a wild one on the ground and a tame one in
	# a coop near where it stays (an item's `coop`) or under a roof (Yard): in the open it gives half as
	# much, and a beast may come by night and take it. `fold`: a tame one lies down under a roof near where it
	# stays, else where it is; the open does it no harm, but a beast may come, and it `bears_days` only in spring.
	"roost": {"type": "enum", "values": ["ground", "trees", "coop", "fold"], "default": "ground"},
	"likes": {"type": "list", "of": "ref:plants", "soft": true, "default": [], "rel": "feeds_on"},
	# Of the plants it likes, the ones it goes for first (a rabbit's clover): a grazer
	# looks farther for them, oftener, and lingers there (Wildlife._place).
	"loves": {"type": "list", "of": "ref:plants", "soft": true, "default": [], "rel": "feeds_on"},
	# A guest of gardens (docs/systems/wildlife/gardens.md).
	"garden_plants": {"type": "list", "of": "ref:plants", "soft": true, "default": [], "rel": "feeds_on"},
	"garden_bushes": {"type": "list", "of": "ref:bushes", "soft": true, "default": [], "rel": "feeds_on"},
	"garden_trees": {"type": "list", "of": "ref:trees", "soft": true, "default": [], "rel": "feeds_on"},
	"garden_needs": {"type": "int", "min": 0, "max": 64, "default": 0},
	"garden_most": {"type": "int", "min": 0, "max": 12, "default": 1},
	"garden_crosses": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	# A bird that pecks the ripe beds it sees (crows): it comes down on one and pecks this many seconds, and then
	# `peck_takes` of that bed's harvest is gone; never a bed a scarecrow keeps (an item's `scares_birds`). 0: never.
	"pecks": {"type": "float", "min": 0.0, "default": 0.0},
	"peck_takes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
	# A walker that comes to food (WildlifeForage): from how many cells off it scents it (0: it eats what it sees), what it
	# `forages` (meat: bodies, and things that lure so; crops: ripe beds from dusk to dawn, and roots or fruit thrown down),
	# the share of a bed's harvest it eats (1: the crop is gone) and the beds it eats at one visit.
	"nose": {"type": "int", "min": 0, "max": 64, "default": 0},
	"forages": {"type": "list", "of": "word", "default": []},
	"crop_takes": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	"crop_beds": {"type": "int", "min": 1, "max": 8, "default": 1},
	"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
	# Where it is met too, but seldom: the share `strays` of its `count` lives in the biomes it `strays_to`.
	"strays_to": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
	"strays": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.1},
	"calls": {"type": "sound", "default": ""},
	# It says them seldom and loud, heard from far off, most of all as the day breaks (a rooster); needs `call` frames.
	"crows": {"type": "bool", "default": false},
	"sings": {"type": "bool", "default": false},
	"alarm": {"type": "sound", "default": ""},
	# Hunting: the hits of power 1 it takes (0: it cannot be hit) and what its
	# body leaves (a carcass to butcher).
	"health": {"type": "int", "min": 0, "default": 0},
	"carcass": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "hunt"},
	# The trophy of the grown wild beast (content/animals/trophies), beside its body in about one killing of three
	# (ActionsFight._leave_trophy), and what a wild one loses by itself on its land, by its home where it `guards_den`, where
	# nobody sees: one in `casts_days`, in spring alone if it `casts_in_spring` (WildlifeHomes._cast). `trophy_breed`: which of
	# its `breeds` has them, "" any.
	"trophy": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "hunt"},
	"trophy_breed": {"type": "string", "default": ""},
	"casts": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "shed"},
	"casts_days": {"type": "float", "min": 0.5, "default": 10.0},
	"casts_in_spring": {"type": "bool", "default": false},
	# Attacks (Wildlife._fights): the health a bite takes from a person (0: it never goes
	# for the people). One that does not fear people keeps its ground and fights back
	# when hit; a meat eater hunts a person when hungry and its flock is strong enough. A `patient` one lets those
	# who come near be: it goes for no one but who hit it, and warns them first (a bull).
	"bite": {"type": "float", "min": 0.0, "default": 0.0},
	# What its bite makes one ill with (a scorpion's sting), nothing where a shield took the blow.
	"bite_ill": {"type": "ref:illnesses", "soft": true, "default": "", "rel": "produces"},
	"patient": {"type": "bool", "default": false},
	# One that swims and `bites` lies in wait (WildlifeStrikes): it goes with no warning for whoever in its `sight` is in the
	# water or within so many world units of it, and lets them be farther from it. 0: it does not.
	"ambush": {"type": "float", "min": 0.0, "max": 8.0, "default": 0.0},
	# The ways of the mountains' beasts (WildlifeHeights). `aloof`: it walks off from people and goes only for one who is alone,
	# and only hungry. `soars`: a flyer that circles high for a while and comes down on its prey. `sentry`: the first of a
	# family to see somebody whistles (its `alarm`, its `call` frames), then all hide in their home. `hoards`: it carries what
	# it `lays` into its home by the mouthful (its `fetching` frames). `spars`: the breed whose males clash horns in autumn
	# (their `attack` frames, the sound `clash`).
	"aloof": {"type": "bool", "default": false},
	"soars": {"type": "bool", "default": false},
	"sentry": {"type": "bool", "default": false},
	"hoards": {"type": "bool", "default": false},
	"spars": {"type": "string", "default": ""},
	"clash": {"type": "sound", "default": ""},
	# The ways of the beasts of the caves (WildlifeCaves), kinds whose `biomes` are kinds of cave. `hangs`: a flyer that sleeps
	# under the vault by day (its first frame and those of `sit` hang) and hunts under the open sky by night. `digs_up`: it
	# lives in the earth under its `den`, comes up by it for a look (its `call` frames) and leaves a find there every
	# `lays_days`. `webs`: it keeps to its `den`, goes for whoever is in it and follows nobody far. `lurks`: it goes only for
	# one with no light in the hands and keeps off a light.
	"hangs": {"type": "bool", "default": false},
	"digs_up": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "soft": true, "rel": "drops", "via": "lay"},
		"share": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	}},
	"webs": {"type": "bool", "default": false},
	"lurks": {"type": "bool", "default": false},
	# What one who strikes it with a bare hand falls ill with (a salamander), and the chance it nips that hand for its `bite`
	# (a crayfish).
	"touch_ill": {"type": "ref:illnesses", "soft": true, "default": "", "rel": "produces"},
	"pinches": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# How it strikes (WildlifeStrikes): a straight `rush` past the one aimed at, a `sweep` at all before it, a `leap` from
	# the ring it goes round them at, a `lunge` straight at them, "" a bite where it stands; the seconds it makes ready in plain sight, and the frames
	# of its `attack` that show it (the rest are the blow).
	"strike": {"type": "enum", "values": ["", "rush", "sweep", "leap", "lunge"], "default": ""},
	"windup": {"type": "float", "min": 0.1, "max": 3.0, "default": 0.5},
	"rears": {"type": "int", "min": 1, "default": 1},
	# Seconds of a hard run (fleeing or hunting) before it tires and slows (Wildlife.STAMINA,
	# TIRED; 0: the engine's): a wolf's or a fox's long chase runs a deer or a rabbit down.
	"stamina": {"type": "float", "min": 0.0, "default": 0.0},
	# Taming by hand (Taming): the foods it eats from a hand (it does not flee from one who
	# holds them), how many feedings make it tame, the wool a knife or shears take off a tame one
	# every `wool_days` days, a young one every `breed_days` days (0: never so) from two tame ones that
	# stay together and ate from a hand within a day, while fewer than `herd` tame ones of
	# the kind live there.
	"tame_food": {"type": "list", "of": "ref:items", "soft": true, "default": [], "rel": "feeds_on"},
	"tame_feeds": {"type": "int", "min": 1, "default": 3},
	# Which names it is given tamed (Bonds): "female", "male", or "" for those that suit any.
	"sex": {"type": "enum", "values": ["", "female", "male"], "default": ""},
	# A tame bird that keeps its owner company (Companions): the things it brings now and then, one of them by their
	# `share` of those its trust (0..1) is enough for, about every `brings_days` days; how far round its owner (world
	# units) it warns of a beast that goes for people; the days after which it is back when wounded (0: it dies as any).
	"brings": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "soft": true, "rel": "drops", "via": "bring"},
		"share": {"type": "float", "min": 0.0, "default": 1.0},
		"trust": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	}},
	"brings_days": {"type": "float", "min": 0.05, "default": 1.0},
	"watches": {"type": "float", "min": 0.0, "max": 40.0, "default": 0.0},
	"heals_days": {"type": "float", "min": 0.0, "default": 0.0},
	# A dog (WildlifeDog), a walker that `heals_days`: how far round its owner, or where it was told to stay, it goes for the
	# beasts (world units), the heaviest it bites (kg; a heavier one it runs round barking); how far off it finds a beast when
	# told to search, and the heaviest kill it brings (kg). `sits_up`, `fetching`: the last frames of its picture, sitting up
	# with its tail going and the walk with prey in its mouth.
	"guards": {"type": "float", "min": 0.0, "max": 40.0, "default": 0.0},
	"dares": {"type": "float", "min": 0.0, "default": 0.0},
	"searches": {"type": "float", "min": 0.0, "max": 200.0, "default": 0.0},
	"drives": {"type": "float", "min": 0.0, "max": 60.0, "default": 0.0},
	"fetches": {"type": "float", "min": 0.0, "default": 0.0},
	"sits_up": {"type": "int", "min": 0, "default": 0},
	"fetching": {"type": "int", "min": 0, "default": 0},
	# A tame one that roots the ground (Rooting): what it digs up, one of `roots` by their `share`, those marked `wood` only under
	# trees and those with `seasons` only in them, about every `roots_days` days where it stays and five times as often when it
	# is led through a wood; never in winter. `root`: the last frames of its picture, its snout in the ground.
	"roots": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "soft": true, "rel": "drops", "via": "root"},
		"share": {"type": "float", "min": 0.0, "default": 1.0},
		"wood": {"type": "bool", "default": false},
		"seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
	}},
	"roots_days": {"type": "float", "min": 0.05, "default": 1.0},
	"root": {"type": "int", "min": 0, "default": 0},
	# One of a wild family's young taken up by its home or its mother becomes a tame one of this species, of the breeds
	# that end in its own one's (the first one, where the wild have no breeds); the family goes for who took it.
	"raised": {"type": "ref:creatures", "soft": true, "default": "", "rel": "grows_into", "via": "grow"},
	# The house cat and the mice (WildlifeCats, docs/systems/wildlife/cats.md): `mouses` in world units, `nibbles` in pieces,
	# `washes` and `petted` in frames.
	"tames_to": {"type": "ref:creatures", "soft": true, "default": "", "rel": "grows_into", "via": "grow"},
	"homely": {"type": "bool", "default": false},
	"mouses": {"type": "float", "min": 0.0, "max": 40.0, "default": 0.0},
	"nibbles": {"type": "int", "min": 0, "default": 0},
	"purrs": {"type": "sound", "default": ""},
	"washes": {"type": "int", "min": 0, "default": 0},
	"petted": {"type": "int", "min": 0, "default": 0},
	# Seconds of the hands tending one (feeding, shearing, telling it to stay or follow,
	# letting it out of the bag) takes (ActionsTame.tend).
	"tend_swing": {"type": "float", "min": 0.05, "default": 0.6},
	# How far off (cells) a tame one hears its owner whistle and comes (the gesture «Whistle»,
	# ActionsTame.whistle); 0: it does not come to it.
	"whistle_reach": {"type": "int", "min": 0, "default": 40},
	"wool": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "shear"},
	"wool_days": {"type": "float", "min": 0.1, "default": 2.0},
	# How many pieces of it a shearing gives with shears (an item's `tool: shears`); a knife gives half, one at least.
	"wool_most": {"type": "int", "min": 1, "default": 1},
	# The milk a person takes off a tame one with an empty pail in the hand (an item's `milks`): `milk_most` of it at a time,
	# once it has come in again, in `milk_days` days. One kind gives wool or milk, not both (AiRules.check).
	"milk": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "milk"},
	"milk_days": {"type": "float", "min": 0.1, "default": 1.0},
	"milk_most": {"type": "int", "min": 1, "default": 1},
	# How many looks of what grows on it its picture has, from the whole fleece (a full udder) down to just shorn (milked):
	# all the rows of its views and breeds once for each, shown by how far a tame one's wool or milk has grown
	# (AiRules.wool_look); a wild one, and one tamed just now, has it whole.
	"wool_looks": {"type": "int", "min": 1, "max": 10, "default": 1},
	"breed_days": {"type": "float", "min": 0.0, "default": 4.0},
	"herd": {"type": "int", "min": 2, "default": 8},
	# The yard (Yard, backlog 2х.10): a tame one that `eats` is kept. It eats that many portions of its
	# `tame_food` a game day out of a feeder near where it stays (an item's `feeder`), of which it
	# finds the share `grazes` itself outside winter where grass grows round it, and drinks `drinks`
	# of water a day (as much as `rain_water` counts) out of a rain catcher or open fresh water near.
	# Hungry or thirsty it gives nothing (its `wool` and `milk` stop growing). 0 eats: a tame one that needs no care.
	"eats": {"type": "float", "min": 0.0, "default": 0.0},
	"grazes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"drinks": {"type": "float", "min": 0.0, "default": 0.0},
	# How many days it goes on having drunk its fill, which is `drinks` for each of them (a camel).
	"dry_days": {"type": "float", "min": 0.1, "max": 30.0, "default": 1.0},
	# After how many days with nothing to eat it dies, 0: never (thirst alone never kills). Only the days its
	# owner or one of their team is in the world count, and the owner is told two days before (Yard).
	"starves_days": {"type": "float", "min": 0.0, "default": 0.0},
	# What a kept one gives by itself, by the days it was well kept (Yard): its egg (`lays`) every
	# `lays_days` of them, into a nest or a coop near where it stays (an item's `nest`, `coop`), on the
	# ground where none stands; what it sheds (`sheds`, a feather) every `sheds_days`, where it goes. A flock of
	# a phenomenon leaves its `sheds` where it rested (WildlifeFlight).
	"lays": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "lay"},
	"lays_days": {"type": "float", "min": 0.25, "default": 1.0},
	"sheds": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "shed"},
	"sheds_days": {"type": "float", "min": 0.25, "default": 4.0},
	# Its droppings (`dung`, a fertiliser), one in `dung_days` of them: left once a night in a heap by the coop it
	# sleeps in, else where it lies (Yard).
	"dung": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "leave"},
	"dung_days": {"type": "float", "min": 0.1, "default": 2.0},
	# Its young out of its eggs (0 `clutch`: by pairs, `breed_days`): with a `clutch` of them left in a nest
	# and its `mate` in the yard, in spring or by a burning fire, it sits on them `broods_days` days and as
	# many `young` hatch (its own kind when none is named), of its breed or its mate's.
	"clutch": {"type": "int", "min": 0, "max": 12, "default": 0},
	# Its young born alive (0: none so): with its `mate` in the yard it bears one of its `young` every `bears_days` well
	# kept days, in spring, or in any season when it slept the last night under a roof (Yard, `roost: fold`).
	# `bears`: how many at once, from and to. `mixes`: how often a young one, born or hatched, is of any of the `breeds`, not of a
	# parent's.
	"bears_days": {"type": "float", "min": 0.0, "default": 0.0},
	"bears": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 8, "default": [1, 1]},
	"mixes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.1},
	"broods_days": {"type": "float", "min": 0.1, "default": 2.0},
	"mate": {"type": "ref:creatures", "soft": true, "default": "", "rel": "mates_with"},
	"young": {"type": "ref:creatures", "soft": true, "default": "", "rel": "bears", "via": "hatch"},
	# A young one: after `grows_days` well kept days it is one of these kinds, by chance (one named twice,
	# twice as often).
	"grows_to": {"type": "list", "of": "ref:creatures", "soft": true, "default": [], "rel": "grows_into", "via": "grow"},
	"grows_days": {"type": "float", "min": 0.1, "default": 4.0},
	# A beast that comes by night for a tame one asleep in the open in its land, such as it hunts, alone or in a pack
	# (Yard): once in `raid_days` days of darkness on average, never for one lighter than `raid_least`. A
	# `raid_fenced` one gets in only by a gap in the fence or an open gate; no fence stops any other.
	"raids": {"type": "bool", "default": false},
	"raid_days": {"type": "float", "min": 1.0, "default": 1.0},
	"raid_least": {"type": "float", "min": 0.0, "default": 0.0},
	"raid_fenced": {"type": "bool", "default": false},
	# One that is ridden (Riding): saddled with an item that is a `saddle`, a tame one carries its owner or one of
	# their team at `ride_walk` of a walker's pace, and at `ride_run` while it has strength for it: `ride_wind` seconds
	# of a gallop. The rider sits `seat_up` pixels over the ground and `seat_back` behind its middle, higher by a pixel
	# for each of `seat_walk` and `seat_run`, one for each frame of the walk and the run. `ridden`: its picture's frames
	# past all others, under a rider from the front and from behind (standing, the walk's, the run's; in the side's row
	# the head alone from the front, drawn over the rider). `tack`: the picture sprites/creatures/<tack>.png of what it
	# wears, laid over any breed: the same frames in the rows of the views, for the saddle, then with its bags, then for
	# the harness of a cart. One that `packs` bears bags without a saddle. One that `draws` is put to a cart: how much of
	# the cart's `cargo.full` it takes for a full load (0: it draws none); its driver goes by `ride_walk`, `ride_run` and
	# `ride_wind` as a rider does.
	"rides": {"type": "bool", "default": false},
	"packs": {"type": "bool", "default": false},
	"draws": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
	"ride_walk": {"type": "float", "min": 0.1, "max": 3.0, "default": 1.3},
	"ride_run": {"type": "float", "min": 0.1, "max": 3.0, "default": 1.7},
	"ride_wind": {"type": "float", "min": 1.0, "max": 600.0, "default": 40.0},
	"ridden": {"type": "int", "min": 0, "default": 0},
	"tack": {"type": "string", "default": ""},
	"seat_up": {"type": "int", "min": 0, "max": 64, "default": 16},
	"seat_back": {"type": "int", "min": -32, "max": 32, "default": 0},
	"seat_walk": {"type": "list", "of": "int", "default": []},
	"seat_run": {"type": "list", "of": "int", "default": []},
	# The live animal a baited trap turns it into (ActionsTame.step_traps), "" none.
	"trapped": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "trap"},
	# A baited trap far from every player, on the ground of one of its biomes, catches
	# one on average once in this many days of the game (ActionsTame.step_far_traps);
	# 0 catches none there.
	"trap_days": {"type": "float", "min": 0.0, "default": 0.0},
	# The trap item that catches it ("" any trap that is not `trap_picky`, with a
	# `trapped` item) and what lures it there ([] its `tame_food`); a picky one (a snare)
	# leaves its body lying in it (ActionsTame._put_in).
	"trap_in": {"type": "ref:items", "soft": true, "default": "", "rel": "caught_in"},
	"trap_bait": {"type": "list", "of": "ref:items", "soft": true, "default": [], "rel": "feeds_on"},
	# A large one (AiRules.is_large): the days of the game it takes to tear itself out of a noose (WildlifeTraps).
	"tears_days": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.25},
	# Fishing: what a swimmer becomes in the bag when it is pulled out on a rod's line
	# (WorldActions.fish, Fishing); "" none bites.
	"catch": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "fish"},
}
