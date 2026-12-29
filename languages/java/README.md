# IPTO Network for Java

JDK 21+, Maven, and `ipto-network` on PATH on Windows, macOS or Linux.
Run `ipto-network login` separately in a terminal. Calls start the CLI
directly and inherit `IPTO_NETWORK_ENV`. The CLI owns all credentials.

Run `mvn install` locally, then depend on `ai.ipto:ipto-network:0.1.0-SNAPSHOT`.

```java
import ai.ipto.IptoNetwork;

class Example {
    public static void main(String[] args) throws Exception {
        var client = new IptoNetwork(); // or pass an absolute executable path
        System.out.println(client.requests());
        System.out.println(client.draft("listing.json"));
    }
}
```

Methods block and return Jackson `JsonNode` values from JSON stdout.
`IOException` covers launch, exit (including stderr) and JSON errors.
Interruption propagates as `InterruptedException`.

Use `me()`, `profile()`, `listings()`, `requests()`, `request(id)`,
`responses()`, `drives()`, `offers()`, `orders()` or `logout()`.
`draft(file)`, `submit(id, updatedAt)` and `respond(id, file)` preview locally
(`{"sent":false,"path":"…","preview":{…}}`). Pass a final `true` to add
`--confirm`. IDs are UUID strings; copy `updated_at` from `listings()`.

Supply paths to regular UTF-8 JSON files up to 16 KiB. Use supplier metadata
objects such as `{"name":"Example","languages":["en"]}` for drafts or
`{"note":"Available","price":25,"currency":"USD"}` for responses.

`mvn test` uses a temporary Python 3 executable on macOS/Linux. The process
tests skip Windows. Use `mvn -o test` with dependencies already cached.
