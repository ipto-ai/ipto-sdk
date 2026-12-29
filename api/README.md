# IPTO Network supplier API

**Production rollout is pending.** The target base URL is `https://network.ipto.ai/api/v1`.
[openapi.json](openapi.json) describes the 15 operations in OpenAPI 3.1. Use any
HTTPS client with JSON support. All examples below start at the repository root.

## Run the examples

Node 20+; no packages or configuration required:

```sh
node api/check.mjs
```

This runs a simulated sign-in, account read and logout, including pending
approval and rate limiting. It also checks the route inventory, local references,
authentication, response codes and sample payloads for drafts and replies.
It uses synthetic values, makes no network calls and needs no credentials.
It checks selected schema constraints, not full OpenAPI compliance.

After rollout, in a private interactive terminal:

```sh
node api/example.mjs --live
```

This explicitly contacts production. [example.mjs](example.mjs) displays the
verification address and short code, waits for your approval, prints only the
two capability flags from `/me` and attempts logout even if that read fails.
It never creates listings or sends replies. Avoid recorded terminals and CI.

## Authorize one user and organization

Use this device flow for native applications, CLIs and public clients. The
client identifier is public. Use `ipto-sdk` for external system integrations;
`ipto-network` identifies the native Rust SDK. Other registered IDs belong to
their respective IPTO applications. There is no client secret or service token.
An unattended integration cannot grant itself access.

1. On an explicit user action, `POST /auth/device` with `{"client":"ipto-sdk"}`.
   Keep `device_code` private in the initiating process. Validate
   `verification_uri` against the exact production address
   `https://network.ipto.ai/connect` before showing anything.
2. Present the returned `user_code` (two groups of four characters) and that
   address together in trusted UI. For a native app, open the system browser;
   for a public browser client, use a separate tab with `noopener` and keep
   the initiating page open. Have the user enter the code there and verify
   the requesting application and organization before approving. Only approve
   a code from a flow you just started. Never accept a code supplied by someone
   else, put it in a URL, or send it to logs, analytics, chat or support.
3. The verification website handles browser sign-in and consent. **Web apps
   must never pass user tokens to the integration.** No cookie import, token
   paste, redirect payload, deep link or `postMessage` handoff. The initiating
   client obtains its own grant directly through polling. Browser clients
   require an allowed origin; check CORS support before deployment. Omit
   cookies and reject redirects on API calls.
4. Wait `interval` seconds (currently 5), then `POST /auth/token` with
   `{"device_code":"<private value from step 1>"}`. Poll serially until
   `expires_in` seconds elapse (currently 900). On `400 authorization_pending`,
   wait and repeat. On `429 slow_down`, increase subsequent waits by at least
   five seconds. Stop on cancellation, expiry, `invalid_code`, `expired_token`
   or any unexpected error. Restart only on user action. A grant is single-use.
5. On success, send `Authorization: Bearer <access_token>` to this API only.
   Use an OS credential store for native persistence; keep browser grants
   in memory. Never log codes, tokens, headers or full auth bodies. Respect
   `expires_at` (30 days) and the 12-hour idle limit. There is no refresh
   token. On `401 sign_in` clear the grant and offer sign-in again.
6. `GET /me` identifies the user and organization tied to this grant. Confirm
   that context before writes. Switching accounts in the browser does not
   change the grant. To disconnect, `POST /auth/logout` with `{}` and the
   bearer header. Clear local credentials even on failure; if the request
   failed, server-side revocation is unconfirmed.

## Make requests

Send `Content-Type: application/json` and a JSON object on **every POST**,
including logout. Limit the encoded body to 16,384 bytes. Field length limits
count UTF-16 code units; supplementary characters count twice. GETs have no
body. Collection responses are bare arrays. Encode opaque `id` values as
individual URL path segments. Preserve timestamps exactly when echoing them.

| Method and path | Purpose |
| --- | --- |
| `GET /me` | User, membership, vocabulary and capability hints |
| `GET /profile` | Profile, score (0–100) and tips |
| `GET /listings` | Organization listings, including drafts |
| `POST /listings` | Create a draft (`201`) |
| `POST /listings/{id}/submit` | Submit a reviewed draft (`200`) |
| `GET /requests` | Visible open requests, match labels and response flags |
| `GET /requests/{id}` | Request details, including brief and budget note |
| `POST /requests/{id}/respond` | Send the organization's response (`201`) |
| `GET /responses` | Organization responses, newest first |
| `GET /offers` | Offers, including expiry status |
| `GET /orders` | Non-draft supply orders |
| `GET /drives` | Drive invitations and answers; may return `[]` |

