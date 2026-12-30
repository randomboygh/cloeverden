"""The colours of the animals: for each its inks by letter, for each coat where it has several. "k" is always the outline.

The game's sun lights a picture by about a third at noon (measured on a shot: 1.38 red, 1.36 green, 1.33 blue), so that a pale
coat would be one white blot: those of the cattle, the horses, the sheep (`day`) and the birds of the flocks (`tone`) are
written here as they are to look by day and drawn that much darker. The others are written as they are drawn.
"""
SUN = (1.38, 1.36, 1.33)


def read(text):
    return {pair[0]: "#" + pair[2:] for pair in text.split()}


# The wolf: D, d, m, l the fur from dark to light, w the white, y the eye, o, n the muzzle and the nose, P, p the mouth.
WOLVES = {
    "grey": read(
        "k=17151a D=373a45 d=5a5f6b l=bab9b3 m=8b8f97 n=0b0a0e o=bd8f60 P=8f2f35 p=d65a54 t=ffffff w=ece6d6 y=f5b52e"
    ),
    "black": read(
        "k=0f0e13 D=1f2027 d=31333d l=686b76 m=4a4d59 n=0b0a0e o=5a4a44 P=8f2f35 p=d65a54 t=ffffff w=9a9a9e y=f5b52e"
    ),
    "brown": read(
        "k=1a1412 D=41302a d=6b4d3a l=c9a97f m=a07a55 n=0b0a0e o=cf8f4f P=8f2f35 p=d65a54 t=ffffff w=efe0c4 y=f5c33e"
    ),
    "white": read(
        "k=2c2a30 D=b3b1ad d=cfccc4 l=f0ede5 m=e2dfd6 n=0b0a0e o=d8bd96 P=8f2f35 p=d65a54 t=ffffff w=ffffff y=e8a020"
    ),
}

# The dog and its pup, by the coat of the wolf they come of: the wolf's letters, y the eye, r the collar.
DOGS = {
    "grey": read("k=17151a D=4a4d57 d=6d727c m=a3a29f l=cfc9bb w=f0eada y=100d12 n=0b0a0e P=8f2f35 p=d65a54 t=ffffff r=b8322e B=7a5f44 b=a88a64"),
    "black": read("k=0f0e13 D=26252c d=36353e m=4c4850 l=b07a48 w=d9a468 y=0a090c n=060508 P=8f2f35 p=d65a54 t=ffffff r=b8322e B=7a5f44 b=a88a64"),
    "brown": read("k=1f120d D=8a4a22 d=ac6430 m=c98444 l=e6bb80 w=f6e6c8 y=140c0a n=0f0a0a P=8f2f35 p=d65a54 t=ffffff r=2f6f8f B=7a5f44 b=a88a64"),
    "white": read("k=2c2a30 D=a59d8e d=b9b1a2 m=c4bcac l=cdc6b7 w=dcd6c9 y=141218 n=0b0a0e P=8f2f35 p=d65a54 t=ffffff r=b8322e B=7a5f44 b=a88a64"),
}

# The horse and the foal: s, 1-4 the coat from light to dark, T, t the mane and the tail, C, c, F the head, x the ears, E, e the eye,
# p, n, q the muzzle, L, l the legs, H the hooves.
HORSES = {
    "wild": read(
        "k=1b181d 1=d9b98a 2=c4a072 3=9c7c56 4=74593f a=7a4227 b=e0b860 C=d9b98a c=c4a072 E=ffffff e=0d0b10 F=d9b98a "
        "G=262026 H=3c333a L=5a463a l=46362e m=332822 n=2a1f1e P=ece0c6 p=ece0c6 q=d0bf9f s=d9b98a T=352822 t=4a382e "
        "v=9c7c56 x=c4a072 y=c98d7a Z=9a4a4e"
    ),
    "bay": read(
        "k=1b181d 1=a4603a 2=8a4a2e 3=6a3624 4=4a271c a=7a4227 b=e0b860 C=a4603a c=8a4a2e E=ffffff e=0d0b10 F=a4603a "
        "G=262026 H=3c333a L=33262a l=241b1f m=1a1418 n=120d10 P=6a463a p=5a3a30 q=46302a s=a4603a T=241b1f t=33262a "
        "v=6a3624 x=8a4a2e y=c98d7a Z=9a4a4e"
    ),
    "chestnut": read(
        "k=1b181d 1=cf8145 2=b5673a 3=8f4c2c 4=683522 a=7a4227 b=e0b860 C=cf8145 c=b5673a E=ffffff e=0d0b10 F=f4efe6 "
        "G=262026 H=3c333a L=f4efe6 l=ddd6cb m=b3aca8 n=4a2c2a P=e3b49e p=e3b49e q=c48f7c s=cf8145 T=cc9c60 t=efc98e "
        "v=8f4c2c x=b5673a y=c98d7a Z=9a4a4e"
    ),
    "pinto": read(
        "k=1b181d 1=f4efe6 2=ddd6cb 3=b3aca8 4=8a8488 a=cf8145 b=b5673a C=cf8145 c=8f4c2c E=ffffff e=0d0b10 F=f4efe6 "
        "G=262026 H=3c333a L=f4efe6 l=ddd6cb m=b3aca8 n=4a2c2a P=e3b49e p=e3b49e q=c48f7c s=f4efe6 T=43261c t=5a3426 "
        "v=8f4c2c x=b5673a y=c98d7a Z=9a4a4e"
    ),
    "grey": read(
        "k=1b181d 1=c6c5cb 2=a9a8b1 3=85848f 4=66656f a=7a4227 b=e0b860 C=c6c5cb c=a9a8b1 E=ffffff e=0d0b10 F=c6c5cb "
        "G=262026 H=3c333a L=8a8993 l=706f79 m=565560 n=1a181c P=8a8690 p=7a7680 q=64606a s=c6c5cb T=cfccd2 t=f2f0f0 "
        "v=85848f x=a9a8b1 y=c98d7a Z=9a4a4e"
    ),
    "black": read(
        "k=1b181d 1=4d4954 2=3b3742 3=2b2831 4=201d25 a=7a4227 b=e0b860 C=4d4954 c=3b3742 E=ffffff e=0d0b10 F=4d4954 "
        "G=262026 H=3c333a L=3b3742 l=2b2831 m=201d25 n=0f0d11 P=6d6874 p=5d5864 q=45414b s=4d4954 T=19171d t=26232b "
        "v=2b2831 x=3b3742 y=c98d7a Z=9a4a4e"
    ),
}

