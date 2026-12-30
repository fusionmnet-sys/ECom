"""Adds original sound to the videos in launch/videos. Usage: python3 tools/make-sound.py [number ...]

Every note and effect is calculated here, so there is no music license to clear.
Each video ends with the same two zips and a chord: the Tuckset sound."""
import glob, os, subprocess, sys, tempfile, wave
import numpy as np

R = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'launch', 'videos')
rng = np.random.default_rng(7)
T = lambda d: np.arange(int(d * R)) / R
fr = lambda m: 440 * 2 ** ((m - 69) / 12)


def ease_speed(n):  # speed of the drawn zipper: slow, fast, slow
    x = np.linspace(0, 1, n)
    return np.where(x < .5, 12 * x ** 2, 3 * (2 - 2 * x) ** 2) / 3


def low(x, hz):  # one pole low pass, run twice through a short window for speed
    a = np.exp(-2 * np.pi * hz / R)
    k = a ** np.arange(min(4000, int(R / hz * 3) + 8)); k *= (1 - a)
    return np.convolve(x, k)[:len(x)]


# ---- instruments -------------------------------------------------------------
_pl = {}
def pluck(m, d=1.1, bright=.5):  # plucked string (Karplus-Strong), worked out one period at a time
    key = (m, d, bright)
    if key not in _pl:
        n = max(2, int(R / fr(m))); b = rng.uniform(-1, 1, n); late = .5 - bright * .18
        for _ in range(int(3 - 2 * bright)): b = (b + np.roll(b, 1)) / 2
        out = []
        for _ in range(int(d * R / n) + 3):
            out.append(b); b = .996 * ((1 - late) * b + late * np.roll(b, 1))
        y = np.concatenate(out); y = np.interp(np.arange(int(d * R)) * (n + late) * fr(m) / R, np.arange(len(y)), y); y -= y.mean()  # stretched to the exact pitch
        _pl[key] = y / (abs(y).max() + 1e-9) * np.minimum(1, (len(y) - np.arange(len(y))) / (.06 * R))
    return _pl[key]


def marimba(m, d=.7):
    t, f = T(d), fr(m)
    return (np.sin(2 * np.pi * f * t) * np.exp(-6 * t) + .35 * np.sin(2 * np.pi * 3.93 * f * t) * np.exp(-16 * t) + .12 * np.sin(2 * np.pi * 9.2 * f * t) * np.exp(-40 * t)) * np.minimum(1, t / .002)


def whistle(m, d=.45):
    t = T(d); f = fr(m) * (1 + .006 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / .15))
    e = np.minimum(1, t / .03) * np.minimum(1, (d - t) / .07)
    return e * (np.sin(2 * np.pi * np.cumsum(f) / R) + .05 * low(rng.normal(0, 1, len(t)), 5000))


def bass(m, d=.42):
    t = T(d); return (np.sin(2 * np.pi * fr(m) * t) + .3 * np.sin(4 * np.pi * fr(m) * t)) * np.exp(-5 * t) * np.minimum(1, t / .004)


def kick():
    t = T(.16); return np.sin(2 * np.pi * (55 * t + 1.9 * (1 - np.exp(-38 * t)))) * np.exp(-20 * t)


def shake(d=.07):
    t = T(d); x = rng.normal(0, 1, len(t)); return (x - low(x, 5500)) * np.exp(-55 * t)


def snap():
    t = T(.12); x = rng.normal(0, 1, len(t)); return (x - low(x, 1600)) * (np.exp(-60 * t) + .5 * np.exp(-90 * abs(t - .012)))


