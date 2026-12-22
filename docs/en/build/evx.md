---
description: Publish a WebAssembly program, request consent, open an interactive session, save a snapshot and schedule background work on desktop or mobile.
---

# EVX programs

EVX (Epix Virtual eXecution) runs WebAssembly published by a Xite on the user's node. Choose a **one-time run** for a calculation, an **interval job** for periodic updates or a **foreground session** for an editor, terminal or other interactive app. A single Xite can declare several programs.

## Status and availability

| Host | Where the guest runs | Interactive channels |
| --- | --- | --- |
| Linux | Confined worker requiring Landlock ABI 3 or newer and seccomp | Text and binary |
| macOS | Confined child process or the XPC backend in specially packaged builds | Text and binary on supported workers |
| Windows | Pulley interpreter inside an AppContainer with Job Objects | Text and binary |
| Android and iOS | Wasmi interpreter in the app process, without WASI or a JIT | Text, one foreground session per phone |
| Public gateway | Inspection only | None |

Check `evxInspect` on the installed node. Older builds may lack mobile EVX entirely or support only temporary offline terminals. Look for `host.mobile_interpreter` and `host.mobile_interactive` before offering mobile networking or persistent storage. If `evxStatus` reports `unsupported_host`, keep the rest of the page usable.

!!! warning "Review the publisher before enabling EVX"
    A signature identifies the publisher. It cannot establish that the code is safe. A mobile interpreter bug could affect the whole app, including the node and wallet. The project tracks independent security review as an open [release requirement](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-release-review.md).

## How it fits together

1. Publish the program and a signed `evx` section in the root `content.json`. The declaration requests access.
2. On a user action, ask the local wrapper for consent with `evxRequest`. The wrapper displays the publisher, capabilities, destinations, limits and schedules before running anything.
3. The node checks the root signature and program file hashes against the approved declaration. It applies the effective limits for this host.
4. The guest uses its single `evx.call` import to ask a broker for each operation. Only approved capabilities are available. Host files, sockets and signing keys stay under node control.

To review access, pull down the fix icon and open **EVX → This xite**. The operator can pause a job, change a workspace quota or choose **Turn off EVX**. **All xites** shows queued, running, scheduled and recent work.

## Declare a program

