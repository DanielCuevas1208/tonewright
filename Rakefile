# frozen_string_literal: true

begin
  require "rspec/core/rake_task"
  RSpec::Core::RakeTask.new(:spec)
  task default: :spec
rescue LoadError
  warn "RSpec is not available. Run bundle install first."
end

desc "Run the demo script and write sample output to ./output"
task :demo do
  ruby "-Ilib", "examples/demo.rb"
end

desc "Run RuboCop"
task :lint do
  sh "bundle exec rubocop"
end

desc "Build the gem package"
task :build do
  sh "gem build tonewright.gemspec"
end

desc "Run specs, lint, and the gem build"
task check: %i[spec lint build]
