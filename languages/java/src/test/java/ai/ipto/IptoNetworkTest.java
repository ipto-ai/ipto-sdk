package ai.ipto;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.DisabledOnOs;
import org.junit.jupiter.api.condition.OS;
import org.junit.jupiter.api.io.TempDir;

@DisabledOnOs(OS.WINDOWS)
class IptoNetworkTest {
    @TempDir Path dir;

    private IptoNetwork fake(String script) throws IOException {
        Path file = Files.writeString(dir.resolve("fake cli"), "#!/usr/bin/env python3\n" + script);
        assertTrue(file.toFile().setExecutable(true));
        return new IptoNetwork(file.toString());
    }

    @Test void arguments() throws Exception {
        var client = fake("""
                import json, os, sys
                print(json.dumps([os.getenv("IPTO_NETWORK_ENV"), *sys.argv[1:]]))
                """);
        var json = new ObjectMapper();
        String env = System.getenv("IPTO_NETWORK_ENV");
        String file = "my $data; 1.json";
        assertEquals(json.createArrayNode().add(env).add("me"), client.me());
        assertEquals(json.createArrayNode().add(env).add("profile"), client.profile());
        assertEquals(json.createArrayNode().add(env).add("listings"), client.listings());
        assertEquals(json.createArrayNode().add(env).add("requests"), client.requests());
        assertEquals(json.createArrayNode().add(env).add("request").add("id"), client.request("id"));
        assertEquals(json.createArrayNode().add(env).add("responses"), client.responses());
        assertEquals(json.createArrayNode().add(env).add("drives"), client.drives());
        assertEquals(json.createArrayNode().add(env).add("offers"), client.offers());
        assertEquals(json.createArrayNode().add(env).add("orders"), client.orders());
        assertEquals(json.createArrayNode().add(env).add("logout"), client.logout());
        var draft = json.createArrayNode().add(env).add("draft").add(file);
        assertEquals(draft, client.draft(file));
        assertEquals(draft.add("--confirm"), client.draft(file, true));
        var submit = json.createArrayNode().add(env).add("submit").add("id").add("--updated-at").add("a b");
        assertEquals(submit, client.submit("id", "a b"));
        assertEquals(submit.add("--confirm"), client.submit("id", "a b", true));
        var respond = json.createArrayNode().add(env).add("respond").add("id").add(file);
        assertEquals(respond, client.respond("id", file, false));
        assertEquals(respond.add("--confirm"), client.respond("id", file, true));
    }

    @Test void failures() throws Exception {
        var failed = fake("import sys\nsys.exit('offline')");
        assertTrue(assertThrows(IOException.class, failed::me).getMessage().contains("offline"));
        var malformed = fake("print('{} {}')");
        assertTrue(assertThrows(IOException.class, malformed::me).getMessage().contains("JSON"));
    }
}