The declaration is a top-level `evx` object in the root `content.json`. The [root signing policy](content-json.md#delegated-signers-on-the-root) covers the declaration. A directory grant cannot authorize EVX changes.

```json title="content.json (excerpt)"
{
  "files": {
    "evx/tally.wasm": { "sha512": "<64 hex characters>", "size": 164 },
    "index.html": { "sha512": "<64 hex characters>", "size": 2210 }
  },
  "evx": {
    "version": 1,
    "programs": {
      "tally": {
        "runtime_profile": "wasm-core-v1",
        "entry": "evx/tally.wasm",
        "allow_run_once": true,
        "capabilities": [
          { "api": "workspace.read" },
          { "api": "workspace.write" }
        ],
        "limits": {
          "fuel": 5000000,
          "storage_bytes": 16384
        }
      }
    },
    "jobs": {
      "refresh": {
        "program": "tally",
        "schedule": {
          "type": "interval",
          "seconds": 1800,
          "anchor": "unix_epoch",
          "missed": "skip"
        },
        "max_concurrency": 1
      }
    }
  }
}
```

### Section fields

| Field | Required | Meaning |
| --- | --- | --- |
| `version` | Yes | Must be the integer `1` |
| `programs` | Yes | Map of program ID to program object |
| `jobs` | No | Map of job ID to job object |
| `streams` | No | Reserved. Any entry is reported as unsupported. |

IDs use ASCII letters, digits, `_`, `.` and `-`, start with a letter or digit, and are 1 to 128 characters long.

### Program fields

| Field | Required | Meaning |
| --- | --- | --- |
| `runtime_profile` | Yes | Must be `wasm-core-v1` to be usable |
| `entry` | Yes | Path of the module that exports `run`, relative to the xite root |
| `dependencies` | No | Additional file paths pinned and verified together with the entry. No duplicates, and none equal to the entry. |
| `allow_run_once` | No | Whether you ask for the program to be runnable on demand. Defaults to `false`. |
| `capabilities` | Yes | Up to 64 distinct [capabilities](#capabilities). Network requests can include `destinations`. Use `[]` for pure computation. |
| `limits` | No | Requested resource limits. Unnamed limits use the defaults below. |

Every file in the closure (the entry plus its dependencies) must be listed in the manifest's required `files` map. A file under `files_optional` cannot be used, because optional files are not guaranteed to be present. A closure may contain at most 16 files, each at most 1 MiB, and 4 MiB in total.

The **mobile entry module** must fit in 64 KiB, including for interactive sessions. Keep signed input data in `dependencies` and request `program.read` to read it in chunks. Desktop compilation and transport also impose their own bounds. Test the built module on each target.

### Job fields

| Field | Required | Meaning |
| --- | --- | --- |
| `program` | Yes | ID of a usable program in the same declaration |
| `schedule.type` | Yes | Must be `interval` |
| `schedule.seconds` | Yes | Period in whole seconds, at least 1 |
| `schedule.anchor` | Yes | Must be `unix_epoch`: occurrences fall on multiples of the period since the Unix epoch |
| `schedule.missed` | Yes | `skip` drops missed occurrences. `coalesce` collapses them into one catch-up run. |
| `max_concurrency` | No | 1 to 16. Defaults to 1. |

### Malformed versus unsupported

The parser is strict, and it distinguishes two kinds of problem:

- **Malformed** input fails the whole section: duplicate JSON keys anywhere in `content.json`, unknown fields, wrong types, bad identifiers, path escapes, missing required fields, a float where an integer belongs (`1800.0` is refused), or a `version` other than `1`. Nothing in a malformed declaration is usable.
- **Unsupported** requirements disable only the affected program or job and are shown to the user with a reason: an unknown capability, another runtime profile, a non-interval schedule, an unknown limit name, limits outside the valid range, a closure of more than 16 files, or any `streams` entry.

There is no permissive fallback. An unknown schedule type does not become "run manually", and an unknown limit is not replaced by a default.

## Capabilities

Select capabilities for each program. Ordinary programs and scheduled jobs can use the workspace. A foreground session needs a channel and can request its own network and snapshot access. Keep these in separate programs.

| Capability | What the guest can do |
| --- | --- |
| `workspace.read`, `workspace.write` | Read base64 data or write text by relative path in this Xite's private workspace |
| `trackers.refresh` | Queue a node-managed [signed tracker contribution](https://github.com/EpixZone/EpixNet/blob/main/docs/evx.md#signed-tracker-contributions) using approved feeds and identity |
| `game.score.get` | Request a test value of 42 |
| `terminal.io` | Exchange text with the page |
| `session.binary` | Exchange binary data on desktop |
| `program.read` | Read verified dependencies in signed order |
| `terminal.storage` | Save or load a program snapshot in an approved persistent session |
| `network.http`, `network.tcp`, `network.udp` | Request HTTP(S), outbound TCP or connected UDP through the broker |
| `network.ping` | Request a supported host echo or an EpixNet Xite ping |
| `epix.connect` | Exchange encrypted requests and replies with an approved Xite |

A failed broker request can return `{"ok":false,"error":"<message>"}`. Check the response before using the result. A send that times out may already have reached its destination.

### The workspace

Each xite gets a private workspace directory under the node's private data folder, outside every served xite directory. Peers cannot fetch it and pages cannot read it. Only the xite's own granted programs reach it, and only through the broker.

| Workspace limit | Value |
| --- | --- |
| File size | 2048 bytes per read or write |
| Entries (files plus directories) | 128 |
| Path depth | 8 components, each up to 255 bytes, 512 bytes in total |
| Total storage | The `storage_bytes` limit, including staging copies |

Paths are relative, use `/` as the separator, and may not contain `.` or `..` components, a component that starts with `..` or `.pending-`, backslashes, colons or control characters.

On mobile, the node stages changes in memory and commits them together after a successful run and final permission check. On desktop, a write is staged, synced and then committed only after the supervisor re-authorizes it. If anything fails after that point the run ends with `effect_unknown`: the file may or may not have changed. The host records a digest of every authorized write and returns a read only when the bytes match an authorized version, so a file replaced behind the program's back is denied instead of read.

## Limits

The host clamps each signed request to its ceiling. Omitting a field uses the default, which can be much smaller than the ceiling. Check the program's `effective_limits` in `evxInspect`.

| Field | Default | Ordinary desktop | Ordinary mobile | Interactive desktop | Interactive mobile |
| --- | ---: | ---: | ---: | ---: | ---: |
| `memory_bytes` | 1 MiB | 64 MiB | 4 MiB | 192 MiB | 64 MiB |
| `fuel` | 100,000 | 1 billion | 10 million | 1 trillion | 300 billion |
| `host_calls` | 16 | 256 | 64 | 16,384 | 16,384 |
| `wall_seconds` | 2 | 30 | 30 | 600 timed | 300 |
| `host_call_seconds` | 0.8 | 5 | 5 | 30 | 5 |
| `process_cpu_seconds` | 2 | 30 | 30 | 180 | 60 |
| `process_rss_bytes` | 128 MiB | 512 MiB | Shared process | 1 GiB | Shared process |
| `storage_bytes` | 4 KiB | 16 MiB | 256 KiB | 4 MiB snapshot | 4 MiB snapshot |

The storage ceiling for sessions requires `terminal.storage` and persistent mode. Ordinary mobile programs also use the CPU allowance as an elapsed time limit. The mobile interpreter cannot measure the guest's process memory separately. Desktop resident memory is sampled. The [declaration validator](https://github.com/EpixZone/EpixNet/blob/main/crates/evx-api/src/limits.rs) rejects invalid ranges, including `host_call_seconds` above `wall_seconds`.

**On phones, five minutes is a ceiling, including startup.** A phone stops a session at the first exhausted budget. Active time excludes broker waits and host pauses. When idle, send empty `terminal.io` output with a positive `wait_ms` (up to 250). This lets EVX slow repeated empty polls and wake promptly for input. Busy loops still consume fuel and active time. Request sufficient calls, fuel and active time alongside `wall_seconds`.

## Write a program

To start in the wrapper, open **EVX → This xite → Compile AssemblyScript**, enter the following function and choose **Compile to Wasm**.

```ts
export function run(): i32 {
  return 19 + 23;
}
```

Download `program.ts`, `program.wasm` and `build.json` together into `evx/`. Point `entry` to `evx/program.wasm`, set `allow_run_once` to `true`, use `"capabilities": []` and sign the files as required content. No job is needed. Review and run once to check for `value: 42`. The [compiler guide](https://github.com/EpixZone/EpixNet/blob/main/tools/evx-compiler/README.md) covers the SDK and offline build.

### WebAssembly interface

For another toolchain, produce a core module with the following interface.

- It exports a function `run` with the signature `() -> i32`. The return value is reported as the run's `value`.
- It exports its linear memory as `memory`, with no declared maximum (the host sets the limit).
- It may import exactly one function, `evx.call`, with the signature `(i32, i32, i32, i32) -> i32`. No other import is accepted, including WASI.
- It has no start function, and exports no name beginning with `evx`.

The allowed feature set is the WebAssembly MVP plus mutable globals, sign extension, saturating float conversions, multi-value and bulk memory. SIMD, reference types, garbage collection, exceptions, tail calls, threads, 64-bit memory, multiple memories and the component model are disabled. A table must declare a bounded maximum.

`evx.call(req_ptr, req_len, out_ptr, out_cap)` sends one JSON request and writes the JSON response into your buffer:

| Return value | Meaning |
| --- | --- |
| 0 or greater | Length of the response written at `out_ptr` |
| `-1` | Invalid pointer, length or memory, or an output capacity outside 4096 to 8192 bytes |
| `-2` | The response does not fit |

A request may be up to 8192 bytes. Offer an output buffer of 4096 to 8192 bytes: 4096 bytes is the largest response, and a capacity below 4096 or above 8192 is refused with `-1`.

The smallest useful program computes a value and needs no capability:

```wat title="evx/calc.wat"
(module
  (memory (export "memory") 1)
  (func (export "run") (result i32)
    i32.const 19
    i32.const 23
    i32.add))
```

A program that writes a workspace file keeps its request in a data segment:

```wat title="evx/tally.wat"
(module
  (import "evx" "call" (func $call (param i32 i32 i32 i32) (result i32)))
  (memory (export "memory") 1)
  ;; 63 bytes of JSON at offset 0
  (data (i32.const 0)
    "{\22op\22:\22workspace.write\22,\22path\22:\22state/last.txt\22,\22text\22:\22hello\22}")
  (func (export "run") (result i32)
    i32.const 0      ;; request pointer
    i32.const 63     ;; request length
    i32.const 4096   ;; response buffer pointer
    i32.const 4096   ;; response buffer capacity
    call $call))
```

Convert the text format to a binary module with a WebAssembly assembler such as `wat2wasm` from WABT or `wasm-tools parse`, and publish the `.wasm` file. You can use any language toolchain that emits a core module, as long as the output meets the profile above. Toolchains that enable reference types, SIMD or threads by default must be configured to turn them off, and the module must not import WASI.

## Publish a program

1. Put the compiled module in the xite, for example at `evx/tally.wasm`.
2. Add the `evx` section to the root `content.json`.
3. Sign the xite. Signing records the module's size and hash in `files`, which is what the declaration is bound to.
4. Publish as usual. See [Publishing](publishing.md).

Check the result before you ask users for consent. Open the file browser for your xite and follow the **EVX declaration** link, or go to `/list/<address>?evx=1`. The panel shows the signature status, the declaration digest, every program with its pinned files, the requested capabilities and limits, the jobs, and every unsupported item with its reason. It never compiles or runs anything. The file browser itself is described in [Dashboard and sidebar](../start/dashboard.md).

## Ask for consent from a page

A page can ask and can read status. It cannot grant, revoke, change limits or start a run directly.

```js title="js/evx.js"
// Ask the user to enable EVX, or to run one program once.
function requestEvx(program) {
  return new Promise((resolve) => {
    const params = program ? { program } : {};
    epixFrame.cmd("evxRequest", params, resolve);
  });
}

async function enableOrRun() {
  const answer = await requestEvx("tally");
  if (answer.error && answer.granted === undefined) {
    showStatus("EVX is not available here: " + answer.error);
  } else if (!answer.granted) {
    showStatus("EVX was not enabled.");
  } else if (answer.mode === "once") {
    // Allow once runs the program immediately and returns its result.
    showResult(answer.result, answer.error);
  } else {
    showStatus("EVX is enabled for this xite.");
  }
}
```

The examples use `epixFrame`, the ready-made instance of the [EpixFrame library](../libraries/epixframe.md). Call `enableOrRun` from a user action such as a button.

Use the callback form shown here. An "allow once" answer can carry both `granted: true` and an `error` (the grant happened but the run failed), which a promise wrapper that rejects on `error` would hide.

Possible answers:

| Answer | Meaning |
| --- | --- |
| `{granted: true, mode: "enable"}` | A persistent grant was stored |
| `{granted: true, mode: "once", result}` | The named program ran once. `result` is the run result. |
| `{granted: true, mode: "once", result: null, error}` | Consent was given but the run did not complete |
| `{granted: false}` | The user chose **Deny** or closed the dialog |
| `{granted: false, mode, error}` | The node refused the grant, for example because the xite is unsigned or not fully downloaded, or the declaration changed while the dialog was open |
| `{error}` | No dialog was shown: a public gateway, a node without EVX, a missing `evx` section or a malformed one |

**Allow once** is offered only when the page named a program that is usable and declares `allow_run_once: true`.

The dialog lists the xite and publisher, the integrity status, each program with its entry file and hash prefix, capabilities and limits, the declared triggers, anything this node cannot honor, and the effective limits. When the declaration has at least one usable job, a separate paragraph states that enabling lets those jobs run in the background even when no page of the xite is open.

### Read status

```js
epixFrame.cmd("evxStatus", {}, (status) => {
  if (!status || status.error) return hideEvxPanel(); // this node has no EVX
  const enabled = status.grant && status.grant.enabled;
  const reasons = status.reasons;        // for example ["no_grant"] or ["unsupported_host"]
  const lastRun = (status.runs || [])[0]; // newest first, up to 10; absent on a public gateway
  renderEvxPanel(enabled, reasons, status.jobs, lastRun);
});
```

`evxStatus` returns the grant, recent run records, whether a run is in progress, a `reasons` list (`no_grant`, `revoked`, `expired`, `run_once_not_allowed`, `background_not_allowed`, `unsupported_host`, `plugin_disabled`), the host's ceiling and each registered job with its `next_due_unix`, `failures`, `runs_today`, `paused_reason` and `waiting_reason`. `evxInspect` returns the declaration summary that the consent dialog is drawn from. On a public gateway both are redacted: the grant becomes a bare `{enabled}`, each job only `{job, enabled}`, the reasons are limited to `no_grant`, `unsupported_host` and `plugin_disabled`, and the run history is removed.

A run result has a `status` of `ok`, `error`, `denied`, `timeout`, `resource_limit`, `effect_unknown` or `quarantined`, the `value` that `run` returned, the broker `responses`, and usage figures such as `fuel_used`.

## Interactive sessions

A running Wasm program keeps its state across input events. The Xite supplies the controls. Start with the [working counter example](https://github.com/EpixZone/EpixNet/tree/main/crates/epix-evx/examples/interactive) to try it without networking. For a notebook that fetches a public reference and saves drafts, implement the guest as `evx/notebook.wasm` and add this entry to `evx.programs`. The example below covers the declaration and page controls. The guest must handle the input stream and implement any fetch and save commands.

```json
{
  "notebook": {
    "runtime_profile": "wasm-core-v1",
    "entry": "evx/notebook.wasm",
    "allow_run_once": true,
    "capabilities": [
      {"api": "terminal.io"},
      {"api": "terminal.storage"},
      {"api": "network.http", "destinations": ["example.org:443"]}
    ],
    "limits": {
      "wall_seconds": 300,
      "process_cpu_seconds": 60,
      "host_calls": 16384,
      "host_call_seconds": 5,
      "fuel": 300000000000,
      "storage_bytes": 1048576
    }
  }
}
```

Use one channel. A desktop binary app can substitute `session.binary` for `terminal.io`. Interactive programs cannot also use workspace helpers or run as jobs.

### Start and stop from the page

Copy [session.js](https://github.com/EpixZone/EpixNet/blob/main/crates/epix-evx/examples/interactive/session.js) into the Xite, load it before this script and sign both scripts with the module. Connect the example to buttons with IDs `start`, `send` and `stop`, a `draft` input, a `persistent` checkbox and an `output` element.

```js
const el = id => document.getElementById(id);
const command = (cmd, params) =>
  new Promise(resolve => epixFrame.cmd(cmd, params, resolve));

el("start").onclick = async () => {
  el("start").disabled = true;
  try {
    const session = await openEvxSession(
      command, "notebook", text => el("output").append(text),
      { persistentStorage: el("persistent").checked }
    );
    if (!session) return;
    el("send").onclick = () => session.write(el("draft").value + "\n");
    el("stop").onclick = () => session.stop();
    await session.finished;
  } catch (error) {
    el("output").append(error.message);
  } finally {
    el("start").disabled = false;
    el("send").onclick = el("stop").onclick = null;
  }
};
```

The helper serializes `evxTerminal` calls. Treat output as a stream and buffer incomplete lines. A page refresh can reattach to a still-running session with `evxResumeTerminal`. See the [EVX API](../api/evx.md) for the wrapper commands.

### Fetch a reference

Inside the guest, pass a request like this through `evx.call`.

```json
{"op":"network.http","method":"GET","url":"https://example.org/","data_b64":""}
```

Check `ok`, the HTTP `status` and `truncated` before decoding `data_b64`. The response body is limited to 2,800 bytes. The broker follows no redirects.

For HTTP, TCP and UDP, list up to 16 exact lowercase `host:port` destinations per capability. HTTP scope covers both schemes and every path on that port. Use HTTPS. `network.ping` takes hosts without ports or full Xite addresses. `epix.connect` takes full Xite addresses. A sole `"*"` requests all permitted destinations. Prefer the narrowest scope that works.

Direct HTTP, TCP and UDP require public unicast destinations and an allowed direct route. Offline mode and proxy policy can block them. Direct traffic can reveal the user's IP. Each session shares four sockets, 32 connection or request attempts and 1 MiB of application data across both directions. See [network calls and peer messages](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-terminal.md#network-permissions) for the full guest protocol.

### Save and restore state

Each phone launch requires **Allow once**, even if the user has enabled scheduled work. A temporary session cannot access the saved snapshot. In persistent mode, the guest must implement save and restore.

1. Ask `{"op":"terminal.storage","operation":{"action":"status"}}`. When available, `read` the previous snapshot in chunks by byte `offset`.
2. To save, send `begin`, sequential `append` operations with `offset` and `data_b64`, then `commit` with the total `bytes`. Check every reply.
3. Checkpoint while the app is visible. Backgrounding stops the guest and closes sockets. The next approved launch can restore the last committed snapshot.

For a phone smoke test, open `linux.epix`, choose **5 minutes** and **Persistent**, select **Boot Linux** and review the prompt. Run `echo hello > /root/note` followed by `poweroff`. Wait for shutdown. On the next persistent boot, `cat /root/note` should print `hello`. A temporary boot should have no access to that file.

## Consent, updates and revocation

- **Grants are bound to the declaration.** The wrapper sends the declaration digest it showed the user, and the node refuses the grant if the declaration or the bound files changed in the meantime.
- **Updates inside the grant need no new prompt.** Ordinary signed updates from the same owner can run inside an existing grant. Networking requires fresh consent when the declaration changes. Phones ask again for each interactive launch.
- **Wider requests wait.** If a new version asks for more, scheduled jobs pause with `declaration_outgrew_grant` and nothing beyond the grant runs until the user consents again.
- **Rollbacks are refused.** A root `content.json` with an older `modified` time than the last admitted version is denied.
- **`ADMIN` is unrelated.** A xite with `ADMIN` cannot grant itself EVX, and an EVX grant confers no `ADMIN`. EVX is not a `wrapperPermissionAdd` permission.
- **Management is not available to pages.** Revoking a grant, changing limits, and pausing, resuming or manually running a job are accepted only from the wrapper's own trusted commands or the node operator's local admin interface. A page that sends `evxRevoke` or `evxSetLimits` gets an error. The operator can also disable the `Evx` plugin, which stops all admission.

## Scheduled jobs

Schedules survive restarts and can run while the page is closed. Each Xite has at most 288 scheduled starts per UTC day. Desktop nodes can run two background workers concurrently.

On phones, only one scheduled program runs at a time. The node checks for a live peer exchange for the Xite first. A pending job can wait for connectivity or an OS background opportunity. Android wakes last at most 120 seconds and iOS wakes at most 90 seconds. The OS can end either earlier. Setting **Background sync** to zero leaves approved EVX jobs enabled.

- Occurrences are numbered slots: slot `k` covers `k * seconds` to `(k + 1) * seconds` since the Unix epoch. The scheduler adds a small random delay to each wake.
- An occurrence never runs twice. A manual run and the scheduled run of the same slot share one identity.
- Missed occurrences are never backfilled one by one. With `skip` the next run happens on schedule. With `coalesce` exactly one catch-up run happens.
- Every admission rechecks that the plugin is enabled, the grant is enabled and unexpired, the declaration is still covered, the daily budget has room, and a worker is free.
- A failing job backs off: the first failure waits one minute, each further failure doubles the wait, and the wait is capped at 6 hours. Success resets the count.
- If the node stops while a run that had already started was in progress, the occurrence is closed as `effect_unknown` and the job pauses with `reconcile_required` until it is explicitly resumed. The node does not claim exactly-once execution for file writes.

Design jobs to be idempotent: read the current workspace state, compute, and write a complete new value. Do not rely on a run having happened a particular number of times.

If a manual write was interrupted, a page can ask the wrapper to show a workspace recovery confirmation by sending `evxRecoverWorkspace`. Recovery checks pending files against their previously authorized contents. It runs no program, grants nothing and resumes no job.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| `evxRequest` answers `{error}` and no dialog appears | The root `content.json` needs a well-formed `evx` section, and the node must include EVX. Gateways never show the dialog. |
| The dialog appears but enabling fails | Check the integrity status. The root needs valid publisher approvals and the signed program files must be present and verified. Older delegations may lack EVX authorization. |
| A program is listed as unsupported | Read the reason in the inspection panel: unknown capability, another runtime profile, limits out of range, or an entry that is not in `files` |
| "declared in files_optional; only required files can be bound" | Move the module out of the optional pattern and sign again |
| Status lists `unsupported_host` and runs are refused | The node has no usable worker or confinement, for example a Linux kernel without Landlock ABI 3 |
| Runs end with `resource_limit` or `timeout` | Inspect `effective_limits`. On a phone check fuel, active time and calls alongside elapsed time. Use [idle waits](#limits) when waiting for input. |
| `evx.call` returns `-1` | The output capacity is below 4096 or above 8192 bytes, or a pointer is out of bounds |
| A job never runs and status shows `daily_budget` | The xite used its 288 background runs for the UTC day |
| A job is paused with `reconcile_required` | A previous run's effect is unknown. The operator must resume it after checking the workspace. |

## Further reading

These references describe the node implementation.

- [evx.md](https://github.com/EpixZone/EpixNet/blob/main/docs/evx.md): crates, execution boundary, effect semantics, known limits
- [evx-platforms.md](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-platforms.md): per-platform acceptance status
- [evx-mobile.md](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-mobile.md): mobile consent, scheduling and background sync
- [evx-terminal.md](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-terminal.md) covers session limits, snapshots and network calls.
- [evx-direct-lifecycle.md](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-direct-lifecycle.md): worker lifecycle across host restarts
- [evx-workspace-provenance.md](https://github.com/EpixZone/EpixNet/blob/main/docs/evx-workspace-provenance.md): workspace read provenance and recovery

Related pages in these docs:

- [The wrapper sandbox](sandbox.md)
- [content.json reference](content-json.md)
- [Admin API reference](../api/admin.md)
- [Node architecture](../internals/architecture.md)
