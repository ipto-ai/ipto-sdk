# IPTO Network for Kotlin/JVM

Use JDK 21 and Gradle 8.12 on Windows, macOS or Linux with `ipto-network`
on PATH. Keep the sibling `../java` directory: Gradle compiles its process
adapter into this library. Include this directory as a Gradle subproject
and add `implementation(project(":ipto-network-kotlin"))` under that name.

Run `ipto-network login` interactively first. The CLI manages credentials.
Calls launch it directly with the inherited `IPTO_NETWORK_ENV`.

```kotlin
import ai.ipto.NetworkClient

fun main() {
    val client = NetworkClient() // or pass an absolute executable path
    println(client.requests())
    println(client.draft("listing.json"))
}
```

Calls block and return Jackson `JsonNode` values. Use an IO dispatcher in
coroutines. Launch, exit (including stderr) and JSON errors raise `IOException`;
thread interruption raises `InterruptedException`.

Methods: `me()`, `profile()`, `listings()`, `requests()`, `request(id)`,
`responses()`, `drives()`, `offers()`, `orders()`, `logout()`.
`draft(file)`, `submit(id, updatedAt)` and `respond(id, file)` preview locally
(`{"sent":false,"path":"…","preview":{…}}`). Only `confirm = true` adds
`--confirm`. Use UUID strings and the `updated_at` value from `listings()`.

Files must be regular UTF-8 JSON files up to 16 KiB with supplier metadata
objects. Example draft: `{"name":"Example","languages":["en"]}`.
Example response: `{"note":"Available","price":25,"currency":"USD"}`.

Run `gradle test` on macOS/Linux with Python 3 for the fake executable.
Tests skip Windows. Use `gradle --offline test` after dependencies are cached.
