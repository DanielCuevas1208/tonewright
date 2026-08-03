# frozen_string_literal: true

require_relative "tonewright/version"
require_relative "tonewright/errors"
require_relative "tonewright/pitch"
require_relative "tonewright/key"
require_relative "tonewright/chord"
require_relative "tonewright/chord_identifier"
require_relative "tonewright/roman_analyzer"
require_relative "tonewright/progression_namer"
require_relative "tonewright/voice_leader"
require_relative "tonewright/progression"
require_relative "tonewright/musicxml_exporter"
require_relative "tonewright/midi_exporter"

# Tonewright analyzes chords and scales, names progressions, and exports
# them to notation and MIDI files.
module Tonewright
  class << self
    # Parse a note name such as "C4", "F#", or "Bb3" into a Pitch.
    def parse_note(name)
      Pitch.parse(name)
    end

    # Identify a chord from note names, MIDI numbers, or pitch classes.
    def identify(notes, key: nil)
      ChordIdentifier.new(key: key).identify(notes)
    end

    # Normalize notes to unique pitch classes.
    #
    # Sorting is the default. Callers that need a bass-note hint can preserve
    # the first occurrence with `sort: false`.
    def pcs_from_notes(notes, sort: true)
      pcs = Array(notes).flat_map do |note|
        case note
        when Integer
          [note % 12]
        when Pitch
          [note.pc]
        when String
          note.split(/\s+/).map { |name| parse_note(name).pc }
        else
          raise ArgumentError, "cannot read note #{note.inspect}"
        end
      end.uniq
      sort ? pcs.sort : pcs
    end

    # Build a progression by identifying each note set as a chord.
    def progression_from_note_sets(key_name, note_sets)
      Progression.from_note_sets(key_name, note_sets)
    end

    # Build a progression from roman numerals.
    def progression_from_numerals(key_name, numerals)
      Progression.from_numerals(key_name, numerals)
    end
  end
end
