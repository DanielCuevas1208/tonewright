# frozen_string_literal: true

RSpec.describe Tonewright::RomanAnalyzer do
  def analyze(key_name, names)
    key = Tonewright::Key.parse(key_name)
    chords = names.map { |name| Tonewright::Chord.from_name(name) }
    described_class.analyze(chords, key)
  end

  describe "diatonic progressions" do
    it "labels the pop progression in a major key" do
      result = analyze("C", %w[C G Am F])
      expect(result.numerals).to eq(%w[I V vi IV])
    end

    it "labels sevenths by degree" do
      result = analyze("C", %w[Cmaj7 Am7 Dm7 G7])
      expect(result.numerals).to eq(%w[Imaj7 vi7 ii7 V7])
    end

    it "labels a diminished seventh chord" do
      result = analyze("C", %w[C G Bdim C])
      expect(result.numerals).to eq(["I", "V", "vii\u00B0", "I"])
    end

    it "labels chords in a natural minor key" do
      result = analyze("Am", %w[Am Dm G F])
      expect(result.numerals).to eq(%w[i iv VII VI])
    end

    it "labels the harmonic-minor dominant" do
      result = analyze("Am", %w[Am E7 Am])
      expect(result.numerals).to eq(%w[i V7 i])
    end

    it "labels the raised leading tone" do
      result = analyze("Am", %w[Am G#dim E7])
      expect(result.numerals).to eq(["i", "vii\u00B0", "V7"])
    end

    it "labels suspended chords" do
      result = analyze("C", %w[C Csus4 F G])
      expect(result.numerals).to eq(%w[I Isus4 IV V])
    end
  end

  describe "secondary dominants" do
    it "labels V7 of ii" do
      result = analyze("C", %w[C A7 Dm G7 C])
      expect(result.numerals).to eq(%w[I V7/ii ii V7 I])
      expect(result.entries[1]).to be_chromatic
    end

    it "labels V of V as a tonicization, not a modulation" do
      result = analyze("C", %w[C G D7 G])
      expect(result.numerals).to eq(%w[I V V7/V V])
      expect(result.modulations).to be_empty
    end

    it "labels V7 of vi" do
      result = analyze("C", %w[C E7 Am])
      expect(result.numerals).to eq(%w[I V7/vi vi])
    end
  end

  describe "borrowed chords" do
    it "labels a flat-seven as borrowed" do
      result = analyze("C", %w[C Bb F C])
      expect(result.numerals).to eq(%w[I bVII IV I])
    end

    it "labels a minor four in a major key as borrowed" do
      result = analyze("C", %w[C Fm C])
      expect(result.numerals).to eq(%w[I iv I])
    end
  end

  describe "modulation detection" do
    it "detects a sustained move to the dominant key" do
      result = analyze("C", %w[C G D7 G D7 G])
      expect(result.numerals).to eq(%w[I V V7 I V7 I])
      expect(result.modulations.size).to eq(1)
      entry = result.modulations.first
      expect(entry.modulation.from).to eq(Tonewright::Key.parse("C"))
      expect(entry.modulation.to).to eq(Tonewright::Key.parse("G"))
    end

    it "does not flag a single tonicization as a modulation" do
      result = analyze("C", %w[C G D7 G])
      expect(result.modulations).to be_empty
      expect(result.numerals).to eq(%w[I V V7/V V])
    end
  end
end
