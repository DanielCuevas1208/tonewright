# frozen_string_literal: true

RSpec.describe Tonewright::Chord do
  describe ".from_name" do
    it "parses triad names" do
      expect(described_class.from_name("C").quality).to eq(:major)
      expect(described_class.from_name("F#m").quality).to eq(:minor)
      expect(described_class.from_name("Bdim").quality).to eq(:diminished)
      expect(described_class.from_name("Caug").quality).to eq(:augmented)
    end

    it "parses seventh and extended names" do
      expect(described_class.from_name("G7").quality).to eq(:dominant7)
      expect(described_class.from_name("Cmaj7").quality).to eq(:major7)
      expect(described_class.from_name("Dm7").quality).to eq(:minor7)
      expect(described_class.from_name("Bm7b5").quality).to eq(:half_diminished7)
      expect(described_class.from_name("Cdim7").quality).to eq(:diminished7)
      expect(described_class.from_name("Csus4").quality).to eq(:sus4)
    end

    it "reads the root pitch class" do
      expect(described_class.from_name("Bb").root_pc).to eq(10)
      expect(described_class.from_name("C#").root_pc).to eq(1)
    end

    it "raises on an unknown suffix" do
      expect { described_class.from_name("C9") }.to raise_error(Tonewright::ParseError)
    end

    it "parses slash chords and inversions" do
      chord = described_class.from_name("C/E")
      expect(chord.root_pc).to eq(0)
      expect(chord.bass_pc).to eq(4)
      expect(chord).to be_inverted

      chord = described_class.from_name("G7/B")
      expect(chord.root_pc).to eq(7)
      expect(chord.bass_pc).to eq(11)

      chord = described_class.from_name("Bbmaj7/F")
      expect(chord.root_pc).to eq(10)
      expect(chord.bass_pc).to eq(5)
    end

    it "defaults the bass to the root" do
      chord = described_class.from_name("F#m")
      expect(chord.bass_pc).to eq(chord.root_pc)
      expect(chord).not_to be_inverted
    end

    it "raises on a malformed bass note" do
      expect { described_class.from_name("C/H") }.to raise_error(Tonewright::ParseError)
    end
  end

  describe "#pcs" do
    it "derives the pitch classes from the quality" do
      expect(described_class.new(root_pc: 0, quality: :major).pcs).to eq([0, 4, 7])
      expect(described_class.new(root_pc: 9, quality: :minor).pcs).to eq([0, 4, 9])
      expect(described_class.new(root_pc: 7, quality: :dominant7).pcs).to eq([2, 5, 7, 11])
    end
  end

  describe "#name" do
    it "names a chord with its quality suffix" do
      key = Tonewright::Key.parse("C")
      expect(described_class.new(root_pc: 0, quality: :major7).name(key)).to eq("Cmaj7")
      expect(described_class.new(root_pc: 9, quality: :minor).name(key)).to eq("Am")
      expect(described_class.new(root_pc: 10, quality: :major).name(key)).to eq("Bb")
    end

    it "names a slash chord with its bass note" do
      key = Tonewright::Key.parse("C")
      chord = described_class.new(root_pc: 0, quality: :major, bass_pc: 4)
      expect(chord.name(key)).to eq("C/E")

      chord = described_class.new(root_pc: 10, quality: :major7, bass_pc: 5)
      expect(chord.name(key)).to eq("Bbmaj7/F")
    end

    it "keeps the root name when the bass equals the root" do
      key = Tonewright::Key.parse("C")
      chord = described_class.new(root_pc: 0, quality: :major)
      expect(chord.name(key)).to eq("C")
    end
  end

  describe "#voicing" do
    it "stacks the chord tones in close position" do
      chord = described_class.new(root_pc: 0, quality: :major)
      midis = chord.voicing(octave: 4).map(&:midi)
      expect(midis).to eq([60, 64, 67])
    end

    it "includes the seventh when present" do
      chord = described_class.new(root_pc: 7, quality: :dominant7)
      expect(chord.voicing(octave: 4).map(&:midi)).to eq([67, 71, 74, 77])
    end

    it "places the bass at the bottom for an inversion" do
      chord = described_class.new(root_pc: 0, quality: :major, bass_pc: 4)
      expect(chord.voicing(octave: 4).map(&:midi)).to eq([64, 67, 72])
    end

    it "stacks the chord tones above a non-chord bass" do
      chord = described_class.new(root_pc: 0, quality: :major, bass_pc: 5)
      expect(chord.voicing(octave: 4).map(&:midi)).to eq([65, 67, 72, 76])
    end

    it "voices a seventh chord from its bass" do
      chord = described_class.new(root_pc: 7, quality: :dominant7, bass_pc: 11)
      expect(chord.voicing(octave: 4).map(&:midi)).to eq([71, 74, 77, 79])
    end
  end

  describe "#note_spellings" do
    it "spells chord tones above the root letter" do
      key = Tonewright::Key.parse("C")
      spellings = described_class.new(root_pc: 9, quality: :major).note_spellings(key)
      letters = spellings.map { |sp| Tonewright::Pitch::LETTERS[sp[:letter]].to_s }
      alters = spellings.map { |sp| sp[:alter] }
      expect(letters).to eq(%w[A C E])
      expect(alters).to eq([0, 1, 0])
    end

    it "spells an inversion in voicing order" do
      key = Tonewright::Key.parse("C")
      spellings = described_class.new(root_pc: 0, quality: :major, bass_pc: 4)
                                 .note_spellings(key)
      letters = spellings.map { |sp| Tonewright::Pitch::LETTERS[sp[:letter]].to_s }
      expect(letters).to eq(%w[E G C])
    end

    it "spells a non-chord bass from the key" do
      key = Tonewright::Key.parse("F")
      chord = described_class.new(root_pc: 0, quality: :major, bass_pc: 5)
      letters = chord.note_spellings(key).map { |sp| Tonewright::Pitch::LETTERS[sp[:letter]].to_s }
      expect(letters).to eq(%w[F G C E])
    end
  end

  describe "#diatonic_in?" do
    it "is true when every tone is in the scale" do
      key = Tonewright::Key.parse("C")
      expect(described_class.new(root_pc: 9, quality: :minor).diatonic_in?(key)).to be(true)
      expect(described_class.new(root_pc: 2, quality: :major).diatonic_in?(key)).to be(false)
    end
  end

  describe "#==" do
    it "compares the root, quality, and bass" do
      root = described_class.new(root_pc: 0, quality: :major)
      same = described_class.new(root_pc: 0, quality: :major)
      inverted = described_class.new(root_pc: 0, quality: :major, bass_pc: 4)

      expect(root).to eq(same)
      expect(root).not_to eq(inverted)
      expect([root, inverted].uniq.size).to eq(2)
    end
  end
end