# The donkey and its foal: the horse's letters, X the inside of the ears, W, w the pale ring of the eye and the belly, S the stripe
# over the shoulders.
DONKEYS = {
    "wild": read(
        "k=1b181d s=a89c90 1=a89c90 2=918579 3=70665f 4=564e4b C=a89c90 c=918579 S=4a4140 T=352d2f t=4a4140 x=70665f X=d8b8a4 "
        "W=ece4d6 w=d9cfc0 E=ffffff e=0d0b10 L=c4bab0 l=a0968e m=766d69 H=3c333a G=262026 p=e4dacb q=bfb3a6 n=3a3032 v=70665f Z=9a4a4e"
    ),
    "brown": read(
        "k=1b181d s=94694a 1=94694a 2=7c553b 3=5e3f2e 4=482f25 C=94694a c=7c553b S=3a2620 T=2c1f1e t=432e27 x=5e3f2e X=d0a48c "
        "W=ecdcc4 w=d6c0a2 E=ffffff e=0d0b10 L=a47c5c l=7f5d46 m=5a4236 H=3c333a G=262026 p=e6d4ba q=c0a88c n=33262a v=5e3f2e Z=9a4a4e"
    ),
    "dark": read(
        "k=1b181d s=5a4c48 1=5a4c48 2=483c3b 3=352c2e 4=292326 C=5a4c48 c=483c3b S=251e21 T=1e191c t=2d2528 x=352c2e X=b08a7c "
        "W=dccdb8 w=b8a48e E=ffffff e=0d0b10 L=4c4040 l=3a3032 m=2a2326 H=3c333a G=262026 p=d4c4ae q=a8967f n=241c1f v=352c2e Z=9a4a4e"
    ),
    "white": read(
        "k=1b181d s=eeeae2 1=eeeae2 2=d6d0c6 3=aea7a0 4=8a8480 C=eeeae2 c=d6d0c6 S=d6d0c6 T=aea7a0 t=d0c8bc x=c8c0b6 X=e4b4a4 "
        "W=fbf8f2 w=eeeae2 E=ffffff e=0d0b10 L=e4ded4 l=c4bcb2 m=9a928c H=5a4e50 G=3c333a p=e8bfae q=c89c8c n=6a4a48 v=aea7a0 Z=9a4a4e"
    ),
}

# The gear of the horse, over any coat: the saddle (5, 6 the seat, 7, 8 the cloth, 9 the girth), the bridle (0) and the bags
# (+, * the roll, / % $ the bags).
GEAR = read("6=623620 8=ad904d 9=412519 5=824d2e 7=8e3832 0=4c291c /=886c45 $=6c5331 %=4f3821 +=627855 *=4b6140")

# The trifle in the raven's beak, from light to dark.
CATCH = read("A=ffe9b0 a=e0a848 d=8a5a24")