# ---- effects -----------------------------------------------------------------
def zipper(d=1.0, up=True, eased=False):  # teeth passing a slider: fast clicks that ring higher as it closes
    n = int(d * R); x = np.linspace(0, 1, n); v = ease_speed(n) if eased else np.minimum(1, np.minimum(x * 9, (1 - x) * 9))
    rate = 25 + 150 * v; ph = np.cumsum(rate) / R; hits = np.flatnonzero(np.diff(np.floor(ph)) > 0)
    y = np.zeros(n + 900); k = T(.0075)
    for h in hits:
        p = x[h] if up else 1 - x[h]; f = 1700 + 2300 * p + rng.uniform(-160, 160)
        c = np.sin(2 * np.pi * f * k) * np.exp(-520 * k) + .5 * np.sin(2 * np.pi * f * 2.3 * k) * np.exp(-800 * k)
        y[h:h + len(k)] += c * (.35 + .65 * v[h]) * rng.uniform(.75, 1)
    air = rng.normal(0, 1, n + 900); air = air - low(air, 2600); y[:n] += .1 * air[:n] * v
    return y / (abs(y).max() + 1e-9)


def pop(up=True):
    t = T(.11); f = 330 + 620 * (t / .11) if up else 700 - 480 * (t / .11)
    return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-26 * t) * np.minimum(1, t / .003)


def thud():
    t = T(.22); return np.sin(2 * np.pi * (62 * t + 1.3 * (1 - np.exp(-30 * t)))) * np.exp(-17 * t) + .25 * low(rng.normal(0, 1, len(t)), 900) * np.exp(-45 * t) * 3


def whoosh(d=.45):
    t = T(d); x = rng.normal(0, 1, len(t)); e = np.sin(np.pi * t / d) ** 2; a, b, c = low(x, 700), low(x, 1800), low(x, 4200); p = t / d
    y = (c - b) * np.clip(1 - abs(p - .5) * 2, 0, 1) + (b - a) * np.clip(abs(p - .5) * 2, 0, 1); y *= e; return y / (abs(y).max() + 1e-9)


def ding(m=84, d=1.3):
    t, f = T(d), fr(m); return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-k * t) for r, a, k in ((1, 1, 3.2), (2.0, .45, 5), (2.76, .3, 7), (5.4, .12, 13))) * np.minimum(1, t / .002)


def kaching():
    y = np.zeros(int(1.3 * R)); s = snap() * .7; y[:len(s)] += s
    for at, m in ((.07, 93), (.17, 98)): d = ding(m, 1.0); i = int(at * R); y[i:i + len(d)] += d * .7
    return y


def boing(d=.55, f0=150):
    t = T(d); f = f0 + 95 * np.sin(2 * np.pi * 7.5 * t) * np.exp(-3.4 * t) + 150 * t; return (np.sin(2 * np.pi * np.cumsum(f) / R) + .3 * np.sin(6 * np.pi * np.cumsum(f) / R)) * np.exp(-5 * t) * np.minimum(1, t / .004)


def slide(d=.8, a=500, b=1300):  # slide whistle
    t = T(d); f = a * (b / a) ** (t / d) * (1 + .008 * np.sin(2 * np.pi * 7 * t)); return np.sin(2 * np.pi * np.cumsum(f) / R) * np.minimum(1, t / .04) * np.minimum(1, (d - t) / .08)


def wah():  # three sad notes going down
    y = np.zeros(int(1.5 * R))
    for i, (m, d) in enumerate(((58, .3), (57, .3), (56, .75))):
        t = T(d); f = fr(m) * (1 + .014 * np.sin(2 * np.pi * 6 * t) * (i == 2)); p = np.cumsum(f) / R; w = sum(np.sin(2 * np.pi * h * p) / h for h in range(1, 8)); w = low(w, 900) * np.minimum(1, t / .03) * np.minimum(1, (d - t) / .06); k = int(i * .33 * R); y[k:k + len(w)] += w
    return y / abs(y).max()


def airport():  # two note announcement chime
    y = np.zeros(int(2.0 * R))
    for at, m in ((0, 76), (.42, 72)):
        t = T(1.4); w = (np.sin(2 * np.pi * fr(m) * t) + .25 * np.sin(4 * np.pi * fr(m) * t)) * np.exp(-2.6 * t) * np.minimum(1, t / .01); i = int(at * R); y[i:i + len(w)] += w
    return y / abs(y).max()


def step():
    t = T(.07); return low(rng.normal(0, 1, len(t)), 700) * np.exp(-60 * t) * 6 + .5 * np.sin(2 * np.pi * 95 * t) * np.exp(-55 * t)


