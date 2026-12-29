defmodule IptoNetworkTest do
  use ExUnit.Case, async: false
  alias IptoNetwork, as: Client

  @fake """
  #!/usr/bin/env python3
  import json, os, sys
  args = sys.argv[1:]
  if args == ['request', 'fail']:
      sys.stderr.write('failure' * 4096)
      sys.exit(7)
  if args == ['request', 'invalid']:
      print('invalid')
  else:
      print(json.dumps([os.getenv('IPTO_NETWORK_ENV'), args]))
  """

  setup_all do
    root = Path.join(__DIR__, "fake-#{System.unique_integer([:positive])}")
    File.mkdir!(root)
    path = System.fetch_env!("PATH")
    env = System.get_env("IPTO_NETWORK_ENV")

    on_exit(fn ->
      System.put_env("PATH", path)
      if env, do: System.put_env("IPTO_NETWORK_ENV", env), else: System.delete_env("IPTO_NETWORK_ENV")
      File.rm_rf!(root)
    end)

    python = System.find_executable("python3") || raise "Tests require Python 3 on POSIX"
    File.ln_s!(python, Path.join(root, "python3"))
    fake = Path.join(root, "ipto-network")
    File.write!(fake, @fake)
    File.chmod!(fake, 0o700)
    System.put_env("PATH", root)
    System.put_env("IPTO_NETWORK_ENV", "offline")
    :ok
  end

  test "commands, literal arguments and environment" do
    for name <- ~w(me profile listings requests responses drives offers orders logout)a do
      assert apply(Client, name, []) == {:ok, ["offline", [Atom.to_string(name)]]}
    end

    id = ~S|a b; $(echo injected) & "quoted" --confirm|
    assert Client.request(id) == {:ok, ["offline", ["request", id]]}
  end

  test "only explicit true confirms" do
    file = "my data & more.json"

    for {name, args, expected} <- [
          {:draft, [file], ["draft", file]},
          {:submit, ["id", "t"], ["submit", "id", "--updated-at", "t"]},
          {:respond, ["id", file], ["respond", "id", file]}
        ] do
      assert apply(Client, name, args) == {:ok, ["offline", expected]}
      assert apply(Client, name, args ++ [[confirm: false]]) == {:ok, ["offline", expected]}

      assert apply(Client, name, args ++ [[confirm: true]]) ==
               {:ok, ["offline", expected ++ ["--confirm"]]}

      assert_raise ArgumentError, fn -> apply(Client, name, args ++ [[confirm: "false"]]) end
    end
  end

  test "rejects option injection" do
    assert_raise ArgumentError, fn -> Client.draft("--confirm") end
    assert_raise ArgumentError, fn -> Client.submit("id", "--confirm") end
    assert_raise ArgumentError, fn -> Client.respond("--confirm", "file") end
  end

  test "bounded errors and invalid JSON" do
    assert {:error, message} = Client.request("fail")
    assert message =~ "7: failure"
    assert byte_size(message) < 1100
    assert {:error, "Invalid JSON from ipto-network"} = Client.request("invalid")
  end
end
