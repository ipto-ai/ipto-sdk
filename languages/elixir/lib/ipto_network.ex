defmodule IptoNetwork do
  @moduledoc """
  Calls the installed `ipto-network` executable using the current CLI session.
  Run `ipto-network login` separately. Writes default to a local preview.
  """

  @type result :: {:ok, term()} | {:error, String.t()}

  @spec me() :: result()
  def me, do: run(["me"])

  @spec profile() :: result()
  def profile, do: run(["profile"])

  @spec listings() :: result()
  def listings, do: run(["listings"])

  @spec requests() :: result()
  def requests, do: run(["requests"])

  @spec request(String.t()) :: result()
  def request(id), do: run(["request", value!(id)])

  @spec responses() :: result()
  def responses, do: run(["responses"])

  @spec drives() :: result()
  def drives, do: run(["drives"])

  @spec offers() :: result()
  def offers, do: run(["offers"])

  @spec orders() :: result()
  def orders, do: run(["orders"])

  @doc "Immediately revoke the shared CLI session."
  @spec logout() :: result()
  def logout, do: run(["logout"])

  @doc "Preview metadata, or save a private draft with `confirm: true`."
  @spec draft(String.t(), keyword()) :: result()
  def draft(file, opts \\ []), do: run(["draft", value!(file)], opts)

  @doc "Preview or submit a draft with the exact `updated_at` from listings."
  @spec submit(String.t(), String.t(), keyword()) :: result()
  def submit(id, updated_at, opts \\ []) do
    run(["submit", value!(id), "--updated-at", value!(updated_at)], opts)
  end

  @doc "Preview a response, or send it with `confirm: true`."
  @spec respond(String.t(), String.t(), keyword()) :: result()
  def respond(id, file, opts \\ []) do
    run(["respond", value!(id), value!(file)], opts)
  end

  defp value!(input) do
    unless is_binary(input) and input != "" and String.valid?(input) and
             not String.starts_with?(input, "-") and not String.contains?(input, <<0>>) do
      raise ArgumentError, "expected a nonempty string without NUL or a leading dash"
    end

    input
  end

  defp run(args, opts \\ []) do
    case opts do
      [] -> execute(args)
      [confirm: false] -> execute(args)
      [confirm: true] -> execute(args ++ ["--confirm"])
      _ -> raise ArgumentError, "expected a single boolean confirm option"
    end
  end

  defp execute(args) do
    executable = if match?({:win32, _}, :os.type()), do: "ipto-network.exe", else: "ipto-network"

    # The noninteractive CLI emits JSON on success and diagnostics on failure.
    # Capture diagnostics so they cannot stream unbounded into the caller's log.
    case System.cmd(executable, args, stderr_to_stdout: true) do
      {output, 0} ->
        case JSON.decode(output) do
          {:ok, value} -> {:ok, value}
          {:error, _} -> {:error, "Invalid JSON from ipto-network"}
        end

      {output, status} ->
        detail =
          output
          |> binary_part(0, min(byte_size(output), 1024))
          |> String.replace_invalid()
          |> String.trim()

        {:error, "ipto-network exited with #{status}: #{detail}"}
    end
  rescue
    ErlangError -> {:error, "Cannot start ipto-network; check PATH"}
  end
end
