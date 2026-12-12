"""生成 3 个占位音效（射击 / 受击 / 回收）。

运行（工程根目录）：
    python tools/gen_placeholder_audio.py
输出：Assets/Audio/SFX/{shot,hurt,recycle}.wav（22.05kHz / 16-bit / 单声道）

说明：
- 这些是自有占位素材（非第三方），按决策 D-003 不入 git；本脚本保证干净 clone 可重新生成。
- 正式音频接入时直接替换同名 wav，并在 Assets/Licenses/CREDITS.md 登记许可。
"""

import math
import os
import random
import struct
import wave

OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "Assets", "Audio", "SFX",
)
SAMPLE_RATE = 22050


def write_wav(filename, samples):
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for value in samples:
            clamped = max(-1.0, min(1.0, value))
            frames += struct.pack("<h", int(clamped * 32767))
        handle.writeframes(frames)
    return path


def shot(duration=0.09):
    """枪声：白噪声快速衰减。"""
    count = int(SAMPLE_RATE * duration)
    rng = random.Random(1)
    out = []
    for i in range(count):
        t = i / SAMPLE_RATE
        out.append(0.9 * rng.uniform(-1.0, 1.0) * math.exp(-t * 45.0))
    return out


def hurt(duration=0.18):
    """受击：下滑低频音。"""
    count = int(SAMPLE_RATE * duration)
    out = []
    for i in range(count):
        t = i / SAMPLE_RATE
        freq = 180.0 - 90.0 * (t / duration)
        out.append(0.6 * math.sin(2.0 * math.pi * freq * t) * math.exp(-t * 18.0))
    return out


def recycle(duration=0.3):
    """回收：双音上行提示。"""
    count = int(SAMPLE_RATE * duration)
    out = []
    for i in range(count):
        t = i / SAMPLE_RATE
        tone = 0.5 * math.sin(2.0 * math.pi * 880.0 * t) + 0.35 * math.sin(2.0 * math.pi * 1320.0 * t)
        out.append(0.5 * tone * math.exp(-t * 8.0))
    return out


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, generator in (("shot.wav", shot), ("hurt.wav", hurt), ("recycle.wav", recycle)):
        print("wrote", write_wav(name, generator()))


if __name__ == "__main__":
    main()
