#!/usr/bin/env ruby
# Finds every game in a PGN file that ends in checkmate and writes each final
# position to its own FEN file. Mates are confirmed by Stockfish rather than
# trusted to a '#' in the move text, since many games omit it.
#
# Usage: find_mates.rb pgn_file [output_dir]   (output_dir defaults to fens/)
require 'fileutils'
require 'pgn'
require_relative 'lib/board'
require_relative 'lib/pgn_summary'
require_relative 'lib/stockfish'

if ARGV.empty?
  warn "Usage: #{$0} pgn_file [output_dir]"
  exit 1
end

pgn_file = ARGV[0]
out_dir = ARGV[1] || File.join(__dir__, 'fens')
FileUtils.mkdir_p(out_dir)

summary = PgnSummary.new(File.open(pgn_file, encoding: Encoding::ISO_8859_1))
games = summary.load
stockfish = Stockfish.new
seen = {}
found = 0
unparsable = 0

games.each_with_index do |headers, index|
  warn "#{index}/#{games.size} games, #{found} mates" if (index % 5000).zero?
  next unless %w[1-0 0-1].include?(headers['Result'])

  begin
    fen = PGN.parse(summary.game_at(index))[0].positions.last.to_fen.to_s
  rescue StandardError
    unparsable += 1
    next
  end

  next unless Board.from_fen(fen).in_check?
  next unless stockfish.analyze(fen).mate?

  key = fen.split[0, 2].join(' ')
  next if seen[key]

  seen[key] = true
  found += 1
  File.write(File.join(out_dir, format('game-%05d.fen', index + 1)), "#{fen}\n")
end

stockfish.close
warn "Wrote #{found} mate positions to #{out_dir}"
warn "Skipped #{unparsable} games that could not be parsed" if unparsable > 0
