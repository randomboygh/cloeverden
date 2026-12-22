"""The colours of a flock: palettes of the sheep's and the lamb's letters."""
from sheep import WILD, WHITE
FACED = dict(WHITE, k='#1f1a20', F='#51464c', f='#3e353c', g='#2c262d', E='#ece8de', e='#0f0c12', n='#17121a', L='#51464c', l='#362e35', m='#292329', H='#121015')
GREY = {'K': '#3b3a44', '1': '#cfcfcd', '2': '#aeaeb1', '3': '#8d8d94', '4': '#6f6f79', 'T': '#595963', 'S': '#c4c4c3', 's': '#a7a7ab', 't': '#898991',
    'u': '#6b6b75', 'k': '#34323b', 'F': '#efebe2', 'f': '#cdc9c3', 'g': '#a09ca0', 'e': '#1c1c28', 'E': '#ffffff', 'n': '#2a2834', 'L': '#d9d5ce', 'l': '#a19da0',
    'm': '#74717a', 'H': '#1a181f', 'h': '#dcc797', 'j': '#ad8c5d', 'J': '#63492f'}
BLACK = {'K': '#1b1618', '1': '#7a645a', '2': '#5e4b46', '3': '#483a39', '4': '#362c2e', 'T': '#292123', 'S': '#6b5850', 's': '#54443f', 't': '#413536',
    'u': '#30282a', 'k': '#171315', 'F': '#4a3c3b', 'f': '#392f30', 'g': '#292224', 'e': '#0e0b0e', 'E': '#ece8de', 'n': '#120e11', 'L': '#4a3c3b', 'l': '#332a2b',
    'm': '#251e20', 'H': '#100d0f', 'h': '#d6bd88', 'j': '#a48153', 'J': '#57402a'}
# In the order of `breeds` in creatures.yaml: wild, white, faced (white with a black face), grey, black.
FLOCK = [WILD, WHITE, FACED, GREY, BLACK]
LAMB = [dict(WILD, S='#f1f0e2', s='#d6d3c2', t='#aba191', u='#857b6c'), WHITE, FACED, GREY, BLACK]
# The game's sun makes a drawn colour a third brighter (measured on a shot at noon: x1.38 red, 1.36 green, 1.33 blue): the
# light tones are drawn that much darker, else a white fleece is one white blot by day.
SUN = (1.38, 1.36, 1.33)
def day(p, k=0.94):
    """The palette as the sheets take it: by day it shows as the one picked here."""
    out = {}
    for ch, h in p.items():
        c = [int(h[i:i + 2], 16) for i in (1, 3, 5)]
        t = min(1.0, max(c) / 150.0)      # the dark lines stay as they are
        out[ch] = '#%02x%02x%02x' % tuple(round(v / (1 + (s * k - 1) * t)) for v, s in zip(c, SUN))
    return out
