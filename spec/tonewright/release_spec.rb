# frozen_string_literal: true

RSpec.describe "Release boundaries" do
  it "uses the supplied bass note to resolve a seventh or sixth ambiguity" do
    key = Tonewright::Key.parse("C")

    expect(Tonewright.identify(%w[A C E G], key: key).quality).to eq(:minor7)
    expect(Tonewright.identify(%w[C E G A], key: key).quality).to eq(:major6)
  end

  it "accepts a key name when identifying notes" do
    expect(Tonewright.identify(%w[G B D], key: "C").name).to eq("G")
  end

  it "accepts Pitch objects as identifier input" do
    notes = [Tonewright::Pitch.new(60), Tonewright::Pitch.new(64), Tonewright::Pitch.new(67)]

    expect(Tonewright.identify(notes).name).to eq("C")
  end

  it "names a progression with a chromatic root without raising" do
    key = Tonewright::Key.parse("C")
    chords = %w[C Bb F C].map { |name| Tonewright::Chord.from_name(name) }
    progression = Tonewright::Progression.new(key, chords)

    expect(progression.name).to be_nil
  end

  it "rejects unsupported export durations" do
    key = Tonewright::Key.parse("C")
    chord = Tonewright::Chord.from_name("C")

    expect { Tonewright::Progression.new(key, [chord], durations: [0]) }
      .to raise_error(ArgumentError, /durations must contain/)
  end
end
