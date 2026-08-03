# frozen_string_literal: true

module Tonewright
  # A musical pitch as a MIDI note number (0..127, where 60 is middle C).
  #
  # A Pitch has no spelling of its own. Spelling depends on a Key, so a Pitch
  # renders its name through the spelling rules of that key.
  class Pitch
    LETTERS = %w[C D E F G A B].freeze
    # MIDI pitch class (0..11) to the index of its natural letter.
    NATURAL_LETTER = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6].freeze
    # MIDI pitch class of each natural letter C..B.
    NATURAL_PC = [0, 2, 4, 5, 7, 9, 11].freeze
    # Octave number assigned to a given MIDI note (middle C is octave 4).
    OCTAVE_BASE = 60

    attr_reader :midi

    def initialize(midi)
      @midi = Integer(midi)
      return if (0..127).cover?(@midi)

      raise ArgumentError, "MIDI pitch must be within 0..127, got #{midi}"
    end

    # Pitch class of the note, 0 for C up to 11 for B.
    def pc
      @midi % 12
    end

    # Octave number. Middle C (MIDI 60) is octave 4.
    def octave
      (@midi / 12) - 1
    end

    # Name of the pitch as spelled in the given key, for example "C#4".
    def name(key)
      spelling = key.root_spelling(pc)
      accidental = Pitch.accidental_string(spelling[:alter])
      "#{LETTERS[spelling[:letter]]}#{accidental}#{octave}"
    end

    def transpose(semitones)
      self.class.new(@midi + semitones)
    end

    def +(other)
      transpose(other)
    end

    def <=>(other)
      @midi <=> other.midi
    end

    def ==(other)
      other.is_a?(Pitch) && @midi == other.midi
    end
    alias eql? ==

    def hash
      [self.class, @midi].hash
    end

    def to_s
      name(Key.major("C"))
    end

    def inspect
      "#<Tonewright::Pitch midi=#{@midi}>"
    end

    class << self
      # Parse a note name such as "C4", "F#3", "Bb", or "a2" into a Pitch.
      # A name without an octave defaults to octave 4.
      def parse(name)
        match = /\A([A-Ga-g])([#\u266Fb\u266D]*)(-?\d+)?\z/.match(name.strip)
        raise ParseError, "cannot parse note name #{name.inspect}" unless match

        letter = match[1].upcase
        octave = match[3] ? match[3].to_i : 4
        pc = NATURAL_PC[LETTERS.index(letter)]
        match[2].each_char do |symbol|
          pc += ["#", "\u266F"].include?(symbol) ? 1 : -1
        end
        new((12 * (octave + 1)) + (pc % 12))
      end

      # Accidental text for an alteration: "bb", "b", "", "#", "##".
      def accidental_string(alter)
        if alter.positive?
          "#" * alter
        elsif alter.negative?
          "b" * -alter
        else
          ""
        end
      end

      # Index in Pitch::LETTERS for the natural letter of a pitch class.
      def natural_letter(pc)
        NATURAL_LETTER[pc % 12]
      end
    end
  end
end
