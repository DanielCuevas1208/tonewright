# frozen_string_literal: true

RSpec.describe Tonewright::MidiExporter do
  def pop
    Tonewright::Progression.from_note_sets("C", [
                                             %w[C E G], %w[G B D], %w[A C E], %w[F A C]
                                           ])
  end

  def read(binary)
    raise "missing MThd" unless binary[0, 4] == "MThd"

    format = binary[8, 2].unpack1("n")
    tracks = binary[10, 2].unpack1("n")
    division = binary[12, 2].unpack1("n")
    { format: format, tracks: tracks, division: division }
  end

  it "writes a format-1 SMF header" do
    header = read(described_class.new(pop).to_binary)
    expect(header[:format]).to eq(1)
    expect(header[:tracks]).to eq(2)
    expect(header[:division]).to eq(480)
  end

  it "contains two track chunks" do
    binary = described_class.new(pop).to_binary
    expect(binary.scan("MTrk").size).to eq(2)
  end

  it "plays one chord per measure" do
    binary = described_class.new(pop).to_binary
    note_ons = binary.bytes.count(0x90)
    note_offs = binary.bytes.count(0x80)
    expect(note_ons).to eq(pop.chords.sum(&:size))
    expect(note_offs).to eq(pop.chords.sum(&:size))
  end

  it "voices an inverted chord with its bass note" do
    key = Tonewright::Key.parse("C")
    progression = Tonewright::Progression.new(key, [Tonewright::Chord.from_name("C/E")])
    binary = described_class.new(progression).to_binary

    expect(binary.bytes.count(0x90)).to eq(3)
    expect(binary.bytes).to include(64, 67, 72)
  end

  it "honours the tempo" do
    binary = described_class.new(pop, tempo: 60).to_binary
    index = binary.index("\xFF\x51\x03".b)
    raw = binary[index + 3, 3]
    # Tempo 60 BPM is 1,000,000 microseconds per quarter note (0x0F4240).
    expect(raw.bytes).to eq([0x0F, 0x42, 0x40])
  end

  it "renders the same output for the same input" do
    expect(described_class.new(pop).to_binary).to eq(described_class.new(pop).to_binary)
  end
end
