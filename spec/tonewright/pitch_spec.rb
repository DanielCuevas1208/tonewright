# frozen_string_literal: true

RSpec.describe Tonewright::Pitch do
  describe ".parse" do
    it "parses a note with an octave" do
      expect(described_class.parse("C4").midi).to eq(60)
      expect(described_class.parse("G5").midi).to eq(79)
    end

    it "defaults to octave 4 when no octave is given" do
      expect(described_class.parse("C").midi).to eq(60)
      expect(described_class.parse("F#").midi).to eq(66)
    end

    it "parses flats, sharps, and lowercase letters" do
      expect(described_class.parse("Bb3").midi).to eq(58)
      expect(described_class.parse("C#4").midi).to eq(61)
      expect(described_class.parse("a2").midi).to eq(45)
    end

    it "rejects malformed names" do
      expect { described_class.parse("H4") }.to raise_error(Tonewright::ParseError)
      expect { described_class.parse("C#x") }.to raise_error(Tonewright::ParseError)
    end
  end

  describe "#pc and #octave" do
    it "derives the pitch class from the MIDI number" do
      expect(described_class.new(60).pc).to eq(0)
      expect(described_class.new(61).pc).to eq(1)
      expect(described_class.new(71).pc).to eq(11)
    end

    it "derives the octave from the MIDI number" do
      expect(described_class.new(60).octave).to eq(4)
      expect(described_class.new(48).octave).to eq(3)
    end
  end

  describe "#name" do
    it "spells sharps in sharp keys" do
      expect(described_class.new(66).name(Tonewright::Key.parse("G"))).to eq("F#4")
    end

    it "spells flats in flat keys" do
      expect(described_class.new(70).name(Tonewright::Key.parse("F"))).to eq("Bb4")
    end

    it "prefers flat spellings for chromatic tones in neutral keys" do
      expect(described_class.new(61).name(Tonewright::Key.parse("C"))).to eq("Db4")
    end
  end

  describe "#transpose" do
    it "moves the pitch by semitones" do
      expect(described_class.new(60).transpose(7).midi).to eq(67)
    end
  end

  describe "#==" do
    it "compares by MIDI number" do
      expect(described_class.new(60)).to eq(described_class.new(60))
      expect(described_class.new(60)).not_to eq(described_class.new(61))
    end
  end
end
