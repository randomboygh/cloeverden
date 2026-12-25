extends RefCounted
## The rules of play the server decides for everyone in the world
## (plan/architecture/server.md): the switches the rules read. In a game on this device
## the «Тестирование» page sets them (Settings.apply); a server will take them from its
## config. The rules read them as they stand, so a change holds at once.

## Building takes nothing from the bag (WorldActions, Plans); digging, mowing and reaping
## still give what they give, as without it.
var free_build := false
## Tools wear with use and crafting (Workshop, decision 105; on by default since the balance
## pass of 2026-11-07, docs/balance/GAME_BALANCE_DESIGN.md: a stone axe lasts about 30 trees).
var tool_wear := true
## A crafting job takes no time (Workshop).
var instant_craft := false
## Any recipe's thing is given for nothing (Workshop.give_free): the craft tab shows
## every recipe with a «получить» button (playtest switch «Бесплатные предметы»).
var free_items := false
## Territory (decision 15, 39): the squares a player may hold at first and more for each
## game day lived, how far from its centre a claim reaches (squares), and on how many
## levels above and below the centre it holds.
var territory_start := 64
var territory_per_level := 8
var territory_radius := 24
var territory_levels := 8
## How many claims a player may hold (Territory.most_claims, decision 245): so many at first, 0 for no limit, and one
## more for each so many levels of all their skills, 0 for none more.
var territory_claims := 3
var territory_claim_levels := 10
## Players fighting players (decision 15, Fights): where it is allowed ("off" nowhere,
## "land" by the owners' rights, "all" everywhere), the health a blow takes for each
## point of the weapon's power, how long a newcomer is protected (minutes played), and
## how long a fight holds one out of land closed to fights (seconds).
var pvp := "land"
var pvp_damage := 4
var newcomer_minutes := 120
var fight_tag := 45.0
## The peaceful circle round the start (Peace, decision 243): its radius in cells, 0 for none, and the seconds
## nobody may hit a player just come back to life (Fights.shield_left), 0 for none.
var peace_radius := 32
var revive_shield := 60.0
## Players may challenge each other to a duel by consent (Duels, queue 2ж item 8): it works
## whatever `pvp` says.
var duels := true
## Abandoned land (plan/design/territory-pvp.md): hours of the world's running time with
## nobody of the owner's team in a claim before it starts to decay, hours for each stage
## more, and how it decays: "rights" (others may do more), "radius" (it shrinks) or "both".
var territory_abandon_hours := 72.0
var territory_decay_hours := 24.0
var territory_decay := "both"
## The most days of the world's running a player's home, the claim with their bed, is guarded with nobody in it: it
## starts at the hours above and gains a day with each game day they live (Territory.home_hours); 0 for no longer than
## any other claim.
var territory_home_days := 14
## The animals that bite (a kind's `bite`) go for the people: keep their ground, fight
## back, hunt them when hungry in a strong flock (Wildlife._fights).
var animal_attacks := true
## Buildings outside anyone's land decay where nobody comes (Decay, decision 186):
## whether they do (a world can switch it off too, Decay.on), and the game days of
## neglect a cell of `decay` 1 takes for each stage (cracked, then a ruin).
var building_decay := true
## Weeds come up on the beds by themselves (ActionsFarm, ideas 2г item 33); tests of the beds' growth turn
## them off to count days exactly.
var weeds := true
var building_decay_days := 10.0
## What a death takes (Character.die; plan/design/character.md «Смерть», backlog 2р item 4), one of
## DEATH_LOSSES: "nothing" (the bag, what is worn and the craft queue stay, no sack is left), "bag" (the
## bag's things go into the sack) or "all" (what is worn goes there too).
const DEATH_LOSSES := ["nothing", "bag", "all"]
var death_loss := "bag"


## Rules set from `d` (the keys of to_dict); what it leaves out keeps its default.
static func of(d: Dictionary):
	var r = new()
	r.from_dict(d)
	return r


func to_dict() -> Dictionary:
	return {"free_build": free_build, "tool_wear": tool_wear, "instant_craft": instant_craft,
		"free_items": free_items,
		"territory_start": territory_start, "territory_per_level": territory_per_level,
		"territory_radius": territory_radius, "territory_levels": territory_levels,
		"territory_claims": territory_claims, "territory_claim_levels": territory_claim_levels,
		"pvp": pvp, "pvp_damage": pvp_damage, "newcomer_minutes": newcomer_minutes, "fight_tag": fight_tag,
		"peace_radius": peace_radius, "revive_shield": revive_shield,
		"duels": duels,
		"territory_abandon_hours": territory_abandon_hours, "territory_decay_hours": territory_decay_hours,
		"territory_decay": territory_decay, "territory_home_days": territory_home_days, "animal_attacks": animal_attacks,
		"building_decay": building_decay, "building_decay_days": building_decay_days, "death_loss": death_loss}


func from_dict(d: Dictionary) -> void:
	free_build = bool(d.get("free_build", free_build))
	tool_wear = bool(d.get("tool_wear", tool_wear))
	instant_craft = bool(d.get("instant_craft", instant_craft))
	free_items = bool(d.get("free_items", free_items))
	animal_attacks = bool(d.get("animal_attacks", animal_attacks))
	building_decay = bool(d.get("building_decay", building_decay))
	building_decay_days = maxf(float(d.get("building_decay_days", building_decay_days)), 0.01)
	territory_start = int(d.get("territory_start", territory_start))
	territory_per_level = int(d.get("territory_per_level", territory_per_level))
	territory_radius = int(d.get("territory_radius", territory_radius))
	territory_levels = int(d.get("territory_levels", territory_levels))
	territory_claims = maxi(int(d.get("territory_claims", territory_claims)), 0)
	territory_claim_levels = maxi(int(d.get("territory_claim_levels", territory_claim_levels)), 0)
	pvp = str(d.get("pvp", pvp))
	pvp_damage = int(d.get("pvp_damage", pvp_damage))
	newcomer_minutes = int(d.get("newcomer_minutes", newcomer_minutes))
	fight_tag = float(d.get("fight_tag", fight_tag))
	peace_radius = int(d.get("peace_radius", peace_radius))
	revive_shield = float(d.get("revive_shield", revive_shield))
	duels = bool(d.get("duels", duels))
	territory_abandon_hours = float(d.get("territory_abandon_hours", territory_abandon_hours))
	territory_decay_hours = float(d.get("territory_decay_hours", territory_decay_hours))
	territory_home_days = maxi(int(d.get("territory_home_days", territory_home_days)), 0)
	var how := str(d.get("territory_decay", territory_decay))
	territory_decay = how if how in ["rights", "radius", "both"] else territory_decay
	var loss := str(d.get("death_loss", death_loss))
	death_loss = loss if loss in DEATH_LOSSES else death_loss
