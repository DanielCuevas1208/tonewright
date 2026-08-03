# frozen_string_literal: true

require "rexml/document"

RSpec.describe Tonewright::MusicXMLExporter do
  def xml(progression, **options)
    described_class.new(progression, **options).to_xml
  end

  def pop
    Tonewright::Progression.from_note_sets("C", [
                                             %w[C E G], %w[G B D], %w[A C E], %w[F A C]
                                           ])
  end

  it "emits a well-formed document header" do
    expect(xml(pop)).to start_with("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n")
    expect(xml(pop)).to include("<score-partwise version=\"3.1\">")
  end

  it "writes parseable XML" do
    document = REXML::Document.new(xml(pop))

    expect(document.root.name).to eq("score-partwise")
  end

  it "writes one measure per chord" do
    document = xml(pop)
    expect(document.scan("<measure number=").size).to eq(4)
  end

  it "writes the key signature" do
    document = xml(pop)
    expect(document).to include("<key><fifths>0</fifths></key>")
  end

  it "writes a harmony element per chord" do
    document = xml(pop)
    expect(document.scan("<harmony>").size).to eq(4)
    expect(document).to include("<root-step>C</root-step>")
    expect(document).to include("<kind>major</kind>")
  end

  it "writes a bass element for an inverted chord" do
    key = Tonewright::Key.parse("C")
    progression = Tonewright::Progression.new(key, [Tonewright::Chord.from_name("C/E")])
    document = xml(progression)

    expect(document).to include("<bass-step>E</bass-step>")
    expect(document).to include("<bass>")
  end

  it "omits the bass element for a root-position chord" do
    document = xml(pop)
    expect(document).not_to include("<bass>")
  end

  it "writes the voiced notes of an inversion" do
    key = Tonewright::Key.parse("C")
    progression = Tonewright::Progression.new(key, [Tonewright::Chord.from_name("C/E")])
    document = xml(progression)

    expect(document).to include("<step>E</step>", "<step>G</step>", "<step>C</step>")
  end

  it "writes the flat spelling for a chord in a flat key" do
    progression = Tonewright::Progression.from_note_sets("F", [
                                                           %w[F A C], %w[Bb D F]
                                                         ])
    document = xml(progression)
    expect(document).to include("<root-step>B</root-step>")
    expect(document).to include("<root-alter>-1</root-alter>")
  end

  it "escapes the title" do
    expect(xml(pop, title: "A & B <rock>")).to include("A &amp; B &lt;rock&gt;")
  end

  it "renders the same output for the same input" do
    expect(xml(pop)).to eq(xml(pop))
  end
end
