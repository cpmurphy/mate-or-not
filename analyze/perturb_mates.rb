#!/usr/bin/env ruby
# For each checkmate FEN file, finds a small change that leaves the king in
# check but no longer mated: add a piece, remove a piece, or move a piece that
# is not giving check. Candidates must pass static legality checks (Board) and
# Stockfish must confirm the side to move is in check and has a legal move.
# The mate/non-mate pairs are appended to the app's position-pairs.json,
# skipping mates it already contains.
#
# Usage: perturb_mates.rb [fens_dir] [pairs_json]
#   SEED=n picks a different, still reproducible, set of perturbations.
require 'json'
require_relative 'lib/board'
require_relative 'lib/stockfish'

fens_dir = ARGV[0] || File.join(__dir__, 'fens')
pairs_file = ARGV[1] || File.expand_path('../src/js/position-pairs.json', __dir__)
rng = Random.new(Integer(ENV.fetch('SEED', '1')))

# Keeps moves and additions close to where they start or to the mated king,
# so the non-mate looks like the mate.
REACH = 2
ADDABLE = %w[Q R B N P].freeze

def nearby_empty_squares(board, center)
  board.empty_squares.select { |sq| Board.distance(sq, center) <= REACH }
end

def candidates(mate)
  king = mate.king_square(mate.side)
  fixed = mate.checkers + [king]
  result = []

  mate.each_piece do |from, piece|
    next if fixed.include?(from)

    unless piece.downcase == 'k'
      board = mate.dup
      board[from] = nil
      result << [:remove, board]
    end

    nearby_empty_squares(mate, from).each do |to|
      board = mate.dup
      board[from] = nil
      board[to] = piece
      result << [:move, board]
    end
  end

  nearby_empty_squares(mate, king).each do |sq|
    (ADDABLE + ADDABLE.map(&:downcase)).each do |piece|
      board = mate.dup
      board[sq] = piece
      result << [:add, board]
    end
  end

  result.each do |_, board|
    board.castling = board.valid_castling
    board.en_passant = '-'
  end
end

def find_non_mate(mate, stockfish, rng)
  candidates(mate).shuffle(random: rng).each do |kind, board|
    next unless board.legal? && board.in_check?

    fen = board.to_fen
    return [kind, fen] if stockfish.analyze(fen).check_but_not_mate?
  end
  nil
end

pairs = File.exist?(pairs_file) ? JSON.parse(File.read(pairs_file)) : []
known = pairs.map { |pair| pair['mate'] }
stockfish = Stockfish.new
added = Hash.new(0)
skipped = []

Dir.glob(File.join(fens_dir, '*.fen')).sort.each do |path|
  fen = File.read(path).strip
  next if known.include?(fen)

  mate = Board.from_fen(fen)
  unless mate.legal? && stockfish.analyze(fen).mate?
    skipped << "#{File.basename(path)}: not a legal checkmate"
    next
  end

  kind, non_mate = find_non_mate(mate, stockfish, rng)
  unless non_mate
    skipped << "#{File.basename(path)}: no legal non-mate perturbation"
    next
  end

  pairs << { 'mate' => fen, 'nonMate' => non_mate }
  known << fen
  added[kind] += 1
end

stockfish.close
File.write(pairs_file, JSON.pretty_generate(pairs) + "\n")
warn "Added #{added.values.sum} pairs (#{added.map { |k, n| "#{n} #{k}" }.join(', ')}) to #{pairs_file}"
skipped.each { |line| warn "Skipped #{line}" }