### Draft, review, submit

Use keys from `/me.vocab` in writes and labels for display. For example,
`POST /listings` with:

```json
{
  "name": "Example corpus",
  "kind": "dataset",
  "modality": "text",
  "summary": "Public domain prose",
  "languages": ["en"],
  "regions": ["global"],
  "personal_data": "none",
  "rights_basis": "public_terms"
}
```

Creation needs `name`, `kind` and `modality`. Find the returned `id` in
`GET /listings`. Show the current draft to the user for approval. Submission
also needs a summary and at least one region or language. Datasets and RL
environments need both rights basis and personal data classification.
Send only `{"updated_at":"2026-01-01T00:00:00.000Z"}` to
`POST /listings/{id}/submit`, replacing the example timestamp with the
reviewed string. Avoid date conversions that change fractional seconds or
the timezone suffix. On `incomplete_listing`, show `missing`. On
`refresh_listing`, fetch again and repeat review. On `review_on_web`,
finish in the web editor (for example, when samples are attached).

### Respond once

Read the request by `id`, check `status` and `responded`, and confirm the
final message and any price with the user. Example `POST /requests/{id}/respond`:

```json
{"note":"We can deliver 100 reviewed records.","price":2.5,"price_unit":"record","currency":"USD"}
```

Only `note` is required. Optional `listing_id` must identify a non-rejected
listing in this organization. Omit `price` or send `null` for no quote.
`closed` and `refresh_response` are conflicts: reread the request and
`/responses`. A second POST cannot replace an existing reply. After a timeout
or `500`, check current state before retrying any write; creating another
draft can produce a duplicate.

Errors are JSON objects with an `error` string. `400` includes invalid JSON,
non-object bodies and field errors. `403` can indicate role, organization
status, eligibility, identity checks or outstanding terms; capability flags
are hints. Drives require response permission. `404` means the resource is
unavailable to this account. `413` means an oversized body, `415` a wrong
content type. See the operation responses for exact error codes.

## Optional: generate another language client

Use an installed OpenAPI Generator CLI 7.x with OpenAPI 3.1 support. Record
the exact version in your build. Generation is optional; the offline check
does not install or invoke it. These commands write to a separate sibling
directory. Use a fresh output directory for each target.

```sh
openapi-generator-cli version
openapi-generator-cli validate -i api/openapi.json
openapi-generator-cli list
openapi-generator-cli config-help -g dart-dio
openapi-generator-cli generate -i api/openapi.json -g dart-dio -o ../ipto-generated/dart-dio
```

For another target, substitute its generator ID in `config-help`, `-g` and
the output path. Or run this POSIX shell example for multiple targets:

```sh
for gen in c cpp-restsdk dart-dio scala-sttp swift5 elixir haskell-http-client; do
  openapi-generator-cli generate -i api/openapi.json -g "$gen" -o "../ipto-generated/$gen" || break
done
```

| Language | Generator ID | Build tooling to check |
| --- | --- | --- |
| C | `c` | CMake, libcurl |
| C++ | `cpp-restsdk` | CMake, C++ REST SDK |
| Dart / Flutter | `dart-dio` | Dart SDK, `dart pub get`, generated serialization steps |
| Scala | `scala-sttp` | JDK, sbt |
| Swift | `swift5` | Swift Package Manager |
| Elixir | `elixir` | Mix |
| Haskell | `haskell-http-client` | GHC, Stack or Cabal |
| Java / Kotlin | `java`, `kotlin` | JDK, Maven or Gradle |
| C# / Go | `csharp`, `go` | .NET SDK or Go modules |
| Python / TypeScript | `python`, `typescript-fetch` | Python environment or Node and TypeScript |

Generator availability and 3.1 support vary by version. Follow the emitted
README for dependencies and builds. Test serialization against the examples,
especially nullable `price` and `listing_id`, array responses, empty `{}` on
logout, exact `updated_at`, and non-2xx JSON polling responses. Configure the
base URL once, ensure exactly one `Bearer ` prefix, and disable automatic
retries on writes. Implement consent, polling, secure storage and sign-out
around the generated HTTP calls. Review generated code before distribution.
