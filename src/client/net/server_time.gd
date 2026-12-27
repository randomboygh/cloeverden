extends RefCounted
## The server's clock as this device reads it (Protocol.TIME): every few seconds the client
## asks the server its time and times the answer; of the last KEEP answers the quickest
## tells best where the server's clock stands against this device's (half its way there,
## half back), so a moment the server names (a melody's start, Protocol.MUSIC) is heard
## here when it is heard by everyone: the network's delay, its jitter and a client that
## stood paused all count no more. A new connection (a rejoin, another server) starts over.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The answers kept: of these the quickest is believed.
const KEEP := 8
## The ping is the middle one of this many of the last (`ping`).
const PING_OF := 3
## Seconds between two questions while fewer than FIRST answers came, and after.
const FIRST := 4
const FIRST_EVERY := 1.0
const EVERY := 5.0
## Seconds after which a question not answered is asked again.
const GIVE_UP := 5.0
## Seconds a question waits before the wait counts as the ping (`ping_now`).
const HELD := 0.5

## [seconds the answer took, the server's clock less this device's] of the last answers.
var samples: Array = []
var _net = null
var _asked_at := -INF
var _waiting := false


## This device's clock (seconds): real time, it goes on while the game stands paused.
static func now() -> float:
	return Time.get_ticks_usec() / 1000000.0


## Asks the server's time when it is due; every frame, with the connection the game plays over.
func update(net) -> void:
	if net != _net:
		_net = net
		samples.clear()
		_asked_at = -INF
		_waiting = false
	if net == null:
		return
	var t := now()
	if _waiting and t - _asked_at < GIVE_UP:
		return
	if t - _asked_at < (FIRST_EVERY if samples.size() < FIRST else EVERY):
		return
	_asked_at = t
	_waiting = true
	net.request(Protocol.TIME, [ping()] if known() else []).then(_answered.bind(net, t))


## The server answered `value` to the question asked over `net` at `asked`.
func _answered(value: Variant, net, asked: float) -> void:
	if net != _net:
		return
	_waiting = false
	if not value is float or not is_finite(value):
		return
	take(asked, now(), value)


## An answer `server` (its seconds) to a question asked at `sent` and answered at `back`
## (this device's seconds).
func take(sent: float, back: float, server: float) -> void:
	if back < sent:
		return
	samples.append([back - sent, server - (sent + back) * 0.5])
	if samples.size() > KEEP:
		samples.remove_at(0)


## Whether the server's clock is known.
func known() -> bool:
	return not samples.is_empty()


## Seconds an answer takes now: the middle one of the last PING_OF, so that one held up on its way is no slow link; 0 unknown.
## Told to the server with the next question, for its host to see.
func ping() -> float:
	var last := samples.slice(-PING_OF).map(func(s: Array) -> float: return s[0])
	last.sort()
	return last[last.size() / 2] if not last.is_empty() else 0.0


## The ping as it stands this moment: a question that has waited for its answer longer than HELD counts already, so a link
## that got stuck is told at once (one a little late is not: the mark would blink); 0 unknown.
func ping_now() -> float:
	var waits := now() - _asked_at if _waiting and known() else 0.0
	return maxf(ping(), waits) if waits > HELD else ping()


## The server's clock less this device's (seconds), by the quickest answer kept; 0 unknown.
func offset() -> float:
	var best: Variant = null
	for s: Array in samples:
		if best == null or float(s[0]) < float(best[0]):
			best = s
	return float(best[1]) if best != null else 0.0


## The server's second `server` on this device's clock (now()); NAN while not known.
func local_of(server: float) -> float:
	return server - offset() if known() else NAN
