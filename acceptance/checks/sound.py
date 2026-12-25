import array
import math
import statistics
import tempfile
import wave
from pathlib import Path

from command_line import run, slowka
from constants import (
    FULL_SCALE_SAMPLE,
    LOUDEST_TO_SILENT_POWER,
    MAX_LOUDNESS_DIFFERENCE_DECIBELS,
    MAX_SAMPLE,
    MIN_LOUDNESS_DECIBELS,
    SOUND_FRAMES_PER_SECOND,
    SPOKEN_WORDS,
)


def loudness():
    with tempfile.TemporaryDirectory() as folder:
        averages = {
            language: statistics.fmean(word_loudness(folder, language, word) for word in words)
            for language, words in SPOKEN_WORDS.items()
        }
    summary = ", ".join(f"{language} {decibels:.1f} dB" for language, decibels in averages.items())
    quietest = min(averages.values())
    loudest = max(averages.values())
    assert loudest - quietest <= MAX_LOUDNESS_DIFFERENCE_DECIBELS and quietest > MIN_LOUDNESS_DECIBELS, summary
    return summary


def word_loudness(folder, language, word):
    recording = slowka("record", language, word, data=folder).strip()
    samples, rate = decoded(recording, Path(folder) / "decoded.wav")
    assert max(map(abs, samples)) < MAX_SAMPLE, f"clipped: {word}"
    frame = rate // SOUND_FRAMES_PER_SECOND
    powers = [power(samples[start : start + frame]) for start in range(0, len(samples) - frame, frame)]
    silence = max(powers) / LOUDEST_TO_SILENT_POWER
    speech = statistics.fmean(power for power in powers if power > silence)
    return 10 * math.log10(speech / FULL_SCALE_SAMPLE**2)


def decoded(recording, wave_file):
    run("afconvert", "-f", "WAVE", "-d", "LEI16", recording, wave_file)
    with wave.open(str(wave_file)) as file:
        return array.array("h", file.readframes(file.getnframes())), file.getframerate()


def power(samples):
    return statistics.fmean(sample * sample for sample in samples)
