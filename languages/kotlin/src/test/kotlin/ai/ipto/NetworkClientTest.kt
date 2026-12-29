package ai.ipto

import java.io.IOException
import java.nio.file.Path
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue
import org.junit.jupiter.api.condition.DisabledOnOs
import org.junit.jupiter.api.condition.OS
import org.junit.jupiter.api.io.TempDir

@DisabledOnOs(OS.WINDOWS)
class NetworkClientTest {
    @TempDir lateinit var dir: Path

    private fun fake(script: String): NetworkClient {
        val file = dir.resolve("fake cli").toFile()
        file.writeText("#!/usr/bin/env python3\n$script")
        assertTrue(file.setExecutable(true))
        return NetworkClient(file.absolutePath)
    }

    @Test fun arguments() {
        val cli = fake("import sys, json\nprint(json.dumps(sys.argv[1:]))")
        val file = "my \$data; 1.json"
        fun checkArgs(result: com.fasterxml.jackson.databind.JsonNode, vararg args: String) =
            assertEquals(args.toList(), result.map { it.asText() })

        checkArgs(cli.me(), "me")
        checkArgs(cli.profile(), "profile")
        checkArgs(cli.listings(), "listings")
        checkArgs(cli.requests(), "requests")
        checkArgs(cli.request("id"), "request", "id")
        checkArgs(cli.responses(), "responses")
        checkArgs(cli.drives(), "drives")
        checkArgs(cli.offers(), "offers")
        checkArgs(cli.orders(), "orders")
        checkArgs(cli.logout(), "logout")
        checkArgs(cli.draft(file), "draft", file)
        checkArgs(cli.draft(file, true), "draft", file, "--confirm")
        checkArgs(cli.submit("id", "a b"), "submit", "id", "--updated-at", "a b")
        checkArgs(cli.submit("id", "a b", true), "submit", "id", "--updated-at", "a b", "--confirm")
        checkArgs(cli.respond("id", file, false), "respond", "id", file)
        checkArgs(cli.respond("id", file, true), "respond", "id", file, "--confirm")
    }

    @Test fun errors() {
        val failed = fake("import sys\nsys.exit('offline')")
        assertTrue(assertFailsWith<IOException> { failed.me() }.message!!.contains("offline"))
        val malformed = fake("print('oops')")
        assertTrue(assertFailsWith<IOException> { malformed.me() }.message!!.contains("JSON"))
    }
}
