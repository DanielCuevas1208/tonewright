# Changelog

## 0.2.0

- Add slash chords and inversions with a bass note.
- Parse slash chord names such as "C/E" and "G7/B".
- Voice inversions with the bass note at the bottom.
- Export the bass note to MusicXML harmony and MIDI files.
- Keep the first supplied note as the bass hint when identifying chords.
- Pin the parallel gem so the bundle installs on Ruby 3.2.

## 0.1.0

- Identify chords from note sets.
- Name common progressions in a key.
- Add roman numeral analysis with modulation detection.
- Add deterministic voice leading suggestions.
- Export progressions to MusicXML and MIDI.