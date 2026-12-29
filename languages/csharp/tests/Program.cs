using System.Text.Json;
using Ipto.Network;

// The test apphost doubles as the fake CLI when invoked with arguments.
if (args.Length > 0)
{
    if (args.SequenceEqual(new[] { "request", "fail" }))
    {
        Console.Error.WriteLine("offline");
        return 7;
    }
    Console.WriteLine(args.SequenceEqual(new[] { "request", "invalid" })
        ? "oops"
        : JsonSerializer.Serialize(args.Append(Environment.GetEnvironmentVariable("IPTO_NETWORK_ENV"))));
    return 0;
}

Environment.SetEnvironmentVariable("IPTO_NETWORK_ENV", "test");
var client = new NetworkClient(Environment.ProcessPath!);
const string file = "my $data; 1.json";

static void Check(JsonElement result, params string[] expected)
{
    if (!result.EnumerateArray().Select(x => x.GetString()).SequenceEqual(expected.Append("test")))
        throw new Exception($"Unexpected arguments: {result}");
}

Check(await client.MeAsync(), "me");
Check(await client.ProfileAsync(), "profile");
Check(await client.ListingsAsync(), "listings");
Check(await client.RequestsAsync(), "requests");
Check(await client.RequestAsync("id"), "request", "id");
Check(await client.ResponsesAsync(), "responses");
Check(await client.DrivesAsync(), "drives");
Check(await client.OffersAsync(), "offers");
Check(await client.OrdersAsync(), "orders");
Check(await client.LogoutAsync(), "logout");
Check(await client.DraftAsync(file), "draft", file);
Check(await client.DraftAsync(file, true), "draft", file, "--confirm");
Check(await client.SubmitAsync("id", "a b"), "submit", "id", "--updated-at", "a b");
Check(await client.SubmitAsync("id", "a b", true), "submit", "id", "--updated-at", "a b", "--confirm");
Check(await client.RespondAsync("id", file, false), "respond", "id", file);
Check(await client.RespondAsync("id", file, true), "respond", "id", file, "--confirm");
try
{
    await client.RequestAsync("fail");
    throw new Exception("Expected exit failure");
}
catch (IOException e) when (e.Message.Contains("7") && e.Message.Contains("offline")) { }
try
{
    await client.RequestAsync("invalid");
    throw new Exception("Expected JSON failure");
}
catch (JsonException) { }
Console.WriteLine("All CLI checks passed.");
return 0;
