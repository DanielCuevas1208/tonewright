# frozen_string_literal: true

module Tonewright
  # Renders a progression as a MusicXML 3.1 document.
  #
  # The output is a single piano part. Each chord fills one measure with a
  # harmony element and a root-position whole-note chord on the treble staff.
  class MusicXMLExporter
    def initialize(progression, title: "Tonewright progression", composer: "Tonewright")
      @progression = progression
      @title = title
      @composer = composer
    end

    def to_xml
      xml = +""
      xml << declaration
      xml << identification
      xml << "<part-list>"
      xml << part_entry
      xml << "</part-list>"
      xml << "<part id=\"P1\">"
      @progression.chords.each_with_index do |chord, index|
        xml << measure(chord, index)
      end
      xml << "</part>"
      xml << "</score-partwise>"
      xml
    end

    private

    def declaration
      "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" \
        "<!DOCTYPE score-partwise PUBLIC \"-//Recordare//DTD MusicXML 3.1 Partwise//EN\" " \
        "\"http://www.musicxml.org/dtds/partwise.dtd\">\n" \
        "<score-partwise version=\"3.1\">\n"
    end

    def identification
      xml = +"  <work>\n"
      xml << "    <work-title>#{escape(@title)}</work-title>\n"
      xml << "  </work>\n"
      xml << "  <identification>\n"
      xml << "    <creator type=\"composer\">#{escape(@composer)}</creator>\n"
      xml << "    <encoding>\n"
      xml << "      <software>Tonewright #{Tonewright::VERSION}</software>\n"
      xml << "    </encoding>\n"
      xml << "  </identification>\n"
      xml
    end

    def part_entry
      "    <score-part id=\"P1\">\n      " \
        "<part-name>Piano</part-name>\n      " \
        "<score-instrument id=\"P1-I1\">\n        " \
        "<instrument-name>Piano</instrument-name>\n      " \
        "</score-instrument>\n      " \
        "<midi-instrument id=\"P1-I1\">\n        " \
        "<midi-channel>1</midi-channel>\n        " \
        "<midi-program>1</midi-program>\n      " \
        "</midi-instrument>\n    " \
        "</score-part>\n"
    end

    def measure(chord, index)
      xml = "    <measure number=\"#{index + 1}\">\n"
      beats = @progression.durations[index]
      xml << attributes(beats, index) if index.zero? || beats_changed?(index)
      xml << harmony(chord)
      xml << notes(chord, beats)
      xml << "    </measure>\n"
      xml
    end

    def attributes(beats, index)
      xml = +"      <attributes>\n"
      xml << "        <divisions>1</divisions>\n"
      if index.zero?
        xml << "        <key><fifths>#{@progression.key.fifths}</fifths></key>\n"
        xml << "        <clef><sign>G</sign><line>2</line></clef>\n"
      end
      xml << "        <time><beats>#{beats}</beats><beat-type>4</beat-type></time>\n"
      xml << "      </attributes>\n"
      xml
    end

    def beats_changed?(index)
      @progression.durations[index] != @progression.durations[index - 1]
    end

    def harmony(chord)
      spelling = @progression.key.root_spelling(chord.root_pc)
      xml = +"      <harmony>\n"
      xml << "        <root>\n"
      xml << "          <root-step>#{Pitch::LETTERS[spelling[:letter]]}</root-step>\n"
      xml << "          <root-alter>#{spelling[:alter]}</root-alter>\n" if spelling[:alter] != 0
      xml << "        </root>\n"
      xml << "        <kind>#{Chord::QUALITIES[chord.quality][:xml_kind]}</kind>\n"
      xml << bass_harmony(chord) if chord.inverted?
      xml << "      </harmony>\n"
      xml
    end

    def bass_harmony(chord)
      spelling = @progression.key.root_spelling(chord.bass_pc)
      xml = +"        <bass>\n"
      xml << "          <bass-step>#{Pitch::LETTERS[spelling[:letter]]}</bass-step>\n"
      xml << "          <bass-alter>#{spelling[:alter]}</bass-alter>\n" if spelling[:alter] != 0
      xml << "        </bass>\n"
      xml
    end

    def notes(chord, beats)
      voices = chord.voicing(octave: 4)
      spellings = chord.note_spellings(@progression.key)
      xml = +""
      voices.each_with_index do |pitch, index|
        xml << "      <note>\n"
        xml << "        <chord/>\n" if index.positive?
        spelling = spellings[index]
        xml << "        <pitch>\n"
        xml << "          <step>#{Pitch::LETTERS[spelling[:letter]]}</step>\n"
        xml << "          <alter>#{spelling[:alter]}</alter>\n" if spelling[:alter] != 0
        xml << "          <octave>#{pitch.octave}</octave>\n"
        xml << "        </pitch>\n"
        xml << "        <duration>#{beats}</duration>\n"
        xml << "        <voice>1</voice>\n"
        xml << "        <type>#{note_type(beats)}</type>\n"
        xml << "        <dot/>\n" if [3, 6].include?(beats)
        xml << "      </note>\n"
      end
      xml
    end

    def note_type(beats)
      case beats
      when 1 then "quarter"
      when 2, 3, 6 then "half"
      else "whole"
      end
    end

    def escape(text)
      text.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub('"', "&quot;")
    end
  end
end
