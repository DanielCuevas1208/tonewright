# frozen_string_literal: true

module Tonewright
  # Raised when a note name or chord name cannot be parsed.
  class ParseError < StandardError; end

  # Raised when a chord has no recognized quality for its note set.
  class UnknownChordError < StandardError; end

  # Raised when an exporter receives input it cannot render.
  class ExportError < StandardError; end
end
