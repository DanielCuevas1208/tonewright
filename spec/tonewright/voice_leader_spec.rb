# frozen_string_literal: true

RSpec.describe Tonewright::VoiceLeader do
  def chord(name)
    Tonewright::Chord.from_name(name)
  end

  it "keeps common tones in place" do
    leading = described_class.lead(chord("C"), chord("Am"), voices: 3, octave: 4)
    expect(leading.common_tones).to eq(2)
    expect(leading.total_movement).to eq(2)
    expect(leading).to be_smooth
  end

  it "moves each voice by a small step" do
    leading = described_class.lead(chord("C"), chord("F"), voices: 3, octave: 4)
    expect(leading.total_movement).to eq(3)
  end

  it "keeps the voices in ascending order" do
    leading = described_class.lead(chord("G"), chord("C"), voices: 3, octave: 4)
    midis = leading.movements.map { |movement| movement[:to].midi }
    expect(midis).to eq(midis.sort)
    expect(midis.uniq).to eq(midis)
  end

  it "reports movement per voice" do
    leading = described_class.lead(chord("C"), chord("G"), voices: 3, octave: 4)
    expect(leading.movements.size).to eq(3)
    leading.movements.each do |movement|
      expect(movement[:semitones]).to eq((movement[:to].midi - movement[:from].midi).abs)
    end
  end

  it "leads every step of a progression" do
    chords = %w[C G Am F].map { |name| chord(name) }
    leadings = described_class.lead_progression(chords, voices: 3, octave: 4)
    expect(leadings.size).to eq(3)
    expect(leadings.first.from_chord).to eq(chord("C"))
    expect(leadings.last.to_chord).to eq(chord("F"))
  end

  it "produces the same plan for the same input" do
    first = described_class.lead(chord("C"), chord("Am"), voices: 3, octave: 4)
    second = described_class.lead(chord("C"), chord("Am"), voices: 3, octave: 4)
    expect(first.movements).to eq(second.movements)
  end
end