# The cow and the calf: s, 1-4 the coat, W, w, V its other fur, C, F, c the head, h, j the horns, x, y the ears, E, e the eye, p, P, n, q
# the muzzle, u, U the udder, L, l the legs, H the hooves, T, t the tuft of the tail.
CATTLE = {
    "wild": read(
        "k=1b181d 1=a5633c 2=8a4d30 3=693725 4=49271d a=a5633c b=8a4d30 C=8a4d30 c=693725 d=49271d E=ffffff e=0d0b10 "
        "F=a5633c f=8a4d30 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=4d2f27 l=3c241f m=2c1a18 n=120d10 P=57464a p=e0cba9 "
        "q=c0a67f s=a5633c T=261817 t=33201d U=cc8078 u=efaa9e V=3f231c v=49271d W=6d3a28 w=532d21 x=693725 y=d9958a "
        "Z=9a4a4e"
    ),
    "pied": read(
        "k=1b181d 1=fbf7ee 2=e9e3d8 3=c5bfba 4=97929a a=4d4954 b=38353f C=4d4954 c=38353f d=1f1d25 E=ffffff e=0d0b10 "
        "F=fbf7ee f=e9e3d8 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=fbf7ee l=d9d3c9 m=a39ea3 n=5d2f35 P=efb3a4 p=efb3a4 "
        "q=d98f84 s=fbf7ee T=b9b3b0 t=e9e3d8 U=cc8078 u=efaa9e V=8d8890 v=2a2730 W=4d4954 w=38353f x=38353f y=d9958a "
        "Z=9a4a4e"
    ),
    "red_pied": read(
        "k=1b181d 1=fbf7ee 2=e9e3d8 3=c5bfba 4=97929a a=bd6a40 b=a05231 C=bd6a40 c=a05231 d=5c2b1e E=ffffff e=0d0b10 "
        "F=fbf7ee f=e9e3d8 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=fbf7ee l=d9d3c9 m=a39ea3 n=5d2f35 P=efb3a4 p=efb3a4 "
        "q=d98f84 s=fbf7ee T=b9b3b0 t=e9e3d8 U=cc8078 u=efaa9e V=a99b96 v=7e3c26 W=bd6a40 w=a05231 x=a05231 y=d9958a "
        "Z=9a4a4e"
    ),
    "fawn": read(
        "k=1b181d 1=e8bd8f 2=d4a273 3=b38258 4=8a6043 a=e8bd8f b=d4a273 C=d4a273 c=b38258 d=8a6043 E=ffffff e=0d0b10 "
        "F=e8bd8f f=d4a273 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=d4a273 l=b38258 m=8a6043 n=120d10 P=57464a p=e0cba9 "
        "q=c0a67f s=e8bd8f T=4f352b t=6b4837 U=cc8078 u=efaa9e V=8a6043 v=8a6043 W=d4a273 w=b38258 x=b38258 y=d9958a "
        "Z=9a4a4e"
    ),
    "belted": read(
        "k=1b181d 1=4d4954 2=38353f 3=2a2730 4=1f1d25 a=fbf7ee b=e9e3d8 C=4d4954 c=38353f d=97929a E=ffffff e=0d0b10 "
        "F=4d4954 f=38353f G=262026 H=3c333a h=f1e4c0 j=cdb27c L=38353f l=2a2730 m=1f1d25 n=141116 P=6d5c60 p=8d7a7c "
        "q=6d5c60 s=4d4954 T=38353f t=5d5864 U=cc8078 u=efaa9e V=201e26 v=2a2730 W=5d5864 w=4a4651 x=38353f y=d9958a "
        "Z=9a4a4e"
    ),
}

# The bull, in the same letters.
BULLS = {
    "wild": read(
        "k=1b181d 1=54443f 2=3d3130 3=2e2526 4=211a1c a=54443f b=3d3130 C=54443f c=3d3130 d=211a1c E=ffffff e=0d0b10 "
        "F=6b4c3e f=54443f G=262026 H=3c333a h=f1e4c0 j=cdb27c L=2e2526 l=241c1e m=1a1416 n=120d10 P=57464a p=e0cba9 "
        "q=c0a67f s=a5704a T=1a1416 t=241c1e V=1a1416 v=2e2526 W=54443f w=3d3130 x=3d3130 y=d9958a Z=9a4a4e"
    ),
    "pied": read(
        "k=1b181d 1=fbf7ee 2=e9e3d8 3=c5bfba 4=97929a a=4d4954 b=38353f C=4d4954 c=38353f d=1f1d25 E=ffffff e=0d0b10 "
        "F=fbf7ee f=e9e3d8 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=fbf7ee l=d9d3c9 m=a39ea3 n=5d2f35 P=efb3a4 p=efb3a4 "
        "q=d98f84 s=fbf7ee T=b9b3b0 t=e9e3d8 V=8d8890 v=2a2730 W=4d4954 w=38353f x=38353f y=d9958a Z=9a4a4e"
    ),
    "red_pied": read(
        "k=1b181d 1=fbf7ee 2=e9e3d8 3=c5bfba 4=97929a a=bd6a40 b=a05231 C=bd6a40 c=a05231 d=5c2b1e E=ffffff e=0d0b10 "
        "F=fbf7ee f=e9e3d8 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=fbf7ee l=d9d3c9 m=a39ea3 n=5d2f35 P=efb3a4 p=efb3a4 "
        "q=d98f84 s=fbf7ee T=b9b3b0 t=e9e3d8 V=a99b96 v=7e3c26 W=bd6a40 w=a05231 x=a05231 y=d9958a Z=9a4a4e"
    ),
    "fawn": read(
        "k=1b181d 1=e8bd8f 2=d4a273 3=b38258 4=8a6043 a=e8bd8f b=d4a273 C=d4a273 c=b38258 d=8a6043 E=ffffff e=0d0b10 "
        "F=e8bd8f f=d4a273 G=262026 H=3c333a h=f1e4c0 j=cdb27c L=d4a273 l=b38258 m=8a6043 n=120d10 P=57464a p=e0cba9 "
        "q=c0a67f s=e8bd8f T=4f352b t=6b4837 V=8a6043 v=8a6043 W=d4a273 w=b38258 x=b38258 y=d9958a Z=9a4a4e"
    ),
    "belted": read(
        "k=1b181d 1=4d4954 2=38353f 3=2a2730 4=1f1d25 a=fbf7ee b=e9e3d8 C=4d4954 c=38353f d=97929a E=ffffff e=0d0b10 "
        "F=4d4954 f=38353f G=262026 H=3c333a h=f1e4c0 j=cdb27c L=38353f l=2a2730 m=1f1d25 n=141116 P=6d5c60 p=8d7a7c "
        "q=6d5c60 s=4d4954 T=38353f t=5d5864 V=201e26 v=2a2730 W=5d5864 w=4a4651 x=38353f y=d9958a Z=9a4a4e"
    ),
}

