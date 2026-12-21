---
description: Start an approved EVX program, exchange text or bytes, reconnect after refresh, verify source and inspect local usage.
---

# EVX commands

Use these commands through [EpixFrame](index.md#calling-a-command) on a local node. For a notebook declaration and page example, see [Interactive sessions](../build/evx.md#interactive-sessions). The guest program uses `evx.call` for approved networking and storage. Only the page calls the wrapper commands below.

## Open a session

1. Read [evxInspect](xite.md#evxinspect) and [evxStatus](xite.md#evxstatus). Check the program, effective limits, requested destinations and host support. A public gateway cannot start or resume programs.
2. On a user action, send [evxRequest](wrapper.md#evxrequest) with the signed program ID. Request persistent storage only for a program declaring `terminal.storage`. Omitting the option starts a temporary session.
3. Check for errors, denial and the actual storage mode before sending data. Use one exchange at a time. The wrapper keeps the consent token private.

```js
async function startNotebook() {
  const result = await epixFrame.cmd("evxRequest", {
    program: "notebook",
    terminal_options: { persistent_storage: true }
  });
  if (!result?.granted) return null;
  if (!result.terminal) throw new Error("Session did not start");
  if (!result.persistent_storage) {
    await epixFrame.cmd("evxTerminal", { terminal: result.terminal, stop: true });
    throw new Error("Storage approval required");
  }
  return result.terminal;
}
```

The Promise rejects on a response containing `error`, even if the user gave consent. Catch it in the button handler. Use the [callback form](wrapper.md#evxrequest) to inspect both fields. Read `wall_seconds` from the successful response. The mobile ceiling of 300 seconds is an upper bound. Other resource limits, loss of foreground execution and a lack of polling can end a run sooner.

### evxTerminal

Send input, poll output or request shutdown. Only the connection currently attached to this xite’s approved session can exchange data.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `terminal` | string | yes | ID returned by the wrapper when starting or resuming. |
| `input` | string | no | UTF-8 text for `terminal.io`. Omit to poll. |
| `input_b64` | string | no | Standard padded Base64 for `session.binary` on supported desktops. |
| `stop` | boolean | no | Request shutdown. Omit input when stopping. |

The reply contains `output` for text or `output_b64` for binary, `done` and a possible final `message`. Output is a stream. Buffer fragments until the application has a complete record. Do not send both input fields. The input limit is 1,024 decoded bytes per exchange and 8 KiB queued.

```js
async function exchange(terminal, input = "") {
  const part = await epixFrame.cmd("evxTerminal", { terminal, input });
  document.getElementById("output").append(part.output || "");
  return part.done;
}
```

Poll even when the user is idle. After about 30 seconds without polling a session can close. Stop polling on `done`, stop requests or errors. The [session helper](../build/evx.md#start-and-stop-from-the-page) handles this loop. A wrong encoding, a full input queue or an unavailable connection causes an error.

### evxResumeTerminal

Ask the local wrapper to reconnect to a **running text session** for this xite. No new execution grant is issued. The wrapper supplies its private ticket.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `recover` | boolean | no | Set to `true` on a user action to offer confirmation if the ticket is missing. |

```js
const resumed = await epixFrame.cmd("evxResumeTerminal", {});
if (resumed?.terminal) {
  document.getElementById("output").textContent = resumed.output || "";
  // Continue polling on resumed.terminal from this connection.
}
```

- `null` means there is no resumable session. Binary sessions cannot reconnect.
- `{running: true}` means the session exists but the page did not attach. Offer a reconnect button.
- `{terminal, output, wall_seconds, …}` means this connection now owns the session. The previous connection loses access. The replay includes up to 64 KiB of recent output.

After the program exits, start a new approved run to [restore a committed snapshot](../build/evx.md#save-and-restore-state). A reconnect ticket cannot restore an exited process.

### evxRequestRevoke

Ask the wrapper to confirm disabling EVX for the bound xite. The user decides. Call `await epixFrame.cmd("evxRequestRevoke", {})` with no arguments in the object. Cancellation returns `{revoked: false}`. Success returns `revoked: true`, `xite`, `had_grant` and `stopped_run`. Scheduled work stops. A public gateway refuses the request.

## Compile and verify

These page commands use the local wrapper's compiler. Shared gateway visitors cannot use them. Verification compares the signed WebAssembly entry with a local rebuild. It grants no access and says nothing about the safety of the program.

### evxCompile

Compile a draft without executing it. Pass `source`, one AssemblyScript string up to 64 KiB. The result includes `wasm_b64`, `wasm_sha256`, `size`, `profile`, `recipe`, `sdk` and `compiler_sha256`. Output must fit 512 KiB. A draft build never marks a published program verified.

```js
const draft = await epixFrame.cmd("evxCompile", {
  source: "export function run(): i32 { return 42; }"
});
```

### evxSource

Read the signed source and build inputs for a `program` ID. An optional `fingerprint` requires a matching version. A status summary without a fingerprint means there are no eligible inputs to verify. Check for that case before calling `evxVerify`.

```js
const inputs = await epixFrame.cmd("evxSource", { program: "calc" });
```

### evxVerify

Rebuild a signed `program`. Pass its `fingerprint` from `evxSource` to detect changes during review. The wrapper takes the source and entry from the current xite. A successful comparison reports `verified` or `mismatch`, with hashes for the published and rebuilt entries.

```js
if (inputs?.fingerprint) {
  const result = await epixFrame.cmd("evxVerify", {
    program: "calc", fingerprint: inputs.fingerprint
  });
  console.log(result.status, result.wasm_sha256, result.rebuilt_sha256);
}
```

## Local management

The following commands are reserved for the local wrapper or operator, with one compiler-only exception. See [EVX management](admin.md#evx-management-wrapper-only) for grants, limits, jobs and workspace recovery. The examples use the local operator socket with `XITE` set to the full address.

### evxActivity

Read up to 50 entries in each of `running`, `queued`, `scheduled` and `runs`. Times are Unix seconds. An empty object selects node-wide activity. Pass `xite` to filter.

```sh
epix-server siteCmd "$XITE" evxActivity '{}'
```

### evxWorkspaceUsage

Measure the bound workspace or pass an explicit `xite`. The response includes `used_bytes`, `entries`, `limit_bytes` and `host_ceiling_bytes`. A missing workspace uses zero bytes. Unknown usage or an inactive grant can return null measurements or a null limit. This command and `evxActivity` remain available when execution is disabled.

```sh
epix-server siteCmd "$XITE" evxWorkspaceUsage '{}'
```

### evxSetSourcePolicy

Require verified builds before future runs on this node. Pass a boolean `required` and optionally `xite`. The reply reports `require_verified_source`. After a successful rebuild, previously approved jobs can resume. Pause them first if each update needs review.

```sh
epix-server siteCmd "$XITE" evxSetSourcePolicy '{"required":true}'
```

### evxCheckBuild

Only the local compiler wrapper may submit `compiler_sha256` and `wasm_b64`. For a signed entry, it supplies `program` and `fingerprint` together. The node validates the build and returns compilation metadata or the signed comparison result. Pages use [evxCompile](#evxcompile) or [evxVerify](#evxverify).
