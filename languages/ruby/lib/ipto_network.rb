# frozen_string_literal: true

require "json"
require "open3"

module IptoNetwork
  class Error < StandardError; end

  # Uses the session established separately with `ipto-network login`.
  class Client
    %i[me profile listings requests responses drives offers orders logout].each do |command|
      define_method(command) { run(command.to_s) }
    end

    def request(id)
      run("request", value(id))
    end

    def draft(file, confirm: false)
      run("draft", value(File.path(file)), confirm: confirm)
    end

    def submit(id, updated_at, confirm: false)
      run("submit", value(id), "--updated-at", value(updated_at), confirm: confirm)
    end

    def respond(id, file, confirm: false)
      run("respond", value(id), value(File.path(file)), confirm: confirm)
    end

    private

    def value(input)
      unless input.is_a?(String) && !input.empty? && !input.start_with?("-") && !input.include?("\0")
        raise ArgumentError, "Expected a nonempty argument without NUL or a leading dash"
      end

      input
    end

    def run(*args, confirm: false)
      unless true.equal?(confirm) || false.equal?(confirm)
        raise ArgumentError, "confirm must be a boolean"
      end

      args << "--confirm" if confirm
      stdout, stderr, status = Open3.capture3("ipto-network", *args, binmode: true)
      unless status.success?
        detail = stderr.byteslice(0, 1024).force_encoding("UTF-8").scrub.strip
        reason = status.signaled? ? "signal #{status.termsig}" : "exit #{status.exitstatus}"
        raise Error, "ipto-network failed (#{reason}): #{detail}"
      end

      JSON.parse(stdout.force_encoding("UTF-8"))
    rescue SystemCallError
      raise Error, "Cannot start ipto-network; check your PATH", cause: nil
    rescue JSON::ParserError
      raise Error, "Invalid JSON from ipto-network", cause: nil
    end
  end
end