# The ewe and the ram: 1-4, T the wool from light to dark, S, s, t the shorn skin, F, f, g the face, E, e the eye, n the nose, L, l the legs,
# H the hooves, h, j, J the horns.
SHEEP = {
    "wild": read(
        "k=43352f 1=d2b189 2=b7957b 3=9a7b6e 4=7d625a E=b9d6ea e=1f1f2e F=f1f0e2 f=cfccb9 g=a79d8c H=17151a h=d9c08c "
        "J=5f452c j=ab8652 L=d8d5c4 l=a69c8b m=776b5d n=26263c S=dcc6a4 s=c3a88b T=5e4a47 t=a48975"
    ),
    "white": read(
        "k=4c3f3c 1=fdfaf0 2=ece5d7 3=d0c6b8 4=ab9f95 E=ffffff e=1f1c28 F=f8e8d8 f=dfc7b4 g=b89a8a H=2c2226 h=ead6a6 "
        "J=7d6040 j=c2a16a L=ecdccb l=b7a291 m=8d7a70 n=3d2f36 S=f8f2e6 s=e3d9ca T=8d8078 t=c4b8a9"
    ),
    "faced": read(
        "k=1f1a20 1=fdfaf0 2=ece5d7 3=d0c6b8 4=ab9f95 E=ece8de e=0f0c12 F=51464c f=3e353c g=2c262d H=121015 h=ead6a6 "
        "J=7d6040 j=c2a16a L=51464c l=362e35 m=292329 n=17121a S=f8f2e6 s=e3d9ca T=8d8078 t=c4b8a9"
    ),
    "grey": read(
        "k=34323b 1=cfcfcd 2=aeaeb1 3=8d8d94 4=6f6f79 E=ffffff e=1c1c28 F=efebe2 f=cdc9c3 g=a09ca0 H=1a181f h=dcc797 "
        "J=63492f j=ad8c5d L=d9d5ce l=a19da0 m=74717a n=2a2834 S=c4c4c3 s=a7a7ab T=595963 t=898991"
    ),
    "black": read(
        "k=171315 1=7a645a 2=5e4b46 3=483a39 4=362c2e E=ece8de e=0e0b0e F=4a3c3b f=392f30 g=292224 H=100d0f h=d6bd88 "
        "J=57402a j=a48153 L=4a3c3b l=332a2b m=251e20 n=120e11 S=6b5850 s=54443f T=292123 t=413536"
    ),
}

# The lamb, in the same letters.
LAMBS = {
    "wild": read(
        "k=43352f E=b9d6ea e=1f1f2e F=f1f0e2 f=cfccb9 g=a79d8c H=17151a L=d8d5c4 l=a69c8b n=26263c S=f1f0e2 s=d6d3c2 "
        "t=aba191"
    ),
    "white": read(
        "k=4c3f3c E=ffffff e=1f1c28 F=f8e8d8 f=dfc7b4 g=b89a8a H=2c2226 L=ecdccb l=b7a291 n=3d2f36 S=f8f2e6 s=e3d9ca "
        "t=c4b8a9"
    ),
    "faced": read(
        "k=1f1a20 E=ece8de e=0f0c12 F=51464c f=3e353c g=2c262d H=121015 L=51464c l=362e35 n=17121a S=f8f2e6 s=e3d9ca "
        "t=c4b8a9"
    ),
    "grey": read(
        "k=34323b E=ffffff e=1c1c28 F=efebe2 f=cdc9c3 g=a09ca0 H=1a181f L=d9d5ce l=a19da0 n=2a2834 S=c4c4c3 s=a7a7ab "
        "t=898991"
    ),
    "black": read(
        "k=171315 E=ece8de e=0e0b0e F=4a3c3b f=392f30 g=292224 H=100d0f L=4a3c3b l=332a2b n=120e11 S=6b5850 s=54443f "
        "t=413536"
    ),
}

