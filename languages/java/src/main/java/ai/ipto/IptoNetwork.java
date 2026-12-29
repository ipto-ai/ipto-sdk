package ai.ipto;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.FutureTask;

/** Blocking client for the locally installed supplier CLI. */
public final class IptoNetwork {
    private static final ObjectMapper JSON = new ObjectMapper()
            .enable(DeserializationFeature.FAIL_ON_TRAILING_TOKENS);
    private final String executable;

    public IptoNetwork() { this("ipto-network"); }
    public IptoNetwork(String executable) { this.executable = executable; }

    private JsonNode run(String action, boolean confirm, String... args)
            throws IOException, InterruptedException {
        var command = new ArrayList<>(List.of(executable, action));
        command.addAll(List.of(args));
        if (confirm) command.add("--confirm");
        var process = new ProcessBuilder(command).start();
        try {
            process.getOutputStream().close();
            var stderr = new FutureTask<>(() -> process.getErrorStream().readAllBytes());
            Thread.startVirtualThread(stderr);
            byte[] stdout = process.getInputStream().readAllBytes();
            int status = process.waitFor();
            String error = new String(stderr.get(), StandardCharsets.UTF_8);
            if (status != 0) {
                throw new IOException(action + " exited " + status + ": " + error.strip());
            }
            JsonNode result = JSON.readTree(stdout);
            if (result == null || result.isMissingNode()) {
                throw new IOException(action + ": empty JSON output");
            }
            return result;
        } catch (JsonProcessingException e) {
            throw new IOException(action + ": invalid JSON on stdout", e);
        } catch (ExecutionException e) {
            throw new IOException(action + ": cannot read stderr", e.getCause());
        } finally {
            if (process.isAlive()) process.destroyForcibly();
        }
    }

    public JsonNode me() throws IOException, InterruptedException { return run("me", false); }
    public JsonNode profile() throws IOException, InterruptedException { return run("profile", false); }
    public JsonNode listings() throws IOException, InterruptedException { return run("listings", false); }
    public JsonNode requests() throws IOException, InterruptedException { return run("requests", false); }
    public JsonNode request(String id) throws IOException, InterruptedException { return run("request", false, id); }
    public JsonNode responses() throws IOException, InterruptedException { return run("responses", false); }
    public JsonNode drives() throws IOException, InterruptedException { return run("drives", false); }
    public JsonNode offers() throws IOException, InterruptedException { return run("offers", false); }
    public JsonNode orders() throws IOException, InterruptedException { return run("orders", false); }
    public JsonNode logout() throws IOException, InterruptedException { return run("logout", false); }

    public JsonNode draft(String file) throws IOException, InterruptedException {
        return draft(file, false);
    }

    public JsonNode draft(String file, boolean confirm) throws IOException, InterruptedException {
        return run("draft", confirm, file);
    }

    public JsonNode submit(String id, String updatedAt) throws IOException, InterruptedException {
        return submit(id, updatedAt, false);
    }

    public JsonNode submit(String id, String updatedAt, boolean confirm) throws IOException, InterruptedException {
        return run("submit", confirm, id, "--updated-at", updatedAt);
    }

    public JsonNode respond(String id, String file) throws IOException, InterruptedException {
        return respond(id, file, false);
    }

    public JsonNode respond(String id, String file, boolean confirm) throws IOException, InterruptedException {
        return run("respond", confirm, id, file);
    }
}
