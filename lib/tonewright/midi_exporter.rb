# frozen_string_literal: true

module Tonewright
  # Renders a progression as a Standard MIDI File (SMF format 1).
  #
  # Track 0 carries tempo and meter. Track 1 plays each chord as whole-note
  # block chords. Quarter-note resolution is 480 ticks.
  class MidiExporter
    PPQ = 480
    CHANNEL = 0
    VELOCITY = 80

    def initialize(progression, tempo: 120)
      unless tempo.is_a?(Numeric) && tempo.positive?
        raise ArgumentError, "tempo must be a positive number"
      end

      @progression = progression
      @tempo = tempo
    end

    def to_binary
      +"MThd".b +
        "\x00\x00\x00\x06".b +
        [1, 2, PPQ].pack("nnn") +
        conductor_track +
        notes_track
    end

    def write(path)
      File.binwrite(path, to_binary)
    end

    private

    def conductor_track
      events = +"".b
      events << ("\x00".b + "\xFF\x51\x03".b + us_per_quarter_bytes)
      events << ("\x00".b + "\xFF\x58\x04".b + [4, 2, 24, 8].pack("C4"))
      events << ("\x00".b + "\xFF\x03".b + [9].pack("C") + "Tonewright".b)
      events << ("\x00".b + "\xFF\x2F\x00".b)
      track_chunk(events)
    end

    def notes_track
      events = +"".b
      events << ("\x00".b + "\xFF\x03".b + [5].pack("C") + "Piano".b)
      events << ("\x00".b + "\xC0".b + [CHANNEL].pack("C"))
      @progression.chords.each_with_index do |chord, index|
        events << chord_events(chord, @progression.durations[index])
      end
      events << ("\x00".b + "\xFF\x2F\x00".b)
      track_chunk(events)
    end

    # Note-on and note-off bytes for one chord.
    def chord_events(chord, beats)
      pitches = chord.voicing(octave: 4).map(&:midi)
      events = +"".b
      pitches.each { |pitch| events << note_on(pitch) }
      duration = (PPQ * beats).round
      events << (vlq(duration) + note_off(pitches.first))
      pitches.drop(1).each { |pitch| events << ("\x00".b + note_off(pitch)) }
      events
    end

    def note_on(pitch)
      vlq(0) + [0x90 | CHANNEL].pack("C") + [pitch, VELOCITY].pack("C2")
    end

    def note_off(pitch)
      [0x80 | CHANNEL].pack("C") + [pitch, 0].pack("C2")
    end

    def us_per_quarter_bytes
      microseconds = (60_000_000 / @tempo).round
      [microseconds].pack("N")[1, 3]
    end

    def track_chunk(body)
      "MTrk".b + [body.bytesize].pack("N") + body
    end

    # MIDI variable-length quantity.
    def vlq(value)
      buffer = [value & 0x7F]
      value >>= 7
      while value.positive?
        buffer.prepend((value & 0x7F) | 0x80)
        value >>= 7
      end
      buffer.pack("C*")
    end
  end
end
