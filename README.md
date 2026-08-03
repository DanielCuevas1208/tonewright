# Tonewright

Tonewright is a Ruby library for chord identification, progression naming, harmonic analysis,
and file export.

It turns note sets into chord names and connects chord roots to a key.
It also suggests voice leading and detects sustained key changes.
It supports slash chords and inversions with a bass note.

## Value

Use Tonewright when a small music tool needs readable harmony labels and portable notation files.
The current release covers common triads, seventh chords, suspended chords, and sixth chords.
It also covers inversions and slash chords with a bass note.

The public API keeps analysis deterministic.
The CLI provides a quick path from chord names to analysis and files.

## Architecture

Each component has one responsibility.

| Component | Responsibility |
| --- | --- |
| `Pitch` | Parse MIDI pitches and note names. |
| `Key` | Represent major or minor scales and spell notes. |
| `Chord` | Store a root, quality, intervals, pitch classes, and bass note. |
| `ChordIdentifier` | Match note sets against known chord qualities. |
| `RomanAnalyzer` | Label scale degrees, secondary dominants, borrowed chords, and modulations. |
| `ProgressionNamer` | Match common root-degree patterns. |
| `VoiceLeader` | Find deterministic, low-movement voicings. |
| `MusicXMLExporter` | Write a single-part MusicXML score. |
| `MidiExporter` | Write a format-one Standard MIDI File. |

`Progression` coordinates analysis, voice leading, and export.
The library uses no network service and no secret.

## Setup

Use Ruby 3.2 or newer.

Install the locked dependencies:

```sh
bundle install
```

Run the demo:

```sh
bundle exec rake demo
```

The demo prints analysis and writes files under `output/`.
The output directory stays ignored by Git.

## Ruby example

```ruby
require "tonewright"

key = Tonewright::Key.parse("C")
chord = Tonewright.identify(%w[A C E G], key: key)
puts chord.name(key)

progression = Tonewright.progression_from_note_sets("C", [
  %w[C E G],
  %w[G B D],
  %w[A C E],
  %w[F A C]
])

puts progression.roman_numerals.join(" - ")
puts progression.name
progression.write_musicxml("output/pop.musicxml", title: "Pop in C")
progression.write_midi("output/pop.mid", tempo: 120)
```

Sample output:

```text
Am7
I - V - vi - IV
I V vi IV (pop progression)
```

## Slash chords and inversions

Tonewright reads a bass note after a slash in a chord name.
The bass note sits at the bottom of the voicing.
The root still drives roman numeral analysis.

```ruby
key = Tonewright::Key.parse("C")
chord = Tonewright::Chord.from_name("C/E")
puts chord.name(key)          # C/E
puts chord.voicing.map(&:midi) # [64, 67, 72]

progression = Tonewright::Progression.new(key, %w[C/E F G/B]
  .map { |name| Tonewright::Chord.from_name(name) })
puts progression.roman_numerals.join(" ")  # I IV V
```

Sample output:

```text
C/E
[64, 67, 72]
I IV V
```

## CLI

Identify a chord:

```sh
bundle exec ruby -Ilib bin/tonewright identify --key C "C E G"
```

Analyze a progression:

```sh
bundle exec ruby -Ilib bin/tonewright analyze --key C "C G Am F"
```

Sample analysis:

```text
C       I
G       V
Am      vi
F       IV

Pattern: I V vi IV (pop progression)
```

Show voice leading:

```sh
bundle exec ruby -Ilib bin/tonewright voices --key C "C G Am F"
```

Export MusicXML and MIDI:

```sh
bundle exec ruby -Ilib bin/tonewright export --key C --output output "C G Am F"
```

## Testing

Run the complete local check:

```sh
bundle exec rake check
```

The check runs RSpec, RuboCop, and a gem build.
Test status: RSpec coverage is included for core analysis, voice leading, and both export formats.
Fixtures cover pop, 1950s, jazz, Pachelbel, secondary-dominant, borrowed, minor,
and modulation examples.

The test suite checks deterministic chord names, roman numerals, modulation entries,
voice leading, MusicXML, and MIDI bytes.

## Limitations

Chord identification uses predefined interval templates.
Ambiguous note sets use the first supplied note, then the key, as tie-breakers.
The first supplied note also becomes the bass note.

Roman numeral modulation uses a heuristic.
It needs three or more consecutive chords that support a target key.

MusicXML writes one piano part with block chords in the key's spelling.
MIDI writes one piano track with the same voicings.
A non-chord bass note adds one extra note to the voicing.

Durations use one to four quarter-note beats per chord.
Pass them with `Progression.new` when chords need different lengths.
The library does not render audio or parse arbitrary chord extensions.

## Roadmap

Released in 0.2.0:

- Add inversions and slash chords with a bass note.

Later independent releases may add the following items:

- Add richer chord extensions.
- Add explicit scale detection beyond the `Key` model.
- Add configurable voicings and multi-part export.
- Add more progression patterns and user-defined pattern tables.

## License

Tonewright uses the MIT License.
See [LICENSE.txt](LICENSE.txt).