# The doe, the buck and the kid: 1-3 the coat from light to dark, D the stripe along the back, a, b, c the forequarters, w the belly, C, c
# the head, F the muzzle's blaze, x, y the ears, E, e the eye, n, q the nose and the mouth, B the beard, h, j the horns, L, l, m the
# legs, H, G the hooves, T, t the tail, u, U the udder.
GOATS = {
    "wild": read(
        "k=1d1816 1=b99a74 2=9c7d5b 3=7c6048 4=5e4838 a=a78560 b=8a6a4c c=6b5140 D=4a382e w=e2d2b4 C=a78560 F=d9c29c x=8a6a4c "
        "y=d9a08c E=ffffff e=14100f n=2a1f1e q=c4a67f B=7c6048 h=a39a86 j=6f6658 L=5a4638 l=463529 m=342720 H=2a2324 G=1d1a1b "
        "T=4a382e t=e2d2b4 u=efaa9e U=cc8078 Z=9a4a4e s=b99a74"
    ),
    "white": read(
        "k=3a322f 1=fbf6ea 2=e8dfd0 3=c9bdb0 4=a3978f a=fbf6ea b=e8dfd0 c=c9bdb0 D=fffdf6 w=fbf6ea C=fbf6ea F=fffdf6 x=e8dfd0 "
        "y=eeb0a0 E=ffffff e=1a1618 n=a8685e q=e6b5a4 B=d8ccbc h=cdbb98 j=94815f L=e8dfd0 l=c4b8ab m=9d928a H=54483f G=3a322f "
        "T=fbf6ea t=e8dfd0 u=efaa9e U=cc8078 Z=9a4a4e s=fbf6ea"
    ),
    "brown": read(
        "k=1c1413 1=b06a3c 2=94522d 3=713c24 4=54301f a=b06a3c b=94522d c=713c24 D=2c1f1e w=713c24 C=b06a3c F=5a3324 x=2f2221 "
        "y=d08a78 E=ffffff e=0e0b0c n=120e10 q=4a3532 B=94522d h=b3a68c j=776a56 L=33262a l=261c1f m=1c1518 H=171215 G=120e10 "
        "T=2c1f1e t=2c1f1e u=e59c90 U=b86e66 Z=9a4a4e s=b06a3c"
    ),
    "black": read(
        "k=121014 1=504a53 2=3d3841 3=2d2931 4=221f26 a=504a53 b=3d3841 c=2d2931 D=2a262e w=6a6068 C=504a53 F=e9e2d6 x=e9e2d6 "
        "y=d9a08c E=ffffff e=0c0a0e n=2a2428 q=cfc4b6 B=6a6068 h=b9ae98 j=7a705f L=3d3841 l=2d2931 m=221f26 H=1a171c G=141216 "
        "T=2a262e t=e9e2d6 u=d99088 U=a8645e Z=9a4a4e s=504a53"
    ),
    "pinto": read(
        "k=1e191a 1=f8f1e3 2=e3d9c9 3=c1b5a8 4=978c84 a=7a4a30 b=613825 c=4a2b1e D=f8f1e3 w=f8f1e3 C=7a4a30 F=f3e8d6 x=613825 "
        "y=d99a88 E=ffffff e=0e0b0c n=3a2826 q=d9b8a0 B=94603c h=b8ab90 j=7d705a L=efe6d8 l=c9beb0 m=9b9088 H=33292a G=241d1e "
        "T=f8f1e3 t=e3d9c9 u=efaa9e U=cc8078 Z=9a4a4e s=f8f1e3"
    ),
}

# The sow, the hog and the piglet: s, 1-3 the coat from light to dark, a, b, c its dark patches, w, W, V the white belt (w the tusks too), d the
# bristles along the hog's back, C, c the head, x, y the ears, E, e the eye, o, O, n the snout, q the mouth, L, l, m the legs, H, G the
# hooves, t the tail, u, U the teats, D, B the earth it throws up as it roots.
PIGS = {
    "pink": read(
        "k=3b1f22 s=ffd3c4 1=f6b8a8 2=e09a8c 3=bd7770 a=f6b8a8 b=e09a8c c=bd7770 w=fff6e4 d=c98578 C=f8bfb0 c=dc9488 x=d5827a y=b9655f "
        "E=ffffff e=160e10 o=f09a90 O=dd7f78 n=7a3438 q=b0605c L=e8a596 l=cb8278 m=a9665f H=6a4a48 G=513838 t=cf7c74 u=f0a096 U=cf8078 Z=8a3a40 D=5a3a28 B=8a5f3e"
    ),
}
PIGS["spotted"] = dict(PIGS["pink"], **read("s=fbe3d6 1=f3cfc0 2=dcb0a2 3=b78a80 a=524a50 b=3f383f c=302a31 C=f5d2c4 c=d9aa9c x=4a4248 y=6b5257 L=ecc3b4 l=cc9d90 t=b06f68 d=5a4a4c"))
PIGS["black"] = dict(PIGS["pink"], **read("k=100e12 s=5a525a 1=474149 2=39343c 3=2a262d a=474149 b=39343c c=2a262d d=242026 C=4d464f c=37323a x=332e36 y=6b4a50 "
    "o=b08086 O=8f666e n=1a1216 q=6b464c L=3d3840 l=2f2a32 m=242027 H=1c191f G=151317 t=7d7480 u=7a5a60 U=644a50"))
