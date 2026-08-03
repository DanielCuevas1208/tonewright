# frozen_string_literal: true

RSpec.describe Tonewright::Key do
  describe ".parse" do
    it "reads major keys" do
      key = described_class.parse("C")
      expect(key.tonic_pc).to eq(0)
      expect(key).to be_major
    end

    it "reads minor keys" do
      key = described_class.parse("Am")
      expect(key.tonic_pc).to eq(9)
      expect(key).to be_minor
    end

    it "reads accidentals and full mode words" do
      expect(described_class.parse("F#").tonic_pc).to eq(6)
      expect(described_class.parse("Bb minor").tonic_pc).to eq(10)
      expect(described_class.parse("Bb minor")).to be_minor
    end
  end

  describe "#degree_pcs" do
    it "returns the major scale for a major key" do
      expect(described_class.parse("C").degree_pcs).to eq([0, 2, 4, 5, 7, 9, 11])
      expect(described_class.parse("G").degree_pcs).to eq([7, 9, 11, 0, 2, 4, 6])
    end

    it "returns the natural minor scale for a minor key" do
      expect(described_class.parse("Am").degree_pcs).to eq([9, 11, 0, 2, 4, 5, 7])
    end
  end

  describe "#fifths" do
    it "counts sharps for sharp keys" do
      expect(described_class.parse("G").fifths).to eq(1)
      expect(described_class.parse("D").fifths).to eq(2)
      expect(described_class.parse("F#").fifths).to eq(6)
    end

    it "counts flats for flat keys" do
      expect(described_class.parse("F").fifths).to eq(-1)
      expect(described_class.parse("Bb").fifths).to eq(-2)
      expect(described_class.parse("Eb").fifths).to eq(-3)
    end

    it "matches the relative major for minor keys" do
      expect(described_class.parse("Am").fifths).to eq(0)
      expect(described_class.parse("Dm").fifths).to eq(-1)
    end
  end

  describe "#diatonic_chords" do
    it "builds the seven triads of a major key" do
      chords = described_class.parse("C").diatonic_chords
      expect(chords.map(&:name)).to eq(%w[C Dm Em F G Am Bdim])
    end

    it "builds the seven triads of a minor key" do
      chords = described_class.parse("Am").diatonic_chords
      expect(chords.map(&:name)).to eq(%w[Am Bdim C Dm Em F G])
    end
  end

  describe "#chord_for" do
    it "builds a chord from a numeral" do
      key = described_class.parse("C")
      expect(key.chord_for("I").name).to eq("C")
      expect(key.chord_for("vi").name).to eq("Am")
      expect(key.chord_for("V7").name).to eq("G7")
      expect(key.chord_for("bVII").name).to eq("Bb")
    end

    it "raises on an invalid numeral" do
      expect { described_class.parse("C").chord_for("X") }
        .to raise_error(Tonewright::ParseError)
    end
  end

  describe "#root_spelling" do
    it "keeps the flat spelling inside a flat key" do
      expect(described_class.parse("F").root_spelling(10)).to eq(letter: 6, alter: -1)
    end

    it "spells the leading tone sharp in a minor key" do
      expect(described_class.parse("Am").root_spelling(8)).to eq(letter: 4, alter: 1)
    end
  end

  describe "#spell" do
    it "renders a full note name" do
      expect(described_class.parse("G").spell(66)).to eq("F#4")
    end
  end

  describe "#all" do
    it "lists 24 keys" do
      expect(described_class.all.size).to eq(24)
    end
  end
end
