# frozen_string_literal: true

module Tonewright
  # A chord: a root pitch class plus a quality such as major or dominant 7.
  #
  # The quality owns an interval template, so the chord pitch classes follow
  # from the root and quality. Chord names and note spellings depend on a Key
  # so enharmonic spellings stay consistent inside the key.
  class Chord
    # Letter distance of each chord-tone interval from the root. Stacked
    # thirds use offsets 2, 4, and 6; sus and sixth chords use their own.
    INTERVAL_LETTER_OFFSET = {
      0 => 0, 2 => 1, 3 => 2, 4 => 2, 5 => 3, 6 => 4,
      7 => 4, 8 => 4, 9 => 5, 10 => 6, 11 => 6
    }.freeze

    QUALITIES = {
      major: { intervals: [0, 4, 7],      suffix: "",        xml_kind: "major" },
      minor: { intervals: [0, 3, 7],      suffix: "m",       xml_kind: "minor" },
      diminished: { intervals: [0, 3, 6], suffix: "dim", xml_kind: "diminished" },
      augmented: { intervals: [0, 4, 8], suffix: "aug", xml_kind: "augmented" },
      sus2: { intervals: [0, 2, 7], suffix: "sus2",
              xml_kind: "suspended-second" },
      sus4: { intervals: [0, 5, 7], suffix: "sus4",
              xml_kind: "suspended-fourth" },
      dominant7: { intervals: [0, 4, 7, 10], suffix: "7", xml_kind: "dominant" },
      major7: { intervals: [0, 4, 7, 11], suffix: "maj7",
                xml_kind: "major-seventh" },
      minor7: { intervals: [0, 3, 7, 10], suffix: "m7",
                xml_kind: "minor-seventh" },
      half_diminished7: { intervals: [0, 3, 6, 10], suffix: "m7b5",
                          xml_kind: "half-diminished" },
      diminished7: { intervals: [0, 3, 6, 9], suffix: "dim7",
                     xml_kind: "diminished-seventh" },
      minor_major7: { intervals: [0, 3, 7, 11], suffix: "m(maj7)",
                      xml_kind: "minor-major-seventh" },
      major6: { intervals: [0, 4, 7, 9], suffix: "6", xml_kind: "major-sixth" },
      minor6: { intervals: [0, 3, 7, 9], suffix: "m6", xml_kind: "minor-sixth" }
    }.freeze

    # Diatonic triad quality for each degree of a major key.
    MAJOR_TRIADS = %i[major minor minor major major minor diminished].freeze
    # Diatonic triad quality for each degree of a natural-minor key.
    MINOR_TRIADS = %i[minor diminished major minor minor major major].freeze

    attr_reader :root_pc, :quality, :pcs, :bass_pc

    def initialize(root_pc:, quality:, pcs: nil, bass_pc: nil)
      @root_pc = root_pc % 12
      @quality = quality.to_sym
      raise ArgumentError, "unknown quality #{quality.inspect}" unless QUALITIES.key?(@quality)

      @intervals = QUALITIES[@quality][:intervals].freeze
      source_pcs = pcs || @intervals.map { |interval| (@root_pc + interval) % 12 }
      @pcs = source_pcs.map { |pc| pc % 12 }.uniq.sort.freeze
      @bass_pc = (bass_pc || @root_pc) % 12
    end

    # Interval template of the quality, root interval first.
    attr_reader :intervals

    # Number of distinct pitch classes in the chord.
    def size
      @pcs.size
    end

    def seventh?
      @intervals.size >= 4
    end

    def triad?
      @intervals.size == 3
    end

    # True when every chord pitch class appears in the key's scale.
    def diatonic_in?(key)
      @pcs.all? { |pc| key.diatonic_pcs.include?(pc) }
    end

    # True when the root is a scale degree of the key.
    def diatonic_root?(key)
      key.scale_pc?(@root_pc)
    end

    # True when the bass is a different pitch class from the root.
    def inverted?
      @bass_pc != @root_pc
    end

    # Chord name, for example "Cmaj7", "Amin", or "C/E" for a slash chord.
    # Spelling follows the key.
    def name(key = Key.major(@root_pc))
      spelling = key.root_spelling(@root_pc)
      accidental = Pitch.accidental_string(spelling[:alter])
      root_name = "#{Pitch::LETTERS[spelling[:letter]]}#{accidental}#{QUALITIES[@quality][:suffix]}"
      return root_name if @bass_pc == @root_pc

      bass_spelling = key.root_spelling(@bass_pc)
      bass_accidental = Pitch.accidental_string(bass_spelling[:alter])
      "#{root_name}/#{Pitch::LETTERS[bass_spelling[:letter]]}#{bass_accidental}"
    end

    # Voicing starting at the given octave. The bass pitch class sits at the
    # bottom, then the remaining chord tones stack above it in ascending
    # order. Returns an array of Pitch objects.
    def voicing(octave: 4, bass: nil)
      bass_pc = (bass || @bass_pc) % 12
      order = voicing_pcs(bass_pc)
      pitches = [Pitch.new(bass_midi(octave, bass_pc))]
      order.drop(1).each do |pc|
        step = (pc - pitches.last.pc) % 12
        pitches << Pitch.new(pitches.last.midi + step)
      end
      pitches
    end

    # Pitch classes in voicing order: the bass first, then the chord tones
    # above it in ascending order. A bass outside the chord tones joins first.
    def voicing_pcs(bass_pc = @bass_pc)
      tones = @pcs.dup
      tones << bass_pc unless tones.include?(bass_pc)
      tones.sort_by { |pc| (pc - bass_pc) % 12 }
    end

    # Spell the chord tones for a key in voicing order. Chord tones keep the
    # root-letter anchor, so a chord on B-flat in a flat key spells its tones
    # with flats. A bass outside the chord tones gets the key's own spelling.
    def note_spellings(key)
      root_letter = key.root_spelling(@root_pc)[:letter]
      voicing_pcs.map do |pc|
        if @pcs.include?(pc)
          interval = (pc - @root_pc) % 12
          letter = (root_letter + letter_offset(interval)) % 7
          key.alteration(letter, pc)
        else
          key.root_spelling(pc)
        end
      end
    end

    # MIDI number of the root in the given octave.
    def root_midi(octave = 4)
      (12 * (octave + 1)) + @root_pc
    end

    # MIDI number of the bass pitch class in the given octave.
    def bass_midi(octave = 4, bass_pc = @bass_pc)
      (12 * (octave + 1)) + (bass_pc % 12)
    end

    # Build a chord from a name such as "C", "F#m7", "Bbmaj7", or "C/E".
    # An optional bass note after "/" marks an inversion or slash chord.
    # Quality and root letter come from the name itself.
    def self.from_name(name)
      base, bass = name.strip.split("/", 2)
      match = /\A([A-Ga-g])([#\u266Fb\u266D]*)([^\s]*)\z/.match(base)
      raise ParseError, "cannot parse chord name #{name.inspect}" unless match

      letter = Pitch::LETTERS.index(match[1].upcase)
      alter = match[2].to_s.chars.sum do |symbol|
        ["#", "\u266F"].include?(symbol) ? 1 : -1
      end
      root_pc = (Pitch::NATURAL_PC[letter] + alter) % 12
      bass_pc = bass && note_pc_from_name(bass)
      new(root_pc: root_pc, quality: quality_from_suffix(match[3]), bass_pc: bass_pc)
    end

    # Quality from a chord suffix such as "maj7", "m7", or "dim".
    def self.quality_from_suffix(suffix)
      case suffix
      when "", "maj" then :major
      when "m" then :minor
      when "maj7" then :major7
      when "7" then :dominant7
      when "m7" then :minor7
      when "dim7", "\u00B07", "o7" then :diminished7
      when "dim", "\u00B0", "o" then :diminished
      when "\u00F87", "m7b5" then :half_diminished7
      when "sus2" then :sus2
      when "sus4" then :sus4
      when "aug", "+" then :augmented
      when "6" then :major6
      when "m6" then :minor6
      when "m(maj7)" then :minor_major7
      else raise ParseError, "unknown chord suffix #{suffix.inspect}"
      end
    end

    def ==(other)
      other.is_a?(Chord) && other.root_pc == @root_pc &&
        other.quality == @quality && other.bass_pc == @bass_pc
    end
    alias eql? ==

    def hash
      [self.class, @root_pc, @quality, @bass_pc].hash
    end

    def inspect
      "#<Tonewright::Chord #{name}>"
    end

    private

    # Pitch class of a note name such as "E", "Eb", or "F#" used as a bass.
    def self.note_pc_from_name(name)
      match = /\A([A-Ga-g])([#\u266Fb\u266D]*)\z/.match(name.strip)
      raise ParseError, "cannot parse bass note #{name.inspect}" unless match

      letter = Pitch::LETTERS.index(match[1].upcase)
      alter = match[2].to_s.chars.sum do |symbol|
        ["#", "\u266F"].include?(symbol) ? 1 : -1
      end
      (Pitch::NATURAL_PC[letter] + alter) % 12
    end
    private_class_method :note_pc_from_name

    def letter_offset(interval)
      return 6 if @quality == :diminished7 && interval == 9

      INTERVAL_LETTER_OFFSET.fetch(interval)
    end
  end
end
