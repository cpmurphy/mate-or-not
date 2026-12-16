# A minimal chess board parsed from FEN, with just enough rules to tell
# whether a position is legal: attack detection, check, and material limits.
class Board
  KNIGHT_STEPS = [[1, 2], [2, 1], [2, -1], [1, -2], [-1, -2], [-2, -1], [-2, 1], [-1, 2]].freeze
  KING_STEPS = [[1, 1], [1, 0], [1, -1], [0, 1], [0, -1], [-1, 1], [-1, 0], [-1, -1]].freeze
  ROOK_DIRS = [[1, 0], [-1, 0], [0, 1], [0, -1]].freeze
  BISHOP_DIRS = [[1, 1], [1, -1], [-1, 1], [-1, -1]].freeze

  attr_accessor :side, :castling, :en_passant, :halfmove, :fullmove

  # Squares are [file, rank], both 0..7, so a1 is [0, 0] and h8 is [7, 7].
  def self.from_fen(fen)
    placement, side, castling, en_passant, halfmove, fullmove = fen.split
    board = new
    placement.split('/').each_with_index do |row, i|
      rank = 7 - i
      file = 0
      row.each_char do |c|
        if c =~ /\d/
          file += c.to_i
        else
          board[[file, rank]] = c
          file += 1
        end
      end
    end
    board.side = side == 'b' ? :black : :white
    board.castling = castling || '-'
    board.en_passant = en_passant || '-'
    board.halfmove = (halfmove || 0).to_i
    board.fullmove = (fullmove || 1).to_i
    board
  end

  def initialize
    @squares = Array.new(8) { Array.new(8) }
    @side = :white
    @castling = '-'
    @en_passant = '-'
    @halfmove = 0
    @fullmove = 1
  end

  def initialize_copy(other)
    super
    @squares = other.instance_variable_get(:@squares).map(&:dup)
  end

  def [](sq)
    @squares[sq[1]][sq[0]]
  end

  def []=(sq, piece)
    @squares[sq[1]][sq[0]] = piece
  end

  def self.on_board?(sq)
    sq[0].between?(0, 7) && sq[1].between?(0, 7)
  end

  def self.white?(piece)
    piece == piece.upcase
  end

  def self.square_name(sq)
    "#{('a'..'h').to_a[sq[0]]}#{sq[1] + 1}"
  end

  def self.distance(a, b)
    [(a[0] - b[0]).abs, (a[1] - b[1]).abs].max
  end

  def each_piece
    return enum_for(:each_piece) unless block_given?

    8.times do |rank|
      8.times do |file|
        piece = @squares[rank][file]
        yield [file, rank], piece if piece
      end
    end
  end

  def empty_squares
    (0..7).to_a.product((0..7).to_a).reject { |sq| self[sq] }
  end

  def king_square(color)
    king = color == :white ? 'K' : 'k'
    each_piece { |sq, piece| return sq if piece == king }
    nil
  end

  def opponent(color)
    color == :white ? :black : :white
  end

  # Squares of the pieces of color `by` that attack `target`.
  def attackers(target, by)
    found = []
    white = by == :white

    pawn_rank_offset = white ? -1 : 1
    [-1, 1].each do |df|
      sq = [target[0] + df, target[1] + pawn_rank_offset]
      found << sq if Board.on_board?(sq) && self[sq] == (white ? 'P' : 'p')
    end

    { KNIGHT_STEPS => 'n', KING_STEPS => 'k' }.each do |steps, kind|
      steps.each do |df, dr|
        sq = [target[0] + df, target[1] + dr]
        next unless Board.on_board?(sq)

        piece = self[sq]
        found << sq if piece && piece.downcase == kind && Board.white?(piece) == white
      end
    end

    { ROOK_DIRS => %w[r q], BISHOP_DIRS => %w[b q] }.each do |dirs, kinds|
      dirs.each do |df, dr|
        sq = [target[0] + df, target[1] + dr]
        while Board.on_board?(sq)
          piece = self[sq]
          if piece
            found << sq if kinds.include?(piece.downcase) && Board.white?(piece) == white
            break
          end
          sq = [sq[0] + df, sq[1] + dr]
        end
      end
    end

    found
  end

  def checkers(color = side)
    king = king_square(color)
    king ? attackers(king, opponent(color)) : []
  end

  def in_check?(color = side)
    !checkers(color).empty?
  end

  # Static legality: things Stockfish does not reject but a real game can't reach.
  def legality_problems
    problems = []
    counts = Hash.new(0)
    each_piece { |_, piece| counts[piece] += 1 }

    problems << 'needs exactly one king per side' unless counts['K'] == 1 && counts['k'] == 1
    return problems unless problems.empty?

    each_piece do |sq, piece|
      problems << "pawn on #{Board.square_name(sq)}" if piece.downcase == 'p' && [0, 7].include?(sq[1])
    end

    problems << 'side not to move is in check' if in_check?(opponent(side))
    problems << 'more than two checkers' if checkers(side).size > 2

    { 'white' => 'PNBRQK', 'black' => 'pnbrqk' }.each do |color, letters|
      p, n, b, r, q = letters.chars.map { |c| counts[c] }
      total = letters.chars.sum { |c| counts[c] }
      promoted = [q - 1, 0].max + [r - 2, 0].max + [b - 2, 0].max + [n - 2, 0].max
      problems << "#{color} has too many pieces" if total > 16
      problems << "#{color} has too many pawns" if p > 8
      problems << "#{color} has more promoted pieces than missing pawns" if promoted > 8 - p
    end

    problems
  end

  def legal?
    legality_problems.empty?
  end

  # Drops castling rights whose king or rook has left its home square.
  def valid_castling
    rights = castling.chars.select do |c|
      case c
      when 'K' then self[[4, 0]] == 'K' && self[[7, 0]] == 'R'
      when 'Q' then self[[4, 0]] == 'K' && self[[0, 0]] == 'R'
      when 'k' then self[[4, 7]] == 'k' && self[[7, 7]] == 'r'
      when 'q' then self[[4, 7]] == 'k' && self[[0, 7]] == 'r'
      end
    end
    rights.empty? ? '-' : rights.join
  end

  def placement
    (0..7).to_a.reverse.map do |rank|
      row = +''
      gap = 0
      8.times do |file|
        piece = @squares[rank][file]
        if piece
          row << gap.to_s if gap > 0
          gap = 0
          row << piece
        else
          gap += 1
        end
      end
      row << gap.to_s if gap > 0
      row
    end.join('/')
  end

  def to_fen
    [placement, side == :white ? 'w' : 'b', castling, en_passant, halfmove, fullmove].join(' ')
  end
end
