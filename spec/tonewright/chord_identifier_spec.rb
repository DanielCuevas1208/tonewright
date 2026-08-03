# frozen_string_literal: true

RSpec.describe Tonewright::ChordIdentifier do
  it "identifies a major triad" do
    chord = described_class.new(key: Tonewright::Key.parse("C")).identify(%w[C E G])
    expect(chord.quality).to eq(:major)
    expect(chord.root_pc).to eq(0)
  end

  it "identifies a minor triad from any inversion" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify([9, 0, 4]).quality).to eq(:minor)
    expect(identifier.identify([0, 4, 9]).quality).to eq(:minor)
  end

  it "identifies seventh chords" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify(%w[G B D F]).name).to eq("G7")
    expect(identifier.identify(%w[C E G B]).name).to eq("Cmaj7")
    expect(identifier.identify(%w[D F A C]).name).to eq("Dm7")
    expect(identifier.identify(%w[B D F A]).name).to eq("Bm7b5")
  end

  it "identifies suspended and sixth chords" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify(%w[C F G]).name).to eq("Csus4")
    expect(identifier.identify(%w[C E G A]).name).to eq("C6")
  end

  it "prefers a root inside the given key" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify([0, 4, 8]).name).to eq("Caug")
  end

  it "returns nil for an unknown note set" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify([0, 2, 4])).to be_nil
  end

  it "raises through identify!" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect { identifier.identify!([0, 2, 4]) }
      .to raise_error(Tonewright::UnknownChordError)
  end

  it "accepts pitch classes, MIDI numbers, and note names" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify([0, 4, 7]).name).to eq("C")
    expect(identifier.identify([60, 64, 67]).name).to eq("C")
  end

  it "keeps the first supplied note as the bass" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify(%w[E G C]).name).to eq("C/E")
    expect(identifier.identify(%w[B D G]).name).to eq("G/B")
  end

  it "identifies an inversion from a raised note order" do
    identifier = described_class.new(key: Tonewright::Key.parse("C"))
    expect(identifier.identify(%w[C E G]).bass_pc).to eq(0)
    expect(identifier.identify(%w[E G C]).bass_pc).to eq(4)
  end
end
