#!/usr/bin/env ruby
require 'json'
require 'pgn'
require_relative 'lib/pgn_summary'
require_relative 'lib/mate_analyzer'

def mate_position(game)
  # Check if the last move has a mate (#)
  last_move = game.moves.last
  return nil unless last_move && last_move.notation.include?('#')

  game.positions.last
end

if ARGV.empty?
  puts "Usage: #{$0} pgn_file1 [pgn_file2 ...]"
  exit 1
end

mate_positions = []

ARGV.each do |filename|
  summary = PgnSummary.new(File.open(filename, encoding: Encoding::ISO_8859_1))
  game_count = summary.load.size
  (0...game_count).each do |game_number|
    pgn = summary.game_at(game_number)
    if pgn.include?('#')
      game = PGN.parse(pgn)[0]
      if position = mate_position(game)
        analyzer = MateAnalyzer.new(position)
        analysis = analyzer.build_analysis
        analysis[:from] = "#{game.tags['White']} vs #{game.tags['Black']} #{game.tags['Date'][0...4]}"
        mate_positions << analysis
      end
    end
  end
end

opts = {
  object_nl: "\n",
  space: ' '
}
puts JSON.generate(mate_positions, opts)

