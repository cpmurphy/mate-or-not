require 'minitest/autorun'
require_relative '../lib/board'

class BoardTest < Minitest::Test
  def test_fen_round_trip
    fen = 'rn3rk1/p4ppp/1p1n4/2p5/2R5/P3PN2/1B1PKPPP/R7 w - - 1 17'
    assert_equal fen, Board.from_fen(fen).to_fen
  end

  def test_squares_are_file_then_rank
    board = Board.from_fen('3Rk3/5q2/8/8/7B/6P1/6K1/8 b - - 0 1')
    assert_equal 'k', board[[4, 7]]
    assert_equal 'K', board[[6, 1]]
    assert_equal [4, 7], board.king_square(:black)
  end

  def test_rook_check
    board = Board.from_fen('3Rk3/5q2/8/8/7B/6P1/6K1/8 b - - 0 1')
    assert_equal [[3, 7]], board.checkers
  end

  def test_pawn_attacks_diagonally_forward
    white_pawn = Board.from_fen('8/8/8/3k4/2P5/8/8/4K3 b - - 0 1')
    assert white_pawn.in_check?
    black_pawn = Board.from_fen('4k3/8/8/2p5/3K4/8/8/8 w - - 0 1')
    assert black_pawn.in_check?
    behind = Board.from_fen('8/8/8/2P5/3k4/8/8/4K3 b - - 0 1')
    refute behind.in_check?
  end

  def test_blocked_slider_does_not_check
    board = Board.from_fen('4k3/8/4p3/8/4R3/8/8/4K3 b - - 0 1')
    refute board.in_check?
  end

  def test_knight_and_double_check
    board = Board.from_fen('4k3/8/3N4/8/8/8/8/4RK2 b - - 0 1')
    assert_equal 2, board.checkers.size
  end

  def test_side_not_to_move_in_check_is_illegal
    board = Board.from_fen('4k3/8/8/8/8/8/8/4RK2 w - - 0 1')
    refute board.legal?
  end

  def test_pawn_on_back_rank_is_illegal
    board = Board.from_fen('4k2P/8/8/8/8/8/8/4K3 w - - 0 1')
    refute board.legal?
  end

  def test_promoted_pieces_need_missing_pawns
    eight_pawns_two_queens = Board.from_fen('4k3/8/8/8/8/8/PPPPPPPP/QQ2K3 w - - 0 1')
    refute eight_pawns_two_queens.legal?
    seven_pawns_two_queens = Board.from_fen('4k3/8/8/8/8/8/PPPPPPP1/QQ2K3 w - - 0 1')
    assert seven_pawns_two_queens.legal?
  end

  def test_kings_needed
    refute Board.from_fen('8/8/8/8/8/8/8/4K3 w - - 0 1').legal?
  end

  def test_valid_castling_drops_rights_after_rook_leaves
    board = Board.from_fen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1')
    board[[7, 0]] = nil
    assert_equal 'Qkq', board.valid_castling
  end
end
