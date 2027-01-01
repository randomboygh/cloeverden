extends RefCounted
## The natures of the tame animals (Natures, Bonds; decision 375): one is given to each as it is tamed, a young one
## takes a parent's half of the time. Shares of what is usual: how fast it comes to trust (`trust`), what it eats,
## how fast what it gives grows, how fast it walks and how long it gallops (`wind`), and how readily a beast of the
## night picks it of those asleep in the open (`raids`); one that `warns` lets its owner know the beast is coming.
const FIELDS := {
	"order": {"type": "int", "min": 0, "default": 0},
	"trust": {"type": "float", "min": 0.1, "max": 5.0, "default": 1.0},
	"eats": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
	"gives": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
	"speed": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
	"wind": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
	"raids": {"type": "float", "min": 0.0, "max": 5.0, "default": 1.0},
	"warns": {"type": "bool", "default": false},
}
