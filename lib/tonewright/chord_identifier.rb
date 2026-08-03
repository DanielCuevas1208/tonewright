# frozen_string_literal: true

module Tonewright
  # Identifies a chord from a set of notes.
  #
  # The identifier tries every note as the root and matches the sorted
  # interval pattern against a quality table. When several roots fit, it
  # prefers the first supplied note, then a root in the key.
  class ChordIdentifier
    def initialize(key: nil)
      @key = normalize_key(key)
    end

    # Identify a chord from an array of note names, MIDI numbers, or pitch
    # classes. Returns a Chord, or nil when no quality matches.
    def identify(notes, key: @key)
      key = normalize_key(key)
      ordered_pcs = Tonewright.pcs_from_notes(notes, sort: false)
      pcs = ordered_pcs.sort
      return nil if pcs.empty?

      root_hint = ordered_pcs.first
      candidates = []
      pcs.each do |root|
        intervals = pcs.map { |pc| (pc - root) % 12 }.sort
        Chord::QUALITIES.each do |quality, meta|
          next unless meta[:intervals] == intervals

          chord = Chord.new(root_pc: root, quality: quality, pcs: pcs, bass_pc: root_hint)
          candidates << {
            chord: chord,
            score: score_for(chord, root_hint, key: key)
          }
        end
      end
      return nil if candidates.empty?

      candidates.min_by { |entry| [-entry[:score], entry[:chord].root_pc] }[:chord]
    end

    # Identify a chord, raising UnknownChordError when no quality matches.
    def identify!(notes, key: @key)
      identify(notes, key: key) ||
        raise(UnknownChordError, "no known chord matches #{notes.inspect}")
    end

    private

    def normalize_key(key)
      return key if key.nil? || key.is_a?(Key)
      return Key.parse(key) if key.is_a?(String)

      raise ArgumentError, "key must be a Tonewright::Key or key name"
    end

    def score_for(chord, root_hint, key:)
      score = 0
      score += 100 if chord.root_pc == root_hint
      score += 10 if key&.scale_pc?(chord.root_pc)
      score
    end
  end
end
