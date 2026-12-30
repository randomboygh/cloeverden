extends RefCounted
## One drive of a flock home by a dog (WildlifeDrive): who drives whom, by which ways, how it goes.

const DriveWay := preload("res://src/shared/game/beasts/drive_way.gd")

var dog
var who
## Those not home yet: animal -> [the spot it goes to live at, its DriveWay, its Lane (null: not begun)]; and those that got up already.
var flock := {}
var up := {}
## The searches, one a yard.
var ways: Array[DriveWay] = []
var ready := false
## Seconds left of it all; seconds since the flock came nearer home, and how far they all had to go then.
var left := 0.0
var stalled := 0.0
var least := INF
## The last of them, whom the dog is behind, and the side it runs on.
var last = null
var last_far := 0.0
var side := 1.0
## The gate it runs to push open ({}: none), all those the flock goes through: key -> thing.
var gate := {}
var gates := {}
## How many are home, and how many could not be driven.
var home := 0
var lost := 0
