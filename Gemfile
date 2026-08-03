# frozen_string_literal: true

source "https://rubygems.org"

gemspec

group :development, :test do
  gem "rake", "~> 13.0"
  # RuboCop pulls parallel in as a dependency. Keep it on the 1.x line so
  # the locked bundle still installs on Ruby 3.2, which parallel 2.x drops.
  gem "parallel", "~> 1.26", require: false
  gem "rexml", "~> 3.4", require: false
  gem "rspec", "~> 3.13"
  gem "rubocop", "~> 1.7", require: false
end
