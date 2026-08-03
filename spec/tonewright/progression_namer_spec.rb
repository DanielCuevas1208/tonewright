# frozen_string_literal: true

RSpec.describe Tonewright::ProgressionNamer do
  def build(key_name, names)
    key = Tonewright::Key.parse(key_name)
    chords = names.map { |name| Tonewright::Chord.from_name(name) }
    Tonewright::Progression.new(key, chords)
  end

  it "names the pop progression" do
    naming = described_class.name(build("C", %w[C G Am F]))
    expect(naming.name).to eq("pop progression")
    expect(naming.roman).to eq("I V vi IV")
  end

  it "names the 50s progression in any key" do
    naming = described_class.name(build("G", %w[G Em C D]))
    expect(naming.name).to eq("50s progression")
  end

  it "names the jazz turnaround" do
    naming = described_class.name(build("C", %w[Dm7 G7 Cmaj7]))
    expect(naming.name).to eq("jazz turnaround")
  end

  it "names Pachelbel's Canon" do
    naming = described_class.name(build("D", %w[D A Bm F#m G D G A]))
    expect(naming.name).to eq("Pachelbel's Canon")
  end

  it "returns nil for an unknown progression" do
    expect(described_class.name(build("C", %w[C G Dm C]))).to be_nil
  end
end