PIGS["ginger"] = dict(PIGS["pink"], **read("k=2a130d s=dc8a50 1=c4703a 2=a6582c 3=7f4022 a=c4703a b=a6582c c=7f4022 d=6b331c C=ca763e c=a1552a x=9a4e27 y=c07a62 "
    "o=d99078 O=bd725e n=54241d q=7e3c2c L=b2622f l=8c4925 m=6d381d H=3b2420 G=2e1c1a t=7f4022 u=d08a70 U=b06c56"))
PIGS["belted"] = dict(PIGS["black"], **read("w=f8efe4 W=ddd0c6 V=b3a59f"))
PIGS["wild"] = dict(PIGS["pink"], **read("k=1b1311 s=96785f 1=7d6250 2=664e41 3=4b3932 a=7d6250 b=664e41 c=4b3932 d=33272a C=82664f c=5f493c x=57423a y=8a5f54 "
    "o=b07c70 O=946258 n=3a2020 q=5a3634 L=54423a l=42332e m=332826 H=2a2224 G=211b1d t=3a2b28 u=a87c70 U=8a645a"))

# The hen: B, b, h the breast and the neck, t, d the wing and the tail, R the comb, Y, y the beak and the legs, e the eye.
HENS = {
    "wild": read("k=1e1610 B=7d5a38 b=5c3f28 d=43301f e=120c0a h=c9a04a R=d6402f t=2e2118 Y=eeb640 y=c08428"),
    "red": read("k=2a1712 B=bf6c32 b=96501f d=6e3519 e=120c0a h=e0a058 R=d6402f t=46231a Y=eeb640 y=c08428"),
    "white": read("k=3a322e B=ece6da b=cfc6b8 d=b3a99c e=120c0a h=ffffff R=d6402f t=968c82 Y=eeb640 y=c08428"),
    "black": read("k=0e0e12 B=343542 b=262732 d=1f3a38 e=120c0a h=4a4c5c R=d6402f t=182826 Y=eeb640 y=c08428"),
    "speckled": read("k=1c1c20 B=a9a8a8 b=6d6d72 d=55555c e=120c0a h=e4e2de R=d6402f t=3a3a42 Y=eeb640 y=c08428"),
}

# The rooster: O, o, w the neck and the back, c, D the breast, G, g the tail, R the comb, Y, y the beak and the legs, e the eye.
ROOSTERS = {
    "wild": read(
        "k=1d1a16 c=8a3f1e D=1f4038 e=120c0a G=2f6a44 g=4a9660 O=e2952e o=c06a26 R=d6402f w=f6c860 Y=eeb640 y=c08428"
    ),
    "red": read(
        "k=1d1a16 c=7a3216 D=8a3a1c e=120c0a G=2f5a48 g=4a8468 O=d9772c o=b35420 R=d6402f w=f0ac54 Y=eeb640 y=c08428"
    ),
    "white": read(
        "k=3a322e c=b8aea0 D=e2dacd e=120c0a G=d8d0c4 g=f6f2ea O=f4efe4 o=d8d0c2 R=d6402f w=ffffff Y=eeb640 y=c08428"
    ),
    "black": read(
        "k=0c0c10 c=1e1f28 D=23242e e=120c0a G=1f4a44 g=34706a O=3c3e50 o=2b2c3a R=d6402f w=5c6078 Y=eeb640 y=c08428"
    ),
    "speckled": read(
        "k=1c1c20 c=5c5c62 D=77777c e=120c0a G=5a5a62 g=96969c O=c9c7c4 o=8a8a8e R=d6402f w=f0eeea Y=eeb640 y=c08428"
    ),
}

CHICK = read("k=7a4a1c B=f6c644 b=d99a30 e=20140c h=ffe27a Y=f0a030 y=d08a28")
# The ostrich's chick: s, d, w its down and the specks in it, p the neck, o the beak, q the legs.
OSTRICH_CHICK = read("k=2a1f17 s=c2a06c d=5c4430 w=dcc79c p=b98a5c e=0c0a0e o=caa062 q=9a7354")
# The duckling: d the crown and the back, Y, y the bill, o the feet.
DUCKLING = read("k=33291c B=eccb58 d=6b5330 e=17110d Y=c4934a y=9a7440 o=c97a2c")

