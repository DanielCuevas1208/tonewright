# frozen_string_literal: true

module Tonewright
  # An ordered set of chords in a key.
  #
  # A Progression is the unit the library analyzes and exports. Build one
  # from note sets or from roman numerals, then ask for analysis, voice
  # leading, or a notation file.
  class Progression
    attr_reader :key, :chords, :durations

    def initialize(key, chords, durations: nil)
      raise ArgumentError, "key must be a Tonewright::Key" unless key.is_a?(Key)

      unless chords.is_a?(Array) && !chords.empty? && chords.all?(Chord)
        raise ArgumentError, "chords must be a non-empty array of Tonewright::Chord objects"
      end

      @key = key
      @chords = chords.dup.freeze
      raw_durations = durations || Array.new(@chords.size, 4)
      raise ArgumentError, "durations must be an array" unless raw_durations.is_a?(Array)

      @durations = raw_durations.dup.freeze
      validate_durations!
    end

    def validate_durations!
      unless @durations.size == @chords.size
        raise ArgumentError, "durations must match the chord count"
      end

      valid = @durations.all? { |duration| duration.is_a?(Integer) && (1..4).cover?(duration) }
      return if valid

      raise ArgumentError, "durations must contain integers from 1 through 4"
    end
    private :validate_durations!

    # Build a progression by identifying each note set as a chord.
    def self.from_note_sets(key_name, note_sets)
      key = Key.parse(key_name)
      identifier = ChordIdentifier.new(key: key)
      chords = note_sets.map { |notes| identifier.identify!(notes) }
      new(key, chords)
    end

    # Build a progression from roman numerals such as "I V vi IV".
    def self.from_numerals(key_name, numerals)
      key = Key.parse(key_name)
      new(key, numerals.map { |numeral| key.chord_for(numeral) })
    end

    # Roman-numeral analysis, including modulation detection.
    def roman_analysis
      RomanAnalyzer.analyze(@chords, @key)
    end

    def roman_numerals
      roman_analysis.numerals
    end

    # Name a known progression, or nil when no pattern matches.
    def name
      ProgressionNamer.name(self)
    end

    # Voice-leading suggestions between every adjacent pair of chords.
    def voice_leading(voices: 3, octave: 4)
      VoiceLeader.lead_progression(@chords, voices: voices, octave: octave)
    end

    # MusicXML document for the progression.
    def to_musicxml(title: "Tonewright progression", composer: "Tonewright")
      MusicXMLExporter.new(self, title: title, composer: composer).to_xml
    end

    # MIDI exporter for the progression.
    def to_midi(tempo: 120)
      MidiExporter.new(self, tempo: tempo)
    end

    # Write a MusicXML file.
    def write_musicxml(path, **)
      File.write(path, to_musicxml(**))
    end

    # Write a MIDI file.
    def write_midi(path, tempo: 120)
      to_midi(tempo: tempo).write(path)
    end
  end
end
