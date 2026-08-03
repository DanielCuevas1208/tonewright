# frozen_string_literal: true

# Sample run for Tonewright.
#
# Run with:  ruby -Ilib examples/demo.rb
# It prints an analysis and writes MusicXML and MIDI files to ./output.

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "fileutils"
require "tonewright"

key = Tonewright::Key.parse("C")

puts "Tonewright #{Tonewright::VERSION}"
puts

# 1. Chord identification
puts "== Chord identification =="
[
  %w[C E G],
  %w[A C E G],
  %w[D F A C],
  %w[G B D F],
  %w[F A C],
  %w[E G C]
].each do |notes|
  chord = Tonewright.identify(notes, key: key)
  puts "  #{notes.join(" ")} -> #{chord.name(key)}"
end
puts

# 2. Roman-numeral analysis
pop_sets = [
  %w[C E G],
  %w[G B D],
  %w[A C E],
  %w[F A C]
]
pop = Tonewright::Progression.from_note_sets("C", pop_sets)
puts "== Roman-numeral analysis =="
puts "  #{pop.key}  #{pop.roman_numerals.join(" - ")}"
pop.roman_analysis.entries.each do |entry|
  modulation = if entry.modulation
                 "  (modulate #{entry.modulation.from} -> #{entry.modulation.to})"
               else
                 ""
               end
  note = entry.description ? "  (#{entry.description})" : ""
  puts "  #{entry.chord.name(pop.key)}  #{entry.numeral}#{modulation}#{note}"
end
naming = pop.name
puts "  Pattern: #{naming}" if naming
puts

# 3. Modulation detection
modulated_sets = [
  %w[C E G],
  %w[G B D],
  %w[D F# A C],
  %w[G B D],
  %w[D F# A C],
  %w[G B D]
]
modulated = Tonewright::Progression.from_note_sets("C", modulated_sets)
puts "== Modulation detection (C major to G major) =="
puts "  #{modulated.roman_numerals.join(" - ")}"
modulated.roman_analysis.modulations.each do |entry|
  from = entry.modulation.from
  to = entry.modulation.to
  puts "  #{entry.chord.name(modulated.key)} moves #{from} -> #{to}"
end
puts

# 4. Voice leading
puts "== Voice leading =="
pop.voice_leading.each do |leading|
  from = leading.from_chord.name(pop.key)
  to = leading.to_chord.name(pop.key)
  puts "  #{from} -> #{to}: common #{leading.common_tones}, " \
       "move #{leading.total_movement} semitones"
end
puts

# 5. Export
puts "== Export =="
FileUtils.mkdir_p("output")
pop.write_musicxml("output/pop.musicxml", title: "Pop progression in C")
pop.write_midi("output/pop.mid", tempo: 120)
puts "  Wrote output/pop.musicxml"
puts "  Wrote output/pop.mid"
puts

# 6. Slash chords and inversions
puts "== Slash chords and inversions =="
slash = Tonewright::Progression.new(
  key,
  %w[C/E F G/B].map { |name| Tonewright::Chord.from_name(name) }
)
puts "  #{slash.chords.map { |chord| chord.name(key) }.join(" ")}"
puts "  #{slash.roman_numerals.join(" ")}"
puts "  #{slash.chords.first.voicing.map(&:midi).inspect}"
slash.write_musicxml("output/slash.musicxml", title: "Slash chords in C")
slash.write_midi("output/slash.mid", tempo: 100)
puts "  Wrote output/slash.musicxml"
puts "  Wrote output/slash.mid"
