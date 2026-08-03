# frozen_string_literal: true

require "yaml"

RSpec.describe "Known progressions (fixtures)" do
  fixtures = YAML.load_file(File.expand_path("../fixtures/progressions.yml", __dir__))

  fixtures.each do |fixture|
    it "analyzes #{fixture.fetch("name")}" do
      key = Tonewright::Key.parse(fixture.fetch("key"))
      chords = fixture.fetch("chords").map { |name| Tonewright::Chord.from_name(name) }
      result = Tonewright::RomanAnalyzer.analyze(chords, key)
      expect(result.numerals).to eq(fixture.fetch("analysis"))
    end
  end
end
