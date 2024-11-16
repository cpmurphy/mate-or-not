require 'minitest/autorun'
require_relative '../lib/pgn_summary'

class PgnSummaryTest < Minitest::Test
  def setup
    @summary = PgnSummary.new(File.open('test/data/DrNykterstein-recent.pgn', encoding: Encoding::ISO_8859_1))
  end

  def test_load
    games = @summary.load
    assert_equal 5, games.count
    assert_equal ["DrNykterstein", "DrNykterstein", "ChessWeeb", "dr_xStranger", "DrNykterstein"], games.map{|game| game['White']}
    assert_equal ["hitter1999", "RebeccaHarris", "DrNykterstein", "DrNykterstein", "hitter1999"], games.map{|game| game['Black']}
    assert_equal ["2023.07.01", "2023.07.01", "2023.07.01", "2023.07.01", "2023.07.01"], games.map{|game| game['Date']}
    assert_equal [0, 973, 1822, 2766, 4228], games.map{|game| game['pos']}
  end

  def test_game_at
    @summary.load
    game = @summary.game_at(4)
    assert_includes game, "[White \"DrNykterstein\"]"
    assert_includes game, "[Black \"hitter1999\"]"
    assert_includes game, "[Result \"1-0\"]"
    assert_includes game, "1.b3 Nf6"
    assert_includes game, "1-0"
  end

end
