extends RefCounted
## The illnesses (Illnesses, decision 210): what a character catches from food gone stale and from raw
## water. Food below `stale_below` of its freshness makes one ill with a chance growing from
## `stale_chance`[0] there to `stale_chance`[1] at rotten; a gulp drunk by hand from a lake or a river with
## `water_chance`, from the pools of a swamp with `marsh_chance`. Ill, for `time` seconds satiety goes
## `hunger` times faster and work, jumps and swimming cost `effort` times more stamina; it never takes
## health and passes by itself (an item's `cures` takes a share of the time off). Additive: each record
## is rolled in turn, the first that takes is caught. A cold (backlog 2n item 6): a body at least `damp_wet`
## wet (0: never caught so) in air that feels under `damp_below` degrees, not sat by a fire, catches it
## after `damp_time` seconds of that (Character._chill_through; drying or warming eases it). An illness with
## a `chill` is held beside another one at once (Vitals.cold_illness): the air feels that many degrees
## colder, its `hunger` and `effort` unused; it sneezes once in `sneeze`[0]..`sneeze`[1] seconds
## (Gestures.SNEEZE; 0: never). One with a `pace` under 1 slows the walk to that share (Vitals.speed_factor); with `heals` false the
## body does not mend by itself meanwhile (bandages and poultices still do).
const FIELDS := {
	"order": {"type": "int", "min": 0, "default": 0},
	"stale_below": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
	"stale_chance": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.0, 0.0]},
	"water_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"marsh_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"time": {"type": "float", "min": 1.0, "max": 1800.0, "default": 480.0},
	"hunger": {"type": "float", "min": 1.0, "max": 5.0, "default": 1.5},
	"effort": {"type": "float", "min": 1.0, "max": 5.0, "default": 1.5},
	"pace": {"type": "float", "min": 0.2, "max": 1.0, "default": 1.0},
	"heals": {"type": "bool", "default": true},
	"damp_wet": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"damp_below": {"type": "float", "min": -40.0, "max": 40.0, "default": 12.0},
	"damp_time": {"type": "float", "min": 10.0, "max": 3600.0, "default": 180.0},
	"chill": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
	"sneeze": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 600.0, "default": [0.0, 0.0]},
	"icon": {"type": "string", "default": ""},
}
