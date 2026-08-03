# frozen_string_literal: true

module Tonewright
  # A tonal key: a tonic pitch class plus a major or minor mode.
  #
  # A Key owns spelling rules. Given a pitch class, it returns a letter and
  # an alteration, so chord roots and notes get consistent names inside the
  # key. Diatonic chords and roman-numeral construction hang off the Key too.
  class Key
    MAJOR_INTERVALS = [0, 2, 4, 5, 7, 9, 11].freeze
    MINOR_INTERVALS = [0, 2, 3, 5, 7, 8, 10].freeze
    # Pitch classes that a minor key reads as natural, plus the raised seventh.
    MINOR_EXTRA_PCS = [11].freeze

    ROMAN_BASE = %w[I II III IV V VI VII].freeze

    attr_reader :tonic_pc, :mode, :tonic_letter

    def initialize(tonic_pc, mode = :major, tonic_letter: nil)
      @tonic_pc = tonic_pc % 12
      @mode = mode.to_sym
      raise ArgumentError, "unknown mode #{mode}" unless %i[major minor].include?(@mode)

      @tonic_letter = tonic_letter || default_tonic_letter
    end

    def major?
      @mode == :major
    end

    def minor?
      @mode == :minor
    end

    # Pitch class of each scale degree, degree 0 being the tonic.
    def degree_pcs
      intervals = major? ? MAJOR_INTERVALS : MINOR_INTERVALS
      intervals.map { |interval| (@tonic_pc + interval) % 12 }
    end

    # Letter index (into Pitch::LETTERS) of each scale degree.
    def degree_letters
      (0...7).map { |i| (@tonic_letter + i) % 7 }
    end

    # Pitch classes of the natural scale.
    def scale_pcs
      degree_pcs
    end

    # Pitch classes a chord may use and still count as diatonic.
    # For minor keys this adds the raised seventh, the harmonic minor tone.
    def diatonic_pcs
      return degree_pcs if major?

      (degree_pcs + [(@tonic_pc + MINOR_EXTRA_PCS.first) % 12]).uniq.sort
    end

    def scale_pc?(pc)
      degree_pcs.include?(pc % 12)
    end

    # Number of sharps (positive) or flats (negative) in the key signature.
    def fifths
      flats = 0
      sharps = 0
      degree_pcs.each_with_index do |pc, i|
        natural = Pitch::NATURAL_PC[degree_letters[i]]
        difference = (pc - natural + 12) % 12
        difference -= 12 if difference > 6
        flats += 1 if difference.negative?
        sharps += 1 if difference.positive?
      end
      flats.positive? ? -flats : sharps
    end

    # Spell a pitch class as a letter index and an alteration.
    #
    # Diatonic pitch classes return their scale letter. Chromatic pitch
    # classes prefer flat spellings, which fits borrowed chords. Minor keys
    # keep the raised leading tone (and raised sixth) sharp, which fits
    # harmonic-minor harmony. The alteration is measured from the letter's
    # natural pitch, so a flat key spells B-flat, not B.
    def root_spelling(pc)
      pc %= 12
      di = letter_for_pc(pc)
      return alteration(di[:letter], pc) if di[:diatonic]

      sharp_tones = minor? ? [6, 8] : []
      if sharp_tones.include?(pc)
        sharp = letter_for_pc((pc - 1) % 12)
        return alteration(sharp[:letter], pc) if sharp[:diatonic]
      end

      up_one = letter_for_pc((pc + 1) % 12)
      return alteration(up_one[:letter], pc) if up_one[:diatonic]

      up_two = letter_for_pc((pc + 2) % 12)
      return alteration(up_two[:letter], pc) if up_two[:diatonic]

      down_one = letter_for_pc((pc - 1) % 12)
      alteration(down_one[:letter], pc)
    end

    # Letter index and diatonic flag for a pitch class.
    def letter_for_pc(pc)
      index = degree_pcs.index(pc % 12)
      { letter: index && degree_letters[index], diatonic: !index.nil? }
    end

    # Pitch class of the given letter index in this key.
    def diatonic_pc_for_letter(letter)
      index = degree_letters.index(letter)
      index && degree_pcs[index]
    end

    # Alteration of a pitch class from its letter's natural pitch.
    def alteration(letter, pc)
      alter = (pc - Pitch::NATURAL_PC[letter]) % 12
      alter -= 12 if alter > 6
      { letter: letter, alter: alter }
    end

    # Full name of a MIDI pitch as spelled in this key, for example "F#4".
    def spell(midi)
      pitch = Pitch.new(midi)
      spelling = root_spelling(pitch.pc)
      accidental = Pitch.accidental_string(spelling[:alter])
      "#{Pitch::LETTERS[spelling[:letter]]}#{accidental}#{pitch.octave}"
    end

    # The seven diatonic triads, one per scale degree.
    def diatonic_chords
      (0...7).map do |i|
        quality = major? ? Chord::MAJOR_TRIADS[i] : Chord::MINOR_TRIADS[i]
        Chord.new(root_pc: degree_pcs[i], quality: quality)
      end
    end

    # Build a chord from a roman numeral such as "IV", "V7", "vi", or "bVII".
    def chord_for(numeral)
      parts = RomanAnalyzer.parse_numeral(numeral, self)
      Chord.new(root_pc: parts[:root_pc], quality: parts[:quality])
    end

    def name
      letter = Pitch::LETTERS[@tonic_letter] + Pitch.accidental_string(tonic_alter)
      "#{letter} #{@mode}"
    end

    def to_s
      name
    end

    def ==(other)
      other.is_a?(Key) && other.tonic_pc == @tonic_pc && other.mode == @mode
    end
    alias eql? ==

    def hash
      [self.class, @tonic_pc, @mode].hash
    end

    def inspect
      "#<Tonewright::Key #{name}>"
    end

    class << self
      # Build a key from a tonic pitch class or a name such as "C" or "F# minor".
      def parse(name)
        match = /\A([A-Ga-g])([#\u266Fb\u266D]*)\s*(minor|m|maj|major)?\z/.match(name.strip)
        raise ParseError, "cannot parse key name #{name.inspect}" unless match

        letter = Pitch::LETTERS.index(match[1].upcase)
        alter = match[2].to_s.chars.sum do |symbol|
          ["#", "\u266F"].include?(symbol) ? 1 : -1
        end
        pc = (Pitch::NATURAL_PC[letter] + alter) % 12
        mode = %w[m minor].include?(match[3]) ? :minor : :major
        new(pc, mode, tonic_letter: letter)
      end

      def major(tonic)
        build(tonic, :major)
      end

      def minor(tonic)
        build(tonic, :minor)
      end

      # All 12 major and 12 minor keys, ordered by tonic pitch class.
      def all
        @all ||= begin
          majors = (0..11).map { |pc| new(pc, :major) }
          minors = (0..11).map { |pc| new(pc, :minor) }
          majors + minors
        end
      end

      private

      def build(tonic, mode)
        if tonic.is_a?(String)
          parsed = parse(tonic)
          return new(parsed.tonic_pc, mode, tonic_letter: parsed.tonic_letter)
        end

        new(tonic % 12, mode)
      end
    end

    private

    def tonic_alter
      spelling = root_spelling(@tonic_pc)
      spelling[:alter]
    end

    def default_tonic_letter
      case @tonic_pc
      when 1, 3, 8, 10 then Pitch.natural_letter((@tonic_pc + 1) % 12)
      when 6 then Pitch.natural_letter((@tonic_pc - 1) % 12)
      else Pitch.natural_letter(@tonic_pc)
      end
    end
  end
end
