# frozen_string_literal: true

require "fileutils"
require "tmpdir"

RSpec.describe Tonewright::Progression do
  def pop
    described_class.from_note_sets("C", [
                                     %w[C E G], %w[G B D], %w[A C E], %w[F A C]
                                   ])
  end

  it "builds chords from note sets" do
    expect(pop.chords.map(&:name)).to eq(%w[C G Am F])
  end

  it "builds chords from roman numerals" do
    progression = described_class.from_numerals("C", %w[I V vi IV])
    expect(progression.chords.map(&:name)).to eq(%w[C G Am F])
  end

  it "analyzes the chords in the key" do
    expect(pop.roman_numerals).to eq(%w[I V vi IV])
  end

  it "names a known progression" do
    expect(pop.name.name).to eq("pop progression")
  end

  it "defaults each chord to one bar" do
    expect(pop.durations).to eq([4, 4, 4, 4])
  end

  it "raises when durations do not match the chords" do
    expect do
      described_class.new(Tonewright::Key.parse("C"), [pop.chords.first], durations: [1, 2])
    end
      .to raise_error(ArgumentError)
  end

  it "reports voice leading between each pair" do
    leadings = pop.voice_leading
    expect(leadings.size).to eq(3)
  end

  it "analyzes inversions by their root" do
    key = Tonewright::Key.parse("C")
    chords = %w[C/E F G/B].map { |name| Tonewright::Chord.from_name(name) }
    progression = described_class.new(key, chords)

    expect(progression.roman_numerals).to eq(%w[I IV V])
    expect(progression.chords.map(&:name)).to eq(%w[C/E F G/B])
  end

  describe "export helpers" do
    let(:tmpdir) { Dir.mktmpdir("tonewright") }

    after { FileUtils.remove_entry(tmpdir) }

    it "writes a MusicXML file" do
      path = File.join(tmpdir, "pop.musicxml")
      pop.write_musicxml(path, title: "Pop in C")
      expect(File.read(path)).to include("<score-partwise")
    end

    it "writes a MIDI file" do
      path = File.join(tmpdir, "pop.mid")
      pop.write_midi(path)
      expect(File.binread(path)[0, 4]).to eq("MThd")
    end
  end
end