# The birds of the flocks: D, d, m, l the feathers from dark to light, W, w the white, H, h the neck, o, O the beak, r, R the legs, e, y the eye,
# c the crane's cap.
FLOCKS = {
    "goose": read(
        "k=1b1719 D=453c38 d=685c53 e=0f0c0e H=857463 h=a9977f l=b8ab9a m=8f8275 O=c2672c o=ec8d3a R=b5602a r=ec8d3a "
        "W=f7f2e6 w=ddd3c1"
    ),
    "crane": read(
        "k=17171c b=8d7f66 c=c8402f D=2c2f38 d=5d646e e=17171c H=2c2f38 l=adb5bc m=8b939c O=3f3a3a o=b9a98a R=2f2b2e "
        "r=4a4446 W=eef1f1 y=e8a23a"
    ),
    "swan": read("k=23232b D=737f96 d=8e9ab0 e=26242a l=c5cdda m=a9b4c6 O=26242a o=f0b52e R=26242a r=3a3640 w=dde2ea"),
}

# The birds of the land: their feathers by letter; E, e the eye, n or N the beak.
BIRDS = {
    "duck": read(
        "k=17131a B=2c2c38 b=3f5a94 C=5c3223 c=7d4730 E=ffffff e=0c0a0e f=cf7428 G=1f5733 g=2f7a45 V=837b72 v=a9a296 "
        "w=e6e0d2 Y=b57f22 y=e0a92c"
    ),
    # The duck herself: brown, the blue of her wing the drake's.
    "duck_hen": read(
        "k=1c1511 B=4a3526 b=3f5a94 C=6d4c33 c=8a6543 E=ffffff e=0c0a0e f=cf7428 G=5e432e g=80603f V=69492f v=94704a "
        "w=c4a479 Y=8a5a28 y=b57a35"
    ),
    "grouse": read("k=17131a B=23242f b=34374a E=ffffff e=0c0a0e l=a9abb4 n=4a4248 r=c33a35 u=3d5f9e v=6d5f58 w=dcdcd8"),
    "owl": read("k=17131a D=543a28 d=543a28 E=ffffff e=0c0a0e l=97704a m=775437 o=cf9a3c s=c9a070 w=e3cda4"),
    "crow": read("k=17131a B=24222b b=34323e E=ffffff e=0c0a0e G=66646c g=85838a n=625d68 s=a09ea4 u=575566"),
    "raven": read("k=120f16 B=1d1c27 b=2b2b3b E=ffffff e=0c0a0e n=4d4a55 N=7b7784 r=8c3b3b u=414a70 v=6672a6 t=363749"),
    "sparrow": read(
        "k=17131a c=7c6a60 D=46291d d=46291d E=ffffff e=0c0a0e l=a4653a m=7d4a2c N=4a4040 o=c28a6c v=b3a48f w=dccfb8"
    ),
    "tit": read(
        "k=17131a c=1d1f2b w=e6e3d6 y=d9b832 Y=a98a24 g=75813c b=5f7f9c B=34465c E=ffffff e=0c0a0e N=3a3436 "
        "o=6a6f7c d=34465c l=75813c"
    ),
    "robin": read(
        "k=17131a m=7d6443 D=54412c r=d2652a w=d6cdb9 g=9a958c E=ffffff e=0c0a0e N=3a3030 o=a5714e d=54412c "
        "l=9a958c"
    ),
    "bullfinch": read(
        "k=17131a c=1c1c26 B=24242f g=79808e r=c8503f w=dedbd2 E=ffffff e=0c0a0e N=3a363c o=7a5a50 d=24242f "
        "l=79808e"
    ),
    "goldfinch": read(
        "k=17131a c=1c1a20 B=26232a t=a9794a y=e3b92c r=bf332a w=e4dccb E=ffffff e=0c0a0e N=d9c3a2 o=b98a74 "
        "d=26232a l=a9794a"
    ),
}

