extends RefCounted
## The eras of progress (Eras): their order, from 0, and the most steps of making from
## the start their things are expected to take (0: not checked). A label the content
## graph checks: it locks nothing in play.
const FIELDS := {
	"order": {"type": "int", "min": 0},
	"depth": {"type": "int", "min": 0, "default": 0},
}
