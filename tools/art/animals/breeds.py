"""The hens' and roosters' colours: the same frames in other palettes (letters -> colours), the speckled one with bars."""
import hen, rooster
H = {  # the hen: the letters K outline, h breast light, w lightest, B body, b body shade, d wing and tail, t tail dark
 'red': {},
 'wild': {'h': '#c9a04a', 'w': '#e6c878', 'B': '#7d5a38', 'b': '#5c3f28', 'd': '#43301f', 't': '#2e2118', 'K': '#1e1610'},
 'white': {'h': '#ffffff', 'w': '#ffffff', 'B': '#ece6da', 'b': '#cfc6b8', 'd': '#b3a99c', 't': '#968c82', 'K': '#3a322e'},
 'black': {'h': '#4a4c5c', 'w': '#6a7084', 'B': '#343542', 'b': '#262732', 'd': '#1f3a38', 't': '#182826', 'K': '#0e0e12'},
 'speckled': {'h': '#e4e2de', 'w': '#ffffff', 'B': '#a9a8a8', 'b': '#6d6d72', 'd': '#55555c', 't': '#3a3a42', 'K': '#1c1c20'},
}
R = {  # the rooster: O o w neck and wing, c wing edge, D k breast, G g tail
 'red': {'O': '#d9772c', 'o': '#b35420', 'w': '#f0ac54', 'c': '#7a3216', 'D': '#8a3a1c', 'k': '#5e2814', 'G': '#2f5a48', 'g': '#4a8468'},
 'wild': {},
 'white': {'O': '#f4efe4', 'o': '#d8d0c2', 'w': '#ffffff', 'c': '#b8aea0', 'D': '#e2dacd', 'k': '#b8aea0', 'G': '#d8d0c4', 'g': '#f6f2ea', 'K': '#3a322e'},
 'black': {'O': '#3c3e50', 'o': '#2b2c3a', 'w': '#5c6078', 'c': '#1e1f28', 'D': '#23242e', 'k': '#191a20', 'G': '#1f4a44', 'g': '#34706a', 'K': '#0c0c10'},
 'speckled': {'O': '#c9c7c4', 'o': '#8a8a8e', 'w': '#f0eeea', 'c': '#5c5c62', 'D': '#77777c', 'k': '#4c4c54', 'G': '#5a5a62', 'g': '#96969c', 'K': '#1c1c20'},
}
def bars(rows, light, dark, on):
    """Speckles: every other pixel of the letters `on` the other shade."""
    out = []
    for y, r in enumerate(rows):
        out.append(''.join((dark if (x + y) % 2 else light) if c in on else c for x, c in enumerate(r)))
    return out
def hen_of(b, f):
    p = dict(hen.PAL); p.update(H[b]); return (bars(f, 'h', 'b', 'Bb') if b == 'speckled' else f), p
def rooster_of(b, f):
    p = dict(rooster.PAL); p.update(R[b]); return (bars(f, 'O', 'o', 'Oo') if b == 'speckled' else f), p
SHOW = []
for b in H:
    f, p = hen_of(b, hen.REST); SHOW.append((b, f, p))
    f, p = hen_of(b, hen.S); SHOW.append(('', f, p))
    f, p = rooster_of(b, rooster.REST); SHOW.append(('', f, p))
    f, p = rooster_of(b, rooster.S); SHOW.append(('', f, p))
COLS = 8; PLAYER = False