# The fish: f, R the fins, l, s, m, r the scales, w the belly, g the head, E, e the eye; the butterfly.
FISH = {
    "cave_fish": read("k=3a2429 f=c98f8c l=cfada6 s=bb928e w=dcc6bd o=b8736f"),
    "perch": read("k=17131a D=3f5230 E=ffffff e=0c0a0e f=c9602f l=6f8545 m=93a05c s=8fa355 w=d9d3b4"),
    "roach": read("k=17131a E=ffffff e=0c0a0e f=bf4a35 l=66758a m=b4bcc2 s=8a98a8 w=dfe0dc"),
    "pike": read("k=17131a E=ffffff e=0c0a0e f=8a6a35 l=657a3c m=7d9049 s=a3ad62 w=d6d2a4"),
    "salmon": read("k=17131a D=38435a E=ffffff e=0c0a0e f=5a6478 l=64728a m=b0b5bd p=c08f86 s=8593a8 w=e2dfd8"),
    "cod": read("k=17131a D=5c4429 E=ffffff e=0c0a0e f=7a5c38 l=907044 m=a88a5a s=b0905c v=a08a68 w=dfd2ae"),
    "parrotfish": read("k=17131a E=ffffff e=0c0a0e l=2f9488 m=5fc4ae o=d0a050 p=c0608e s=4fb8a4 w=a8dcc4"),
    "catfish": read("k=17131a D=403b3a E=ffffff e=0c0a0e f=3a3638 l=57524f m=6a6460 s=77716c v=8d8478 w=aca598"),
    "burbot": read("k=17131a D=40321f E=ffffff e=0c0a0e f=5c4a2c l=7d683e m=8f7a4c s=a08a58 v=a08a58 w=d3c394"),
    "tench": read("k=17131a E=ffffff e=0c0a0e f=4f4a2a l=6b6c34 m=85813f o=b07a48 s=93914a w=c4b264"),
    "butterfly": read("k=4c444a c=3a3034 V=8f8884 v=cfc9c0 w=f4f1ea"),
    "spawning_sockeye": read("k=17131a E=ffffff e=0c0a0e g=6d7a3c R=74202a r=a8242a s=cf4238 w=cfc89a"),
    "roe_sockeye": read("k=17131a E=ffffff e=0c0a0e g=7a7c50 R=6a2c30 r=93373a s=b95a4a w=cfa088"),
    "spawning_atlantic": read("k=17131a E=ffffff e=0c0a0e g=8a6a34 R=5e3323 r=8a4a2a s=b8743a t=5a2820 w=d8b878"),
    "roe_atlantic": read("k=17131a E=ffffff e=0c0a0e g=7a6a4c R=544536 r=6f5c46 s=a08a68 t=4a3c30 w=dccfa8"),
    "spawning_pink": read("k=17131a E=ffffff e=0c0a0e g=76805e R=525c46 r=667058 s=c88a92 w=dcd8cc"),
    "roe_pink": read("k=17131a E=ffffff e=0c0a0e g=7a846a R=525c48 r=66705a s=9aa48c w=dcdcd0"),
}

# The far legs are darker: what each letter turns into there.
FAR = {"pig": {"1": "2", "2": "3", "w": "W", "W": "V", "L": "l", "l": "m", "H": "G"}, "goat": {"L": "l", "l": "m", "2": "3", "b": "c", "H": "G"}, "wolf": {"m": "d", "l": "d", "d": "D", "w": "m", "W": "m", "o": "d"}, "cattle": {"1": "3", "2": "3", "3": "4", "L": "l", "l": "m", "H": "G", "s": "3"}, "sheep": {"L": "l", "l": "m", "F": "f"}, "bird": {"r": "R"}}
# The same fur in the other colour of a spotted coat.
PATCH = {"1": "a", "s": "a", "2": "b", "3": "c", "4": "d"}
# How much of its colour a letter of the FLOCKS keeps: the outline and the eye all of it, the beak and the legs the most.
SHADE = 0.8
KEEPS = {"k": 1.0, "e": 1.0, "o": 0.9, "O": 0.9, "r": 0.9, "R": 0.9}


def day(inks, k=0.94):
    """The inks as they are drawn, to look by day as they are written; the dark ones stay as they are."""
    out = {}
    for letter, colour in inks.items():
        c = [int(colour[i:i + 2], 16) for i in (1, 3, 5)]
        t = min(1.0, max(c) / 150.0)
        out[letter] = "#%02x%02x%02x" % tuple(round(v / (1 + (s * k - 1) * t)) for v, s in zip(c, SUN))
    return out


def tone(inks):
    """The inks of a bird of the flocks as they are drawn."""
    out = {}
    for letter, colour in inks.items():
        k = KEEPS.get(letter, SHADE)
        out[letter] = "#%02x%02x%02x" % tuple(round(int(colour[i:i + 2], 16) * k) for i in (1, 3, 5))
    return out


def of(name, breed):
    """The inks animal `name` of coat `breed` is drawn in."""
    kind = name.split()[0]
    if kind in ("wolf", "wolf_pup"):
        return WOLVES[breed]
    if kind in ("dog", "dog_pup"):
        return DOGS[breed]
    if kind in ("horse", "foal"):
        return day(HORSES[breed])
    if kind in ("donkey", "donkey_foal"):
        return day(DONKEYS[breed])
    if kind in ("cow", "milked", "calf"):
        return day(CATTLE[breed])
    if kind == "bull":
        return day(BULLS[breed])
    if kind in ("sheep", "ram"):
        return day(SHEEP[breed])
    if kind == "lamb":
        return day(LAMBS[breed])
    if kind in ("goat", "buck", "kid"):
        return day(GOATS[breed])
    if kind in ("sow", "hog", "pigling"):
        return day(PIGS[breed])
    if kind == "ostrich_chick":
        return OSTRICH_CHICK
    if kind == "duckling":
        return DUCKLING
    if kind == "chick":
        return CHICK
    if kind in ("hen", "rooster"):
        return (HENS if kind == "hen" else ROOSTERS)[breed]
    if kind in FLOCKS:
        return tone(FLOCKS[kind])
    return BIRDS.get(kind) or FISH[name]