def wheels(d):  # suitcase wheels over tiles
    n = int(d * R); y = low(rng.normal(0, 1, n), 420) * 3.2
    k = T(.03); c = low(rng.normal(0, 1, len(k)), 1500) * np.exp(-110 * k) * 5
    for a in np.arange(.1, d - .1, .21):
        for o in (0, .055): i = int((a + o) * R); y[i:i + len(c)] += c[:max(0, n - i)]
    x = np.arange(n) / R; y *= np.minimum(1, np.minimum(x / .15, (d - x) / .2)); return y / (abs(y).max() + 1e-9)


def crunch(d=.34):
    n = int(d * R); y = np.zeros(n)
    for _ in range(46): i = int(rng.beta(1.2, 2.2) * (n - 700)); k = T(.012); c = rng.normal(0, 1, len(k)) * np.exp(-300 * k); y[i:i + len(k)] += c * rng.uniform(.3, 1)
    return (y - low(y, 900)) / (abs(y).max() + 1e-9)


def flap(d=1.1):
    t = T(d); x = rng.normal(0, 1, len(t)); x = low(x, 2600) - low(x, 500); y = x * np.maximum(0, np.sin(2 * np.pi * 13 * t)) ** 2 * np.minimum(1, (d - t) / .5); return y / (abs(y).max() + 1e-9)


def beep(m=88, d=.13):
    t = T(d); return np.sign(np.sin(2 * np.pi * fr(m) * t)) * .5 * np.minimum(1, np.minimum(t / .004, (d - t) / .01))


def clap():
    t = T(.16); x = rng.normal(0, 1, len(t)); x = low(x, 5200) - low(x, 800); y = x * sum(np.exp(-120 * abs(t - o)) * (t >= o) for o in (0, .011, .023)) + x * .4 * np.exp(-26 * t); return y / abs(y).max()


def engine(d):
    t = T(d); y = low(np.sign(np.sin(2 * np.pi * 47 * t + 1.5 * np.sin(2 * np.pi * 3 * t))) + .5 * rng.normal(0, 1, len(t)), 240); y *= np.minimum(1, np.minimum(t / .12, (d - t) / .15)); return y / abs(y).max()


def waves(d):
    t = T(d); x = rng.normal(0, 1, len(t)); y = (low(x, 1500) - low(x, 250)) * (.45 + .55 * np.sin(2 * np.pi * .42 * t - .8) ** 2) * np.minimum(1, np.minimum(t / .25, (d - t) / .2)); return y / abs(y).max()


# ---- tunes -------------------------------------------------------------------
UKE = {'C': (67, 72, 76, 84), 'Am': (69, 72, 76, 81), 'F': (69, 72, 77, 81), 'G': (67, 74, 79, 83), 'Dm': (69, 74, 77, 81), 'Em': (67, 76, 79, 83), 'A7': (67, 73, 76, 81), 'D7': (69, 74, 78, 84)}
ROOTS = {'C': 48, 'Am': 45, 'F': 41, 'G': 43, 'Dm': 50, 'Em': 40, 'A7': 45, 'D7': 50}
# (beat, note, beats long)
SONGS = {
 'sunny': (['C', 'Am', 'F', 'G'], [(0, 76, .5), (.5, 79, .5), (1, 81, .5), (1.5, 79, 1), (3, 76, .5), (3.5, 74, .5), (4, 72, 1), (5.5, 74, .5), (6, 76, .5), (6.5, 72, 1), (8, 77, .5), (8.5, 76, .5), (9, 74, .5), (9.5, 77, 1), (11, 76, .5), (11.5, 74, .5), (12, 71, 1), (13, 74, 1), (14, 79, 1.4)]),
 'stroll': (['F', 'G', 'Em', 'Am'], [(0, 81, 1), (1.5, 79, .5), (2, 77, .5), (2.5, 76, 1), (4, 74, .5), (4.5, 76, .5), (5, 79, 1.4), (8, 83, 1), (9.5, 81, .5), (10, 79, .5), (10.5, 76, 1), (12, 72, .5), (12.5, 74, .5), (13, 76, .5), (13.5, 81, 1.4)]),
 'sneaky': (['Am', 'Dm', 'Em', 'Am'], [(0, 69, .4), (1, 72, .4), (1.5, 71, .4), (2, 69, .4), (3, 76, .4), (4, 74, .4), (5, 77, .4), (5.5, 76, .4), (6, 74, .4), (7, 69, .4), (8, 71, .4), (9, 76, .4), (9.5, 74, .4), (10, 71, .4), (11, 79, .4), (12, 76, .4), (13, 72, .4), (13.5, 71, .4), (14, 69, .8)]),
 'doowop': (['C', 'A7', 'D7', 'G'], [(0, 72, .5), (.5, 76, .5), (1, 79, 1), (2.5, 78, .5), (3, 79, 1), (4, 81, .5), (4.5, 79, .5), (5, 76, 1), (6.5, 73, 1), (8, 74, .5), (8.5, 78, .5), (9, 81, 1), (10.5, 80, .5), (11, 81, 1), (12, 79, .5), (12.5, 77, .5), (13, 74, .5), (13.5, 71, 1)]),
}


