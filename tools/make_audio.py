#!/usr/bin/env python3
"""合成本游戏的全部原创音乐和音效到 assets/audio/。只用标准库。

改完后运行: python3 tools/make_audio.py
"""
import math
import random
import wave
from array import array
from pathlib import Path

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
TAU = math.tau


def freq(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def mix(buf, at, samples, gain=1.0):
    """叠加到缓冲区；超出末尾的余音绕回开头，这样循环时听不出接缝。"""
    n = len(buf)
    start = int(at * SR)
    for i, s in enumerate(samples):
        buf[(start + i) % n] += s * gain


def env(i, total, attack, release):
    a = int(attack * SR)
    r = int(release * SR)
    if i < a:
        return i / a
    if i > total - r:
        return max(0.0, (total - i) / r)
    return 1.0


def tone(f, dur, harmonics, attack=0.01, release=0.1, decay=0.0, vibrato=0.0):
    total = int(dur * SR)
    out = []
    phase = 0.0
    for i in range(total):
        t = i / SR
        bend = 1.0 + vibrato * math.sin(TAU * 5 * t) * min(1.0, t * 2)
        phase += TAU * f * bend / SR
        v = sum(a * math.sin(phase * (k + 1)) for k, a in enumerate(harmonics))
        out.append(v * env(i, total, attack, release) * math.exp(-decay * t))
    return out


def pad(note, dur):
    a = tone(freq(note) * 0.997, dur, [1, 0.3, 0.12], attack=0.5, release=0.7)
    b = tone(freq(note) * 1.003, dur, [1, 0.3, 0.12], attack=0.5, release=0.7)
    return [(x + y) * 0.5 for x, y in zip(a, b)]


def horn(note, dur):
    return tone(freq(note), dur, [1, 0.55, 0.35, 0.18, 0.08], attack=0.07, release=0.18, vibrato=0.004)


def bass(note, dur):
    return tone(freq(note), dur, [1, 0.45, 0.15], attack=0.005, release=0.04, decay=3.0)


def pluck(note, dur, rng):
    """Karplus-Strong 拨弦。"""
    period = max(2, int(SR / freq(note)))
    ring = [rng.uniform(-1, 1) for _ in range(period)]
    total = int(dur * SR)
    out = []
    for i in range(total):
        j = i % period
        v = ring[j]
        ring[j] = (v + ring[(j + 1) % period]) * 0.497
        out.append(v * env(i, total, 0.002, 0.05))
    return out


def sweep(f0, f1, dur, decay):
    out = []
    phase = 0.0
    total = int(dur * SR)
    for i in range(total):
        f = f0 + (f1 - f0) * i / total
        phase += TAU * f / SR
        out.append(math.sin(phase) * env(i, total, 0.002, 0.02) * math.exp(-decay * i / SR))
    return out


def noise(dur, rng, decay, smooth=0.0, highpass=False, attack=0.001):
    out = []
    low = 0.0
    total = int(dur * SR)
    for i in range(total):
        x = rng.uniform(-1, 1)
        low = low * smooth + x * (1 - smooth)
        v = x - low if highpass else low
        out.append(v * env(i, total, attack, 0.02) * math.exp(-decay * i / SR))
    return out


def save(name, buf, peak=0.85):
    top = max(abs(v) for v in buf) or 1.0
    data = array("h", (int(v / top * peak * 32767) for v in buf))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def song(name, bpm, chords, style, seed):
    """chords: 每小节一个和弦 (根音 MIDI 号, 三个音程)。旋律按固定种子在和弦音上生成。"""
    rng = random.Random(seed)
    beat = 60 / bpm
    bar = beat * 4
    buf = [0.0] * int(len(chords) * bar * SR)
    kick = sweep(130, 45, 0.22, 12)
    tom = sweep(160, 70, 0.3, 9)
    snare = [a + b * 0.5 for a, b in zip(noise(0.16, rng, 22, 0.2), sweep(220, 160, 0.16, 25))]
    hat = noise(0.05, rng, 70, 0.6, highpass=True)

    # 旋律乐句每 4 小节重复一次，第二遍结尾稍作变化
    motifs = [[(rng.choice([0, 1, 2, 3, 4]), rng.choice([1, 1, 2])) for _ in range(6)] for _ in range(4)]

    for index, (root, shape) in enumerate(chords):
        at = index * bar
        notes = [root + s for s in shape]
        scale = notes + [notes[0] + 12, notes[1] + 12]

        for n in notes:
            mix(buf, at, pad(n, bar + 0.6), 0.10 if style in ("title", "map") else 0.07)

        if style == "title":
            mix(buf, at, bass(root - 12, bar), 0.35)
            mix(buf, at, tom, 0.35)
            if index % 2:
                mix(buf, at + beat * 3, tom, 0.2)
        elif style == "map":
            for step in range(8):
                n = scale[[0, 2, 1, 3, 2, 4, 3, 1][step]]
                mix(buf, at + step * beat / 2, pluck(n, beat * 1.4, rng), 0.22)
            for b in (0, 2):
                mix(buf, at + b * beat, bass(root - 12, beat * 1.5), 0.3)
                mix(buf, at + (b + 1) * beat, hat, 0.12)
        else:
            heavy = style == "boss"
            for step in range(8):
                n = root - 12 + (12 if step in (3, 7) else 0)
                mix(buf, at + step * beat / 2, bass(n, beat / 2), 0.38)
                mix(buf, at + step * beat / 2, hat, 0.16 if step % 2 else 0.09)
            for b in range(4):
                if b in (0, 2) or heavy:
                    mix(buf, at + b * beat, kick, 0.6)
                if b in (1, 3):
                    mix(buf, at + b * beat, snare, 0.33)
            if heavy:
                for step, n in enumerate([0, 2, 1, 2] * 4):
                    mix(buf, at + step * beat / 4, pluck(notes[n] + 12, beat / 2, rng), 0.10)
            if index % 4 == 3:
                for step in range(4):
                    mix(buf, at + beat * 3 + step * beat / 4, tom, 0.3 + step * 0.06)

        # 旋律
        if style == "title" or (style != "map" and index % 8 >= 2) or (style == "map" and index % 4 >= 2):
            t = 0.0
            unit = beat if style == "title" else beat / 2
            limit = bar - 0.01
            for degree, length in motifs[index % 4]:
                if t >= limit:
                    break
                dur = min(length * unit, limit - t)
                if index % 8 == 7 and t + dur >= limit - unit:
                    degree = 0
                n = scale[degree] + 12
                if style in ("title", "boss"):
                    mix(buf, at + t, horn(n, dur + 0.1), 0.16 if style == "title" else 0.12)
                else:
                    mix(buf, at + t, pluck(n, dur + 0.35, rng), 0.3)
                t += dur

    save(name, buf, 0.8)


def music():
    minor = (0, 3, 7)
    major = (0, 4, 7)
    d, bb, f, c, g, a = (50, minor), (46, major), (53, major), (48, major), (55, minor), (57, major)
    song("music_title", 72, [d, bb, f, c, d, g, a, d], "title", 11)

    am, gm, dm, fm, cm = (57, minor), (55, major), (50, minor), (53, major), (48, major)
    song("music_map", 92, [am, gm, dm, am, fm, cm, gm, am], "map", 23)

    em, cc, dd, gg, bm = (52, minor), (48, major), (50, major), (55, major), (47, minor)
    song("music_combat", 122, [em, cc, dd, em, em, gg, dd, bm, em, cc, dd, em, cc, gg, dd, em], "combat", 37)

    # 第二、三章的战斗曲
    csm, a2, e2, b2, fsm = (49, minor), (57, major), (52, major), (47, major), (54, minor)
    song("music_combat2", 112, [csm, a2, e2, b2, csm, fsm, a2, b2] * 2, "combat", 67)
    bbm, gb, ebm, f7, ab2 = (46, minor), (54, major), (51, minor), (53, major), (56, major)
    song("music_combat3", 132, [bbm, gb, ebm, f7, bbm, ab2, gb, f7] * 2, "combat", 83)

    c1, db, bb2, ab, g2 = (48, minor), (49, major), (46, major), (44, major), (43, major)
    song("music_boss", 144, [c1, db, c1, bb2, c1, db, ab, g2] * 2, "boss", 51)


def sfx():
    rng = random.Random(5)

    def layer(dur, *parts):
        buf = [0.0] * int(dur * SR)
        for at, samples, gain in parts:
            for i, s in enumerate(samples[: len(buf) - int(at * SR)]):
                buf[int(at * SR) + i] += s * gain
        return buf

    def bell(note, dur, decay=8.0):
        return tone(freq(note), dur, [1, 0, 0.4, 0, 0.2], attack=0.003, release=0.05, decay=decay)

    def arpeggio(notes, gap, dur, maker):
        return layer(gap * (len(notes) - 1) + dur, *[(i * gap, maker(n, dur), 0.5) for i, n in enumerate(notes)])

    save("click", layer(0.06, (0, bell(84, 0.06, 60), 1)), 0.35)
    save("card", layer(0.14, (0, noise(0.14, rng, 18, 0.55, highpass=True, attack=0.04), 1)), 0.45)
    save("swing", layer(0.16, (0, noise(0.16, rng, 10, 0.85, attack=0.09), 1)), 0.5)
    save("hit", layer(0.22, (0, noise(0.12, rng, 35, 0.35), 0.8), (0, sweep(190, 60, 0.22, 16), 1)), 0.75)
    save("heavy", layer(0.45, (0, noise(0.3, rng, 14, 0.5), 1), (0, sweep(140, 35, 0.45, 8), 1.3),
                        (0.03, noise(0.1, rng, 30, 0.1), 0.5)), 0.95)
    save("hurt", layer(0.28, (0, noise(0.1, rng, 30, 0.6), 0.7), (0, sweep(260, 90, 0.28, 10), 1)), 0.75)
    save("block", layer(0.3, (0, noise(0.04, rng, 80, 0.1), 0.6), (0, bell(76, 0.3, 14), 0.6),
                        (0, bell(83, 0.3, 18), 0.4)), 0.6)
    save("shield", layer(0.3, (0, bell(64, 0.3, 10), 0.7), (0.05, bell(71, 0.25, 12), 0.5)), 0.5)
    save("heal", arpeggio([72, 76, 79, 84], 0.07, 0.3, bell), 0.55)
    save("buff", arpeggio([60, 64, 67], 0.06, 0.2, horn), 0.5)
    save("debuff", arpeggio([63, 60, 56], 0.08, 0.2, horn), 0.5)
    save("die", layer(0.6, (0, sweep(320, 50, 0.6, 5), 1), (0.1, noise(0.4, rng, 8, 0.8), 0.8)), 0.7)
    save("coin", arpeggio([88, 95], 0.07, 0.25, bell), 0.45)
    save("turn", layer(0.4, (0, sweep(110, 70, 0.4, 7), 1), (0, bell(57, 0.4, 7), 0.3)), 0.6)
    save("fire", layer(0.4, (0, noise(0.4, rng, 9, 0.75, attack=0.03), 1), (0, noise(0.25, rng, 14, 0.4), 0.4),
                       (0, sweep(130, 60, 0.3, 10), 0.6)), 0.65)
    save("ice", layer(0.4, (0, noise(0.08, rng, 40, 0.3, highpass=True), 0.7), (0, bell(96, 0.3, 14), 0.5),
                      (0.04, bell(91, 0.3, 14), 0.4), (0.09, bell(100, 0.25, 18), 0.3)), 0.55)
    save("win", arpeggio([62, 66, 69, 74, 78], 0.13, 0.6, horn), 0.7)
    save("lose", arpeggio([62, 58, 55, 50], 0.32, 0.7, horn), 0.7)
    # 弓箭：弓弦拨响，各类箭的命中声
    save("bow", layer(0.3, (0, pluck(43, 0.28, rng), 1), (0, pluck(55, 0.2, rng), 0.5),
                      (0.02, noise(0.16, rng, 14, 0.5, highpass=True, attack=0.03), 0.45)), 0.7)
    save("arrow_hit", layer(0.22, (0, noise(0.03, rng, 90, 0.2), 0.9), (0, sweep(330, 90, 0.14, 28), 1),
                            (0.004, pluck(38, 0.18, rng), 0.45)), 0.8)
    save("pierce_hit", layer(0.35, (0, noise(0.14, rng, 16, 0.3, highpass=True), 0.8), (0, sweep(1500, 300, 0.12, 14), 0.5),
                             (0.03, bell(93, 0.3, 16), 0.35), (0.03, sweep(200, 60, 0.18, 18), 1)), 0.8)
    save("heavy_arrow", layer(0.5, (0, noise(0.06, rng, 45, 0.2), 0.9), (0, sweep(150, 32, 0.5, 7), 1.4),
                              (0, pluck(31, 0.4, rng), 0.7), (0.02, noise(0.25, rng, 14, 0.7), 0.7)), 0.95)
    save("volley", layer(0.45, (0, pluck(45, 0.2, rng), 0.8), *[
        (0.03 + i * 0.045, noise(0.14, rng, 16, 0.35, highpass=True, attack=0.05), 0.55) for i in range(5)],
        *[(0.05 + i * 0.07, sweep(1300 - i * 120, 450, 0.12, 18), 0.18) for i in range(4)]), 0.7)
    save("mark", layer(0.25, (0, bell(81, 0.12, 30), 0.7), (0.09, bell(88, 0.15, 26), 0.7)), 0.5)
    # 升级：上滑音接琶音，最后落在一个明亮的和弦上
    save("levelup", layer(1.3, (0, sweep(220, 880, 0.4, 2), 0.3),
                          *[(i * 0.09, bell(n, 0.4, 7), 0.5) for i, n in enumerate([72, 76, 79, 84])],
                          *[(0.38, horn(n, 0.9), 0.22) for n in (72, 76, 79)],
                          (0.38, bell(96, 0.8, 4), 0.35), (0.5, bell(103, 0.6, 6), 0.2)), 0.75)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    music()
    sfx()
    print("已生成", len(list(OUT.glob("*.wav"))), "个音频文件")
