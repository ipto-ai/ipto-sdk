# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require_relative "../lib/ipto_network"

class ClientTest < Minitest::Test
  FAKE = <<~'RUBY'
    #!/usr/bin/env ruby
    require "json"
    if ARGV == %w[request fail]
      warn "failure" * 4096
      exit 7
    end
    puts ARGV == %w[request invalid] ? "invalid" : JSON.generate([ENV["IPTO_NETWORK_ENV"], ARGV])
  RUBY

  def setup
    skip "The fake executable requires a POSIX shebang" if File::ALT_SEPARATOR

    @root = Dir.mktmpdir("fake-", __dir__)
    @path = ENV.fetch("PATH")
    @env = ENV["IPTO_NETWORK_ENV"]
    fake = File.join(@root, "ipto-network")
    File.write(fake, FAKE)
    File.chmod(0o700, fake)
    ENV["PATH"] = "#{@root}:#{@path}"
    ENV["IPTO_NETWORK_ENV"] = "offline"
    @client = IptoNetwork::Client.new
  end

  def teardown
    return unless @root

    ENV["PATH"] = @path
    ENV["IPTO_NETWORK_ENV"] = @env
    FileUtils.remove_entry(@root)
  end

  def test_commands
    %w[me profile listings requests responses drives offers orders logout].each do |name|
      assert_equal ["offline", [name]], @client.public_send(name)
    end
    literal = 'a b; $(echo injected) & "quoted"'
    assert_equal ["offline", ["request", literal]], @client.request(literal)
  end

  def test_confirmation
    file = "my data & more.json"
    [
      [:draft, [file], ["draft", file]],
      [:submit, %w[id t], %w[submit id --updated-at t]],
      [:respond, ["id", file], ["respond", "id", file]]
    ].each do |name, args, expected|
      assert_equal ["offline", expected], @client.public_send(name, *args)
      assert_equal ["offline", expected + ["--confirm"]], @client.public_send(name, *args, confirm: true)
      assert_raises(ArgumentError) { @client.public_send(name, *args, confirm: "false") }
    end
  end

  def test_option_injection
    assert_raises(ArgumentError) { @client.draft("--confirm") }
    assert_raises(ArgumentError) { @client.submit("id", "--confirm") }
    assert_raises(ArgumentError) { @client.respond("--confirm", "file") }
  end

  def test_errors
    error = assert_raises(IptoNetwork::Error) { @client.request("fail") }
    assert_match(/7.*failure/, error.message)
    assert_operator error.message.size, :<, 1100
    invalid = assert_raises(IptoNetwork::Error) { @client.request("invalid") }
    assert_match(/Invalid JSON/, invalid.message)
  end
end
