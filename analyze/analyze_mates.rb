#!/usr/bin/env ruby
require 'json'
require 'pgn'
require_relative 'lib/mate_analyzer'

if ARGV.empty?
  puts "Usage: #{$0} json_file1 [json_file2 ...]"
  exit 1
end

mate_positions = []

ARGV.each do |filename|
  pairs = JSON.parse(File.read(filename), symbolize_names: true)

  pairs.each do |pairs|
    fen = PGN::FEN.new(pairs[:mate])
    position = fen.to_position
    analyzer = MateAnalyzer.new(position)
    mate_positions << pairs.merge(analyzer.build_analysis)
  end
end

opts = {
  object_nl: "\n",
  space: ' '
}
puts JSON.generate(mate_positions, opts)

__END__
[
  {
    "mate": "3Rk3/5q2/8/8/7B/6P1/6K1/8 b - - 0 1",
    "nonMate": "3Rk3/2q5/8/8/7B/6P1/6K1/8 b - - 0 1"
  },
  {
    "mate": "7R/2k5/r1p5/8/8/8/KPPn4/8 w - - 0 1",
    "nonMate": "7R/2k5/r1p5/8/8/1P6/K1Pn4/8 w - - 0 1"
  },
  {
