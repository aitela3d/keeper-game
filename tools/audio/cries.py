"""Живые голоса дневных чудищ: замедленные записи зверей и птиц (CC0). Подключается из beast_voices.py."""
from voice import *
PEACOCK, CAMEL, CAMEL2, DONKEY, BEAR, BEAR2, SHEEP, GROWL = 'peacock-scream/peacockscream.flac', 'camel-groan/x/flac/camel_01.flac', 'camel-groan/x/flac/camel_02.flac', 'donkey-bray/donkey_bray_-_starninjas_0.ogg', 'bear-growls/x/flac/bear_01.flac', 'bear-growls/x/flac/bear_02.flac', 'sheep-baa/sheep_baa.flac', 'dog-growl/dog-growl.ogg'
PEN = 'penguin-sounds/x/flac/penguin_0%d.flac'; GOR = 'gorilla-sounds/x/flac/gorilla_%s.flac'; BEAST = 'monster-or-beast-sounds/x/Monsters or Beasts/%s.wav'; ANIMAL = 'animal-or-beast-sounds/x/Beast or Animal/%s.wav'; CC = '80-cc0-creature-sfx/x/%s.ogg'; CD = '80-cc0-creture-sfx-2/x/%s.ogg'; ROAR = 'cc0-deep-monster-roar/monster_roar.wav'; GHOST = 'ghost-breath/ghostbreath.flac'
sink = lambda k: (lambda u: 1 - k * u)          # крик сползает вниз
arch = lambda k: (lambda u: 1 + k * np.sin(np.pi * u))  # поднимается и опускается
def day():
    # Колокол под водой и протяжная песня, как у кита.
    for i, (p, k) in enumerate(((.24, .22), (.20, -.18))): CRY['d1_call_%d' % (i + 1)] = (lambda p=p, k=k: lay(5.2, (swell(take(PEACOCK, 0, None, p, arch(k)), .8, .9), .2, 1), (swell(take(PEACOCK, 0, None, p * .749, arch(k)), .9, .9), .5, .55)), .45, -14)
    CRY['d1_hurt'] = (lambda: take(PEACOCK, .1, .7, .42, sink(.45)), .8, -13); CRY['d1_death'] = (lambda: swell(take(PEACOCK, 0, None, .22, sink(.6)), .2, 1.2), .6, -14)
    # Рык на выдохе через жабры.
    for i, (s, p) in enumerate((('snarl_03', .52), ('snarl_01', .46))): CRY['d2_call_%d' % (i + 1)] = (lambda s=s, p=p: lay(3.4, (swell(take(GOR % s, 0, None, p, sink(.25)), .25, .7), .1, 1), (take(GROWL, 0, None, .38, sink(.2)), .3, .5)), .5, -12)
    CRY['d2_hurt'] = (lambda: take(GOR % 'roar', 0, 1.0, .62, sink(.3)), .5, -12); CRY['d2_death'] = (lambda: swell(take(GOR % 'snarl_03', 0, None, .42, sink(.55)), .1, 1.2), .5, -13)
    # Гулкий зов и щелчки клюва.
    for i, p in enumerate((.30, .25)): CRY['d3_call_%d' % (i + 1)] = (lambda i=i, p=p: lay(3.6, (swell(take(PEN % (1 + i), 0, None, p, arch(-.15)), .2, .4), .05, 1), (swell(take(PEN % (2 - i), 0, None, p * .84, sink(.3)), .2, .6), 1.55, .75)), .55, -13)
    CRY['d3_hurt'] = (lambda: take(PEN % 1, 0, None, .48, sink(.4)), .7, -12); CRY['d3_death'] = (lambda: swell(take(PEN % 2, 0, None, .17, sink(.55)), .1, 1.0), .6, -13)
    # Утробный стон.
    for i, (a, b, p) in enumerate(((.1, 1.7, .46), (1.4, 3.2, .40))): CRY['d4_call_%d' % (i + 1)] = (lambda a=a, b=b, p=p: lay(4.6, (swell(take(CAMEL, a, b, p, arch(.12)), .4, .8), 0, 1), (swell(take(CAMEL, a, b, p * .5, arch(.12), 50, 1500)[:int(4.2 * SR)], .5, .9), .2, .5)), .4, -13)
    CRY['d4_hurt'] = (lambda: take(CAMEL, .3, 1.1, .66, sink(.4)), .5, -12); CRY['d4_death'] = (lambda: swell(take(CAMEL, 1.0, 2.7, .42, sink(.6)), .1, 1.4), .5, -13)
    # Рёв на вдохе и выдохе.
    CRY['d5_call'] = (lambda: lay(5.0, (take(DONKEY, .1, 1.45, .36, sink(.15)), 0, 1), (take(DONKEY, .1, 1.45, .27, sink(.15)), .1, .4)), .45, -13)
    CRY['d5_hurt'] = (lambda: take(DONKEY, .55, 1.4, .5, sink(.35)), .6, -12); CRY['d5_death'] = (lambda: swell(take(DONKEY, .5, 1.45, .25, sink(.55)), .1, 1.3), .6, -13)
def day_far():
    distant('d1_far_1', take(PEACOCK, 0, None, .19, arch(.2))); distant('d2_far_1', take(GOR % 'snarl_03', 0, None, .36, arch(.15))); distant('d3_far_1', lay(5, (take(PEN % 1, 0, None, .22, arch(-.2)), 0, 1), (take(PEN % 2, 0, None, .19, sink(.2)), 2.5, .8)))
    distant('d4_far_1', take(CAMEL, .4, 2.6, .38, arch(.15))); distant('d5_far_1', take(DONKEY, .1, 1.45, .28, sink(.2)))
