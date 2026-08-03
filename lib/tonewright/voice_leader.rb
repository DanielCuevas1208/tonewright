# frozen_string_literal: true

module Tonewright
  # Suggests smooth voice leading between chords.
  #
  # Each voice of the source chord moves to the nearest note of the target
  # chord. A brute-force search over octave placements keeps voices from
  # crossing and minimizes total movement. Common tones stay put.
  class VoiceLeader
    # The voice-leading plan from one chord to the next.
    class Leading
      attr_reader :from_chord, :to_chord, :movements

      def initialize(from_chord, to_chord, movements)
        @from_chord = from_chord
        @to_chord = to_chord
        @movements = movements
      end

      # Total semitones moved by all voices.
      def total_movement
        @movements.sum { |movement| movement[:semitones] }
      end

      # Number of voices that stay on the same pitch.
      def common_tones
        @movements.count { |movement| movement[:semitones].zero? }
      end

      def smooth?
        common_tones.positive? && total_movement <= 6
      end

      def to_s
        steps = @movements.map do |movement|
          "#{movement[:from].midi}->#{movement[:to].midi}"
        end
        "common #{common_tones}, move #{total_movement} (#{steps.join(" ")})"
      end
    end

    def self.lead(from_chord, to_chord, voices: 3, octave: 4)
      new.lead(from_chord, to_chord, voices: voices, octave: octave)
    end

    # Voice-lead every step of a chord sequence. Returns an array of Leading.
    def self.lead_progression(chords, voices: 3, octave: 4)
      chords.each_cons(2).map do |from, to|
        lead(from, to, voices: voices, octave: octave)
      end
    end

    def lead(from_chord, to_chord, voices: 3, octave: 4)
      validate_options!(voices, octave)
      from_pitches = from_chord.voicing(octave: octave)
      from_pitches += from_chord.voicing(octave: octave + 1) if from_pitches.size < voices
      from_pitches = from_pitches.first(voices)

      candidates = from_pitches.map do |from_pitch|
        octave_candidates(from_pitch, to_chord.pcs)
      end

      _, plan = search(candidates, from_pitches, 0, -1, 0, [])
      raise ExportError, "no voice-leading plan for #{from_chord} to #{to_chord}" unless plan

      movements = from_pitches.each_with_index.map do |from_pitch, index|
        target = plan[index]
        { from: from_pitch, to: target, semitones: (target.midi - from_pitch.midi).abs }
      end
      Leading.new(from_chord, to_chord, movements)
    end

    private

    # Candidate target pitches for one voice: every target pitch class
    # placed one octave below, on, and above the source pitch.
    def octave_candidates(from_pitch, target_pcs)
      candidates = target_pcs.flat_map do |target_pc|
        (-1..1).map do |octave|
          base = from_pitch.midi + (12 * octave)
          base + ((target_pc - base) % 12)
        end
      end
      candidates.grep(0..127).map { |midi| Pitch.new(midi) }.sort
    end

    # Depth-first search that keeps voices in ascending order and minimizes
    # total movement. Equal-cost plans keep the first found, so the result
    # is deterministic for a given input.
    def search(candidates, from_pitches, index, previous_midi, cost, chosen)
      return [cost, chosen] if index == from_pitches.size

      best = nil
      candidates[index].each do |pitch|
        next unless pitch.midi > previous_midi

        new_cost = cost + (pitch.midi - from_pitches[index].midi).abs
        plan_cost, plan = search(candidates, from_pitches, index + 1,
                                 pitch.midi, new_cost, chosen + [pitch])
        best = [plan_cost, plan] if plan_cost && (best.nil? || plan_cost < best[0])
      end
      best
    end

    def validate_options!(voices, octave)
      unless voices.is_a?(Integer) && voices.positive?
        raise ArgumentError, "voices must be a positive integer"
      end
      return if octave.is_a?(Integer) && (-1..9).cover?(octave)

      raise ArgumentError, "octave must be an integer from -1 through 9"
    end
  end
end
