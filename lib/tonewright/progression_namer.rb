# frozen_string_literal: true

module Tonewright
  # Names common progressions from their scale degrees.
  #
  # Matching uses the scale degree of each chord root. The degree sequence of
  # the progression is compared against a small table of well-known patterns.
  class ProgressionNamer
    # A recognised progression.
    Naming = Struct.new(:name, :description, :roman, :degrees) do
      def to_s
        "#{roman} (#{name})"
      end
    end

    PATTERNS = [
      { degrees: [1, 5, 6, 3, 4, 1, 4, 5], name: "Pachelbel's Canon",
        description: "I V vi iii IV I IV V" },
      { degrees: [1, 6, 4, 5], name: "50s progression",
        description: "I vi IV V" },
      { degrees: [1, 5, 6, 4], name: "pop progression",
        description: "I V vi IV" },
      { degrees: [6, 4, 1, 5], name: "pop-punk progression",
        description: "vi IV I V" },
      { degrees: [1, 6, 2, 5], name: "rhythm-changes turnaround",
        description: "I vi ii V" },
      { degrees: [2, 5, 1], name: "jazz turnaround",
        description: "ii V I" },
      { degrees: [1, 4, 1, 5], name: "blues turnaround",
        description: "I IV I V" },
      { degrees: [1, 4, 5], name: "three-chord progression",
        description: "I IV V" }
    ].sort_by { |pattern| -pattern[:degrees].size }.freeze

    def self.name(progression)
      new.name(progression)
    end

    # Return a Naming when the progression matches a known pattern.
    def name(progression)
      degrees = progression.chords.map { |chord| degree_of(chord, progression.key) }
      pattern = PATTERNS.find { |entry| entry[:degrees] == degrees } ||
                opening_pattern(degrees)
      return nil unless pattern

      Naming.new(pattern[:name], pattern[:description],
                 progression.roman_numerals.join(" "), degrees)
    end

    private

    # The scale degree (1..7) of a chord root, by its letter in the key.
    def degree_of(chord, key)
      spelling = key.root_spelling(chord.root_pc)
      degree = key.degree_letters.index(spelling[:letter])
      degree && (degree + 1)
    end

    # A pattern that only forms the opening of a longer progression.
    def opening_pattern(degrees)
      PATTERNS.find { |entry| degrees[0, entry[:degrees].size] == entry[:degrees] }
    end
  end
end
