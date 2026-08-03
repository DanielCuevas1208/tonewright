# frozen_string_literal: true

module Tonewright
  # Labels chords with roman numerals and detects key changes.
  #
  # Analysis walks the chords left to right. A chord that fits the current
  # key gets a numeral in that key. A chord that does not fit either marks a
  # modulation, reads as a secondary dominant, or reads as a borrowed or
  # chromatic chord.
  #
  # Modulation is a heuristic. A target key is a modulation when at least two
  # following chords fit it and one of those chords lands on its tonic or
  # dominant. Chords that only fit one target chord read as secondary
  # dominants instead.
  class RomanAnalyzer
    SEVENTH_MAJOR = %i[major7 minor7 minor7 major7 dominant7 minor7 half_diminished7].freeze
    SEVENTH_MINOR = %i[minor7 half_diminished7 major7 minor7 minor7 major7 dominant7].freeze

    UPPER_QUALITIES = %i[major augmented sus2 sus4 dominant7 major7 major6].freeze

    ROMAN_VALUES = {
      "I" => 1, "II" => 2, "III" => 3, "IV" => 4,
      "V" => 5, "VI" => 6, "VII" => 7
    }.freeze

    QUALITY_SUFFIX = {
      major: "", minor: "", diminished: "\u00B0", augmented: "+",
      sus2: "sus2", sus4: "sus4",
      dominant7: "7", major7: "maj7", minor7: "7",
      half_diminished7: "\u00F87", diminished7: "\u00B07",
      minor_major7: "maj7", major6: "6", minor6: "6"
    }.freeze

    # One labelled chord inside an analysis result.
    Entry = Struct.new(:chord, :key, :numeral, :description, :modulation) do
      def modulation?
        !modulation.nil?
      end

      def chromatic?
        !description.nil? && modulation.nil?
      end
    end

    # A detected move from one key to another.
    Modulation = Struct.new(:from, :to)

    # The full analysis of a progression.
    class Result
      attr_reader :entries, :home_key

      def initialize(entries, home_key)
        @entries = entries
        @home_key = home_key
      end

      def numerals
        entries.map(&:numeral)
      end

      def modulations
        entries.select(&:modulation?)
      end

      def to_s
        numerals.join(" ")
      end
    end

    def self.analyze(chords, key)
      new(key).analyze(chords)
    end

    # Split a roman numeral into a root pitch class and a quality.
    def self.parse_numeral(numeral, key)
      match = /\A([#\u266Fb\u266D]*)([ivIV]+)([^\s]*)\z/.match(numeral.strip)
      raise ParseError, "cannot parse numeral #{numeral.inspect}" unless match

      value = ROMAN_VALUES.fetch(match[2].upcase) do
        raise ParseError, "numeral degree out of range: #{numeral}"
      end
      degree = value - 1

      offset = match[1].chars.sum { |char| ["#", "\u266F"].include?(char) ? 1 : -1 }
      quality = quality_from_numeral(match[2], match[3])

      root_pc = (key.degree_pcs[degree] + offset) % 12
      if key.minor? && degree == 6 && %i[diminished diminished7].include?(quality)
        root_pc = (root_pc + 1) % 12
      end
      { root_pc: root_pc, quality: quality }
    end

    def initialize(home_key)
      @home_key = home_key
    end

    def analyze(chords)
      current = @home_key
      entries = chords.each_with_index.map do |chord, index|
        entry, current = analyze_chord(chords, index, chord, current)
        entry
      end
      Result.new(entries, @home_key)
    end

    private

    def analyze_chord(chords, index, chord, current)
      if chord.diatonic_in?(current)
        numeral = simple_numeral(chord, current) || altered_numeral(chord, current)
        return [Entry.new(chord, current, numeral, nil, nil), current]
      end

      simple = simple_numeral(chord, current)
      return [Entry.new(chord, current, simple, nil, nil), current] if simple

      previous = current
      return home_entry(chord, previous) if current != @home_key && chord.diatonic_in?(@home_key)

      target = best_target(chords, index, current)
      return modulation_entry(chord, previous, target) if target

      [chromatic_entry(chord, current), current]
    end

    def home_entry(chord, previous)
      current = @home_key
      numeral = simple_numeral(chord, current) || altered_numeral(chord, current)
      entry = Entry.new(chord, current, numeral, "returns to #{@home_key}",
                        Modulation.new(previous, current))
      [entry, current]
    end

    def modulation_entry(chord, previous, target)
      current = target[:key]
      numeral = simple_numeral(chord, current) || altered_numeral(chord, current)
      entry = Entry.new(chord, current, numeral, "modulates to #{current}",
                        Modulation.new(previous, current))
      [entry, current]
    end

    def chromatic_entry(chord, current)
      secondary_dominant = secondary(chord, current)
      if secondary_dominant
        Entry.new(chord, current, secondary_dominant[:numeral],
                  secondary_dominant[:description], nil)
      else
        Entry.new(chord, current, altered_numeral(chord, current),
                  "borrowed or chromatic chord", nil)
      end
    end

    def simple_numeral(chord, key)
      if key.minor? && chord.root_pc == ((key.tonic_pc + 11) % 12) &&
         %i[diminished diminished7].include?(chord.quality)
        return chord.quality == :diminished7 ? "vii\u00B07" : "vii\u00B0"
      end

      degree = key.degree_pcs.index(chord.root_pc)
      return nil unless degree

      expected_triad = key.major? ? Chord::MAJOR_TRIADS[degree] : Chord::MINOR_TRIADS[degree]
      expected_seventh = key.major? ? SEVENTH_MAJOR[degree] : SEVENTH_MINOR[degree]
      diatonic = [expected_triad, expected_seventh].include?(chord.quality)
      borrowed_four = key.minor? && degree == 4 &&
                      %i[major major7 dominant7].include?(chord.quality)
      render_roman(degree, chord.quality) if diatonic || borrowed_four
    end

    def altered_numeral(chord, key)
      spelling = key.root_spelling(chord.root_pc)
      degree = key.degree_letters.index(spelling[:letter])
      accidental = Pitch.accidental_string(spelling[:alter])
      accidental + render_roman(degree, chord.quality)
    end

    # A major or dominant chord whose root sits a fifth above a diatonic
    # degree reads as that degree's secondary dominant.
    def secondary(chord, key)
      return nil unless %i[major major7 dominant7].include?(chord.quality)

      target = (0...7).find { |degree| (key.degree_pcs[degree] + 7) % 12 == chord.root_pc }
      return nil unless target

      target_quality = key.major? ? Chord::MAJOR_TRIADS[target] : Chord::MINOR_TRIADS[target]
      target_roman = render_roman(target, target_quality)
      lead = case chord.quality
             when :dominant7 then "V7"
             when :major7 then "Vmaj7"
             else "V"
             end
      { numeral: "#{lead}/#{target_roman}",
        description: "secondary dominant of #{target_roman}" }
    end

    def best_target(chords, index, current)
      scored = target_scores(chords, index, current)
      strong_start = scored.select do |score|
        score[:run] >= 3 && score[:arrival] &&
          (score[:dominant_start].positive? || score[:tonic_start].positive?)
      end
      return nil if strong_start.empty?

      strong_start.min_by do |score|
        [-score[:run], -score[:dominant_start], -score[:tonic_start],
         -score[:related], score[:tonic], score[:major]]
      end
    end

    def target_scores(chords, index, current)
      chord = chords[index]
      keys = Key.all.reject { |key| key == current }.select do |key|
        chord.diatonic_in?(key)
      end
      keys.map { |key| target_score(chords, index, current, key) }
    end

    def target_score(chords, index, current, key)
      chord = chords[index]
      run = diatonic_run(chords, index, key)
      arrival = (index...(index + run)).any? do |j|
        [key.tonic_pc, (key.tonic_pc + 7) % 12].include?(chords[j].root_pc)
      end
      {
        key: key,
        run: run,
        arrival: arrival,
        dominant_start: chord.root_pc == ((key.tonic_pc + 7) % 12) ? 1 : 0,
        tonic_start: chord.root_pc == key.tonic_pc ? 1 : 0,
        related: (key.scale_pcs & current.scale_pcs).size,
        tonic: key.tonic_pc,
        major: key.major? ? 0 : 1
      }
    end

    def diatonic_run(chords, index, key)
      run = 0
      (index...chords.size).each do |position|
        break unless chords[position].diatonic_in?(key)

        run += 1
      end
      run
    end

    def render_roman(degree, quality)
      base = Key::ROMAN_BASE[degree]
      text = UPPER_QUALITIES.include?(quality) ? base : base.downcase
      text + QUALITY_SUFFIX[quality]
    end

    def self.quality_from_numeral(roman, suffix)
      uppercase = roman.match?(/[IV]/)
      case suffix
      when "", "m" then uppercase ? :major : :minor
      when "maj7" then uppercase ? :major7 : :minor_major7
      when "7" then uppercase ? :dominant7 : :minor7
      when "6" then uppercase ? :major6 : :minor6
      when "m6" then :minor6
      when "dim7", "\u00B07", "o7" then :diminished7
      when "dim", "\u00B0", "o" then :diminished
      when "\u00F87", "m7b5" then :half_diminished7
      when "sus2" then :sus2
      when "sus4" then :sus4
      when "aug", "+" then :augmented
      else raise ParseError, "unknown numeral suffix #{suffix.inspect}"
      end
    end
    private_class_method :quality_from_numeral
  end
end
