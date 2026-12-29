using System.ComponentModel;
using System.Diagnostics;
using System.Text;
using System.Text.Json;

namespace Ipto.Network;

public sealed class NetworkClient(string executable = "ipto-network")
{
    private async Task<JsonElement> RunAsync(string action, bool confirm = false, params string[] args)
    {
        var info = new ProcessStartInfo(executable)
        {
            UseShellExecute = false,
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            StandardOutputEncoding = Encoding.UTF8,
            StandardErrorEncoding = Encoding.UTF8
        };
        info.ArgumentList.Add(action);
        foreach (var arg in args) info.ArgumentList.Add(arg);
        if (confirm) info.ArgumentList.Add("--confirm");

        using var process = new Process { StartInfo = info };
        try
        {
            process.Start();
        }
        catch (Win32Exception ex)
        {
            throw new IOException($"Cannot start {executable}: {ex.Message}", ex);
        }
        process.StandardInput.Close();
        var stdout = process.StandardOutput.ReadToEndAsync();
        var stderr = process.StandardError.ReadToEndAsync();
        await Task.WhenAll(stdout, stderr, process.WaitForExitAsync()).ConfigureAwait(false);
        if (process.ExitCode != 0)
            throw new IOException($"{action} exited {process.ExitCode}: {stderr.Result.Trim()}");

        try
        {
            return JsonSerializer.Deserialize<JsonElement>(stdout.Result);
        }
        catch (JsonException ex)
        {
            throw new JsonException($"{action}: invalid JSON on stdout", ex);
        }
    }

    public Task<JsonElement> MeAsync() => RunAsync("me");
    public Task<JsonElement> ProfileAsync() => RunAsync("profile");
    public Task<JsonElement> ListingsAsync() => RunAsync("listings");
    public Task<JsonElement> RequestsAsync() => RunAsync("requests");
    public Task<JsonElement> RequestAsync(string id) => RunAsync("request", false, id);
    public Task<JsonElement> ResponsesAsync() => RunAsync("responses");
    public Task<JsonElement> DrivesAsync() => RunAsync("drives");
    public Task<JsonElement> OffersAsync() => RunAsync("offers");
    public Task<JsonElement> OrdersAsync() => RunAsync("orders");
    public Task<JsonElement> DraftAsync(string file, bool confirm = false) =>
        RunAsync("draft", confirm, file);
    public Task<JsonElement> SubmitAsync(string id, string updatedAt, bool confirm = false) =>
        RunAsync("submit", confirm, id, "--updated-at", updatedAt);
    public Task<JsonElement> RespondAsync(string id, string file, bool confirm = false) =>
        RunAsync("respond", confirm, id, file);
    public Task<JsonElement> LogoutAsync() => RunAsync("logout");
}
