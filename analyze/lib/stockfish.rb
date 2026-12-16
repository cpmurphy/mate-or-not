require 'open3'

# Talks UCI to one long-lived Stockfish process.
class Stockfish
  Result = Struct.new(:checkers, :bestmove, :score, keyword_init: true) do
    def in_check?
      !checkers.empty?
    end

    def no_legal_moves?
      bestmove == '(none)'
    end

    def mate?
      in_check? && no_legal_moves?
    end

    def check_but_not_mate?
      in_check? && !no_legal_moves?
    end
  end

  def initialize(path = ENV.fetch('STOCKFISH', 'stockfish'))
    @stdin, @stdout, @wait = Open3.popen2(path)
    send_command('uci')
    read_until('uciok')
  end

  # Depth 1 is enough: we only ask whether any legal move exists.
  def analyze(fen, depth: 1)
    send_command("position fen #{fen}")
    send_command('d')
    send_command("go depth #{depth}")
    checkers = []
    score = nil
    last = read_until('bestmove') do |line|
      checkers = line.split[1..] if line.start_with?('Checkers:')
      score = line[/score (cp|mate) -?\d+/] if line.start_with?('info')
    end
    Result.new(checkers: checkers, bestmove: last.split[1], score: score)
  end

  def close
    send_command('quit')
    @stdin.close
    @wait.value
  end

  private

  def send_command(command)
    @stdin.puts(command)
    @stdin.flush
  end

  def read_until(prefix)
    while (line = @stdout.gets)
      line = line.chomp
      yield line if block_given?
      return line if line.start_with?(prefix)
    end
    raise "Stockfish exited while waiting for #{prefix}"
  end
end