def tune(name, secs, bpm, key=0, lead='marimba', busy=True):
    chords, mel = SONGS[name]; b = 60 / bpm; L = np.zeros(int((secs + 3) * R)); Q = np.zeros_like(L)
    def put(x, at, g, pan=0):
        i = int(at * R)
        if i >= len(L) or at >= secs: return
        x = x[:len(L) - i]; L[i:i + len(x)] += x * g * (1 - max(0, pan)); Q[i:i + len(x)] += x * g * (1 + min(0, pan))
    beats = int(secs / b) + 1
    for bt in range(beats):
        c = chords[(bt // 4) % 4]; k = bt % 4; at = bt * b
        put(bass(ROOTS[c] + key + (7 if k == 2 else 0)), at, .5 if k in (0, 2) else 0)
        if k in (0, 2): put(kick(), at, .5)
        if k in (1, 3): put(snap(), at, .13, .25)
        for h in (0, .5): put(shake(), at + h * b, .05 if h else .03, -.35)
        if name == 'sneaky':  # short plucks between the beats
            for m in UKE[c][:3]: put(pluck(m + key - 12, .16, .3), at + .5 * b, .17, .2)
        else:  # island strum: down, down up, up down up
            for h, up, g in {0: ((0, 0, 1),), 1: ((0, 0, .8), (.5, 1, .6)), 2: ((.5, 1, .7),), 3: ((0, 0, .8), (.5, 1, .6))}[k]:
                for j, m in enumerate(UKE[c][::-1] if up else UKE[c]): put(pluck(m + key, .55, .55), at + h * b + j * .011, .13 * g, .3 - .2 * j)
    if busy:
        ins = {'marimba': (marimba, .42), 'whistle': (whistle, .17), 'pluck': (pluck, .34)}[lead]
        for loop in range(int(beats / 16) + 1):
            for bt, m, d in mel:
                at = (loop * 16 + bt) * b
                if lead == 'whistle': put(whistle(m + key + 12, d * b * .95), at, ins[1], -.12)
                else: put(ins[0](m + key + (12 if lead == 'marimba' else 0)), at, ins[1], -.12)
    n = int(secs * R); return np.stack([L[:n], Q[:n]])


# ---- what happens when, taken from the drawing code ---------------------------
def steps(a, b, w): return [(x, step, .26, ()) for x in np.arange(a, b, np.pi / w)]
def drops(times): return [e for x in times for e in ((x - .28, whoosh, .22, (.34,)), (x, thud, .5, ()))]

V = {
 '1-second-zipper': (dict(name='stroll', bpm=112, key=2, lead='pluck'), 5.6, [(.05, pop, .5, ()), (1.7, zipper, .85, (2.3, True, True)), (4.1, ding, .4, (84,))]),
 '2-pack-the-suitcase': (dict(name='sunny', bpm=120, key=0, lead='marimba'), 6.7, drops([1.4 + i * .75 for i in range(6)])),
 '3-space-not-weight': (dict(name='doowop', bpm=108, key=-2, lead='pluck'), 5.8, [(.6, zipper, .8, (2.2, True, True)), (3.0, thud, .8, ()), (3.45, beep, .22, ()), (3.7, beep, .22, ()), (4.1, wah, .3, ())]),
 '4-bigger-suitcase': (dict(name='sunny', bpm=126, key=5, lead='pluck'), 6.8, [(.5, slide, .24, (1.6, 380, 1250)), (2.15, boing, .5, ())] + drops([3.86 + i * .3 for i in range(6)])),
 '5-overfilled': (dict(name='sneaky', bpm=116, key=0, lead='pluck'), 7.0, [(.8, zipper, .5, (.3,)), (1.2, zipper, .5, (.24, False)), (1.55, zipper, .5, (.3,)), (1.95, zipper, .5, (.24, False)), (2.7, whoosh, .4, (.6,)), (3.6, pop, .5, ()), (4.6, zipper, .85, (1.4, True, True)), (6.1, ding, .4, (84,))]),
 '6-two-people': (dict(name='doowop', bpm=116, key=0, lead='marimba'), 6.8, drops([1.1 + p * 1.9 + i * .45 + .5 for p in (0, 1) for i in range(3)]) + [(5.05, ding, .35, (86,))]),
 '7-roll-or-fold': (dict(name='stroll', bpm=118, key=0, lead='whistle'), None, [(.05, pop, .5, ()), (1.6, whoosh, .4, (.6,)), (2.15, pop, .6, ()), (2.32, pop, .5, (False,)), (4.6, ding, .45, (84,)), (6.9, pop, .5, ()), (7.1, pop, .5, ())]),
 '8-sit-on-it': (dict(name='sneaky', bpm=124, key=3, lead='pluck'), 14, [(np.pi / 5.2 * i, boing, .42, (.4, 130 + 14 * i)) for i in range(1, 6)] + [(3.4, pop, .9, ()), (3.42, whoosh, .55, (.9,)), (3.45, slide, .16, (.9, 1500, 500))] + steps(5.4, 6.9, 9) + [(6.75, ding, .3, (86,)), (8.7, zipper, .85, (1.7, True, True)), (10.5, ding, .42, (84,)), (11.45, airport, .28, ()), (11.4, wheels, .2, (2.6,))] + steps(11.45, 13.9, 9)),
 '9-airport': (dict(name='sneaky', bpm=138, key=0, lead='marimba'), 13, [(.05, airport, .3, ()), (0, wheels, .26, (3.6,))] + steps(.1, 3.5, 11) + [(3.6, pop, .9, ()), (3.62, whoosh, .6, (.9,)), (4.0, slide, .16, (.8, 1500, 480)), (6.5, pop, .5, ()), (7.35, thud, .45, ()), (9.0, zipper, .85, (1.5, True, True)), (10.55, ding, .42, (84,)), (11, wheels, .2, (2.0,)), (11.1, airport, .2, ())] + steps(11.1, 12.9, 9)),
 '10-pack-with-me': (dict(name='sunny', bpm=118, key=2, lead='whistle'), 14, [(.25, pop, .5, ()), (.5, pop, .4, ())] + drops([2.1 + i * 1.4 for i in range(3)]) + [(5.5, zipper, .6, (.55,)), (6.2, zipper, .85, (1.6, True, True)), (7.85, ding, .42, (84,))] + drops([9.28 + i * .72 for i in range(4)]) + [(11.92, thud, .8, ()), (12.47, clap, .6, ()), (13.02, clap, .5, ()), (13.57, clap, .5, ())]),
 '11-bag-fee': (dict(name='sneaky', bpm=112, key=-2, lead='pluck'), 13.4, [(.1, airport, .26, ()), (.75, beep, .12, ()), (1.7, kaching, .55, ()), (3.6, kaching, .45, ()), (3.7, flap, .4, (1.6,)), (4.6, flap, .35, (1.5,)), (5.05, wah, .4, ()), (6.6, wheels, .2, (3.0,))] + steps(6.7, 9.6, 8) + [(8.1, ding, .45, (88,))] + [(10.05 + i * .26, pop, .42, (i % 2 == 0,)) for i in range(7)] + [(11.4, crunch, .5, ()), (12.1, crunch, .45, ()), (12.75, crunch, .4, ())]),
 '12-which-packer': (dict(name='doowop', bpm=122, key=0, lead='marimba'), 15.2, [(.05, pop, .5, ()), (.35, thud, .3, ()), (1.7, ding, .35, (84,))] + [(1.7 + (i + 1) * .55, pop, .45, ()) for i in range(4)] + [(5.0, pop, .5, (False,))] + [(5.2 + i * .42, whoosh, .3, (.4,)) for i in range(8)] + [(6.6, boing, .3, ()), (8.5, engine, .3, (3.5,)), (8.6, beep, .22, (74, .16)), (8.82, beep, .22, (74, .3)), (10.3, slide, .16, (.7, 1300, 500)), (12.0, airport, .26, ()), (13.1, ding, .35, (88,)), (13.15, boing, .3, ())]),
 '13-just-in-case': (dict(name='sunny', bpm=116, key=-2, lead='pluck'), 14.4, [(.1, pop, .5, ())] + [e for a in (2.0, 4.3, 6.6) for e in ((a, pop, .55, ()), (a + 1.3, whoosh, .3, (.6,)), (a + 1.95, thud, .5, ()))] + [(8.9, slide, .16, (.8, 600, 260)), (9.1, boing, .4, ()), (9.8, boing, .4, (.5, 130)), (10.5, boing, .4, (.5, 115)), (8.95, wheels, .16, (2.2,)), (11.2, waves, .3, (3.2,)), (11.25, ding, .3, (84,)), (12.7, ding, .3, (84,)), (13.5, wah, .32, ())]),
}


def render(n, secs):
    song, end, ev = V[n]; m = tune(secs=secs, **song) * .5; out = np.zeros((2, int(secs * R) + 4 * R)); fx = np.zeros_like(out)
    def put(at, x, g, pan=0): i = max(0, int(at * R)); fx[0, i:i + len(x)] += x * g * (1 - max(0, pan)); fx[1, i:i + len(x)] += x * g * (1 + min(0, pan))
    for at, f, g, a in ev: x = f(*a); put(at, x / (abs(x).max() + 1e-9), g, rng.uniform(-.12, .12))
    if end is not None:  # the Tuckset sound: zip, zip, chord. The tune stops for it.
        i = int(end * R); fade = int(.12 * R); m[:, i - fade:i] *= np.linspace(1, 0, fade); m[:, i:] = 0
        put(end + .02, zipper(.24), .62); put(end + .34, zipper(.2, False), .62)
        for j, k in enumerate((72, 76, 79, 84)): put(end + .62 + j * .035, pluck(k, 1.4, .6), .3); put(end + .62 + j * .035, marimba(k, 1.1), .24)
        put(end + .62, kick(), .7); put(end + .62, bass(48, .9), .5)
    else: k = int(.5 * R); m[:, -k:] *= np.linspace(1, 0, k)
    out[:, :m.shape[1]] += m; out += fx; out = out[:, :int(secs * R)]
    f = int(.05 * R); out[:, -f:] *= np.linspace(1, 0, f)
    out = np.tanh(out * 1.15); return out / abs(out).max() * .89


def main():
    want = sys.argv[1:]
    for n in V:
        if want and n.split('-')[0] not in want: continue
        v = os.path.join(ROOT, n + '.mp4')
        if not os.path.exists(v): print('missing', n); continue
        secs = float(subprocess.check_output(['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'stream=duration', '-of', 'csv=p=0', v]).decode().strip().split('\n')[0])
        x = render(n, secs)
        with tempfile.TemporaryDirectory() as d:
            w = wave.open(d + '/a.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x.T * 32767).astype('<i2').tobytes()); w.close()
            subprocess.check_call(['ffmpeg', '-y', '-loglevel', 'error', '-i', v, '-i', d + '/a.wav', '-map', '0:v:0', '-map', '1:a:0', '-c:v', 'copy', '-af', 'loudnorm=I=-15:TP=-1.5:LRA=11', '-ar', '44100', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', d + '/o.mp4'])
            subprocess.check_call(['cp', d + '/o.mp4', v])
        print(n, round(secs, 2))


if __name__ == '__main__': main()
