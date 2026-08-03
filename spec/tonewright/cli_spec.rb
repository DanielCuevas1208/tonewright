# frozen_string_literal: true

require "stringio"
require "tmpdir"
load File.expand_path("../../bin/tonewright", __dir__)

RSpec.describe Tonewright::CLI do
  def run_cli(*arguments)
    previous = $stdout
    output = StringIO.new
    $stdout = output
    status = described_class.run(arguments)
    [status, output.string]
  ensure
    $stdout = previous
  end

  it "prints the library version" do
    status, output = run_cli("version")

    expect(status).to eq(0)
    expect(output.strip).to eq(Tonewright::VERSION)
  end

  it "analyzes and names a common progression" do
    status, output = run_cli("analyze", "--key", "C", "C G Am F")

    expect(status).to eq(0)
    expect(output).to include("C\tI", "G\tV", "Am\tvi", "F\tIV")
    expect(output).to include("Pattern: I V vi IV (pop progression)")
  end

  it "writes both export formats" do
    Dir.mktmpdir("tonewright-cli") do |directory|
      status, output = run_cli("export", "--key", "C", "--output", directory, "C G Am F")

      expect(status).to eq(0)
      expect(File.binread(File.join(directory, "progression.mid"))[0, 4]).to eq("MThd")
      expect(File.read(File.join(directory, "progression.musicxml"))).to include("<score-partwise")
      expect(output).to include("progression.musicxml", "progression.mid")
    end
  end

  it "analyzes a progression with slash chords" do
    status, output = run_cli("analyze", "--key", "C", "C/E F G/B")

    expect(status).to eq(0)
    expect(output).to include("C/E\tI", "F\tIV", "G/B\tV")
  end
end
