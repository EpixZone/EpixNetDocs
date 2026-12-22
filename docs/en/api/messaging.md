---
description: Reference for the EpixFrame messaging commands. Channel commands for sealed, rate-limited private messages between xID identities, and local profile commands for signed public rooms and encrypted groups without an xID.
---

# Messaging commands

Use **private channels** for an inbox tied to a linked xID on the current Xite. Use **local profiles** for signed public posts and encrypted groups that can work offline. See [Channels and local profiles](../build/messaging.md) for manifest setup and an end-to-end example.

## How these commands behave

### Channel commands

- **Access.** The signed root must declare a supported channel pool. Ask for `PRIVATE_CHANNELS` through [wrapperPermissionAdd](wrapper.md#wrapperpermissionadd). The old `CHANNELS` and `Channels:<app>` permissions no longer give access. Public gateway pages cannot use these commands or receive private events.
- **Scope.** The node chooses the pool from the verified Xite address. An ordinary page can only read and send as the identity selected for this Xite. The legacy `app` field has no effect on routing or authorization. Anonymous reads return empty lists and sends require a [linked identity](identity.md#certxid).
- **Privileged clients.** The canonical Epix Mail client can use its own channel without a prompt and switch accounts. It is optional. Mail, `ADMIN` and trusted operator sessions can select a held identity with `auth_address` or `xid` in the options object. Only `ADMIN` and operator sessions can select another authorized channel with `channel`. Their default channel is Mail.
- **Parameters.** Pass an array to channel commands. Wrap options in an object inside the array. When the operator turns off private channels, ordinary calls fail with `channels are not enabled`.

### Local profile commands

- **`LOCAL_PROFILE` is required.** Request it with `epixFrame.cmd("wrapperPermissionAdd", ["LOCAL_PROFILE"])`. Without it, [`localProfileInfo`](#localprofileinfo) answers with `granted: false` and every other command fails with `LOCAL_PROFILE permission required`.
- **One profile per xite and user.** The keys are derived inside the node from the user's master seed and the xite address. A page never sees them. Changing the selected xID does not change the local profile.
- **Parameters are an object.** Every `localProfile*` command takes an object, `{}` when there is nothing to pass. Any other form fails with `Local profile parameters must be an object`. A request larger than 288 KiB fails with `Local profile request exceeds limit`.
- **Not on gateways, not through `as`.** On a public gateway every command, including `localProfileInfo`, fails with `Local profiles are unavailable on public gateways`. The `as` command refuses them with `Local profiles cannot be accessed through as`.
- **User switch.** If the node's user changes while the page is open, commands fail with `Local profile changed; reopen this xite`.
- **Writes are signed user content.** A command that changes state writes the user's `data/users/<author>/data.json`, signs that directory's `content.json` with the local profile key and publishes it. The xite needs owner-signed user content rules that allow this; see [Prepare the xite](../build/messaging.md#prepare-the-xite). The node runs these commands one at a time.

The examples use `epixFrame`, the shared [EpixFrame](../libraries/epixframe.md) instance. EpixFrame has no convenience methods for these commands, so every example calls `epixFrame.cmd`. Called without a callback, `cmd` returns a Promise that rejects when the result carries an `error` field.

## Channel session and events

### channelSessionInfo

Call `await epixFrame.cmd("channelSessionInfo", [])` on load and after identity changes. The response describes the current channel.

| Field | Meaning |
| --- | --- |
| `channel` | Canonical address of the Xite that owns this pool. |
| `channel_state`, `reason` | `ready`, `downloading`, `absent`, `below_floor` or `no_channel_declared`. Show the reason when the pool is unavailable. |
| `directory_ready` | The xID directory and its user rules are available. Individual names may still need downloading. |
| `retention` | This node's retention choice for the public pool. |
| `identity` | Selected account, or `null` for anonymous browsing. |
| `identities` | Only the selected account for ordinary pages. Privileged clients can enumerate held accounts. |

The `identity` object includes `auth`, `xid`, `enabled`, `setup`, `key_bundle_published` and `unread`. Publication means the device bundle is valid and covered by the signed directory manifest. Check `setup?.state` for `keys`, `pending`, `published`, `failed`, `off` or `hold`.

Use `identity.outbox.pending_messages` for an Outbox badge. The count of sealed records (`outbox.queued` or `identity.outbox_pending`) can include device sync copies and ratchet updates. `outbox` also reports `device_sync`, `parked`, `failed`, `waiting_bundle`, `error` and `next_attempt_ms`.

### The channelEvent event

The wrapper receives events automatically for authorized, active channels. Remove calls to the former `channelSubscribe` command. The event's `channel` names the owning Xite. The node filters events carrying an `auth` address by the page's selected identity.

```js
epixFrame.on("request", (cmd, message) => {
  if (cmd !== "channelEvent") return;
  const event = message.params;
  if (event.channel !== session.channel) return;
  if (event.type === "setup") refreshSession();
  if (event.type === "outbox") refreshOutbox();
  if (["new_message", "sent_copy"].includes(event.type)) refreshThreads();
});
```

A message event includes `conv_id`, `from_xid`, `subject`, `snippet`, `unread` and `pending`. A positive `pending` count indicates a gap in the conversation. Render sender-supplied values with `textContent`.

### channelRlnStatus

`channelRlnStatus` takes `[]` and returns `rln_required` and `retention_weeks`. A pool using rate limit nullifiers also reports `member`, `unit_limit`, `units_used`, `units_remaining`, `epoch` and `resets_in_secs`. Membership belongs to the identity. The node shares its daily allowance for the channel across identities.

## Keys and recipients

### channelKeyLookup

Look up up to 64 distinct xID names in the [xID directory](../start/xid.md#public-key-bundles). Each result covers every verified active device for the normalized name. A lookup can ask directory peers for public files, revealing the requested names to them. Use it after a deliberate recipient selection.

```js
const lookup = await epixFrame.cmd("channelKeyLookup", [["alice", "bob.epix"]]);
const { has_bundle, revoked, devices } = lookup["alice.epix"];
```

`has_bundle` means at least one verified device is available for the name. A negative result can indicate missing files, expired keys or an unconfirmed binding. Check `revoked` separately. Trusted operator sessions also get `signing_fingerprints` keyed by device auth address and `unconfirmed_device`.

### channelContacts

`channelContacts` takes `[]` and returns a sorted, deduplicated list of `{xid}` objects built from the 500 most recent unarchived threads in this channel.

### channelVerifySender

Only the trusted operator session can approve a pending sender lookup with `[{sender: "alice.epix", channel, auth_address}]`. The node retries verification for that identity and channel. Success returns `{ok: true}`. A failed check leaves the message pending. Users can do this in [Config](../start/xid.md#public-key-bundles).

## Sending

### channelSend

Pass `[recipients, subject, body]`. For a reply add the conversation ID as the fourth argument, either as a string or as `{conv_id}`. Include the intended recipients on every send.

```js
const sent = await epixFrame.cmd("channelSend", [
  ["alice.epix"], "Meeting", "Can we start at noon?"
]);
const { conv_id, msg_id, delivery, waiting } = sent;
```

The result includes `ok`, `conv_id`, local `msg_id`, the number of recipient names in `recipients`, the number of sealed records in `envelopes`, and two delivery fields.

- `delivery` is `published` when a peer has confirmed storage, `queued` when the node still has records to deliver or `waiting` when nothing could be sealed yet. There is no read receipt.
- `waiting` lists names still waiting for usable keys. A send can reach some names and wait for others. The node retries automatically. Repeating `channelSend` creates a separate message.

A missing, revoked or unconfirmed device binding can reject the entire send before the node accepts a message. An expired generation on an otherwise verified device can instead put that name in `waiting`. The encrypted message must fit the pool’s largest bucket. Admission work can take time. Disable duplicate submission until the command returns.

### channelSendAgain

Pass `[msg_id]` to retry an existing outgoing message for the names it failed to reach. Returns `{ok, msg_id, envelopes, waiting}`. Use this for a user-initiated retry of failed recipients.

### channelWaitingCancel

Pass `[msg_id]` to stop waiting for unavailable keys. Returns `{ok, msg_id, unsent}`. This cannot recall previously sealed messages.

## Reading

### channelThreads

`channelThreads` takes `[{folder, offset, limit}]`. Choose `all` for unarchived threads (default), `starred` for starred unarchived threads or `archived`. Pagination starts at offset 0 with 50 rows.

**Returns:** `{"threads": [...]}`, empty without an identity. Each thread row:

| Field | Type | Meaning |
| --- | --- | --- |
| `thread_id` | number | Row id in the private index. |
| `conv_id` | string | The conversation id. Pass it to the other commands. |
| `peer_xid` | string or null | The other participant. |
| `members` | string | Every participant, as a JSON-encoded array in a string. Parse it with `JSON.parse`. |
| `subject`, `snippet` | string | Subject and a short excerpt of the latest message. |
| `last_ms` | number | Time of the latest message, in milliseconds since the Unix epoch. |
| `msg_count` | number | Number of messages. |
| `unread` | number | Greater than `0` when the conversation has unread messages. |
| `starred`, `archived` | number | `1` or `0`. |

```js
var result = await epixFrame.cmd("channelThreads", [{ folder: "all", limit: 50 }]);
result.threads.forEach(function (thread) {
  var members = JSON.parse(thread.members || "[]");
  renderThread(thread.conv_id, thread.subject, members, thread.unread > 0);
});
```

### channelSent

`channelSent` takes `[{offset, limit}]` (defaults 0 and 50) and returns `{messages}` with the identity's outgoing messages, newest first. Rows include `msg_id`, `conv_id`, `subject`, `body`, `sent_ms`, `members` and `peer_xid`. Check `queued`, `waiting` and `unsent` for pending and failed recipients.

### channelOutbox

`channelOutbox` takes `[{offset, limit}]` (defaults 0 and 50, maximum 100 rows) and returns `{messages}` in the same format as `channelSent`. Each pending message appears once, even if some records are queued and others still need keys. Messages with only failed recipients remain in Sent.

### channelConversation

Pass `[{conv_id}]` or `[conv_id]` to read this identity's messages in one conversation. An unknown conversation gives an empty list.

**Returns:** `{"messages": [...]}`. Each message row:

| Field | Type | Meaning |
| --- | --- | --- |
| `msg_id` | number | Row id in the private index. |
| `dir` | string | `"in"` for a received message, `"out"` for one this identity sent. |
| `sender_xid` | string | Who sent it. |
| `subject`, `body` | string | The decrypted subject and text. |
| `sent_ms`, `received_ms` | number | When it was sent and when this node indexed it, in milliseconds. |
| `read` | number | `1` or `0`. |

```js
var result = await epixFrame.cmd("channelConversation", [{ conv_id: convId }]);
result.messages.forEach(function (m) {
  var item = document.createElement("li");
  item.textContent = m.sender_xid + ": " + m.body;
  list.appendChild(item);
});
```

Outgoing messages can also carry `queued`, `waiting` and `unsent`.

### channelSearch

Pass `[query, limit]` to search this identity's private index in the current channel. The limit defaults to 100. The default search uses SQLite FTS5 syntax. With encrypted channel storage, the node scans for a case-insensitive substring. The response contains `results` with `msg_id`, `conv_id`, `dir`, `sender_xid`, `subject`, `sent_ms` and `snippet`. Render snippets as untrusted text.

## Conversation state

These commands change only the local private index and return `{ok: true}`.

### channelMarkRead

Pass `[conv_id, true]` to mark a conversation read or `[conv_id, false]` for unread. The default is `true`.

### channelSetConvState

Pass `[conv_id, {starred: true, archived: false}]`. Omit a field to leave it unchanged.

### channelDeleteLocal

Pass `[conv_id]` to remove a conversation locally. Other devices and peers can retain copies.

## Identity setup

Unless noted otherwise, these commands are available to the canonical Mail client, Xites with `ADMIN` and trusted operator sessions. A `PRIVATE_CHANNELS` grant alone never permits this. Use `[{auth_address}]` or `[{xid}]` to name a held identity unless a different form is shown. An ordinary client should read `channelSessionInfo` and let users manage setup in Config.

### channelIdentityStatus

Returns the Config status object for the selected identity, or `null` when anonymous.

### channelIdentitySetup

Queues a setup attempt and returns the setup object. The node already prepares linked identities automatically when private channels are enabled.

### channelKeyBundlePublish

Compatibility command that queues setup and returns `{ok, xid, auth, setup}`. Use `channelIdentitySetup` for new integrations.

### channelIdentitySetEnabled

Requires `ADMIN` or a trusted operator session, even for Epix Mail.

Pass `[auth_address, enabled]` with a boolean. Turning off channels for an identity stops indexing, badges and future publication. Existing directory files can persist. Returns the setup object.

### channelIdentityUseThisComputer

If setup is on hold after restoring the same identity on two computers, publish a new key generation from this computer. The other computer can then detect the conflict and stop publishing. Returns the setup object.

### channelIdentityRetire

Resolve a hold in favor of the other computer. This computer stops publishing for the identity and can still read with keys it holds. Returns the setup object.

### channelSetRetention

Pass `["6m"]` or `[{retention: "6m", channel}]`. Choices are `forever`, `10y`, `5y`, `1y`, `6m`, `3m` and `1m`. The node can immediately delete older weeks from its public pool. This leaves private inbox history intact. Returns `{ok, retention, weeks}`.

## Migrating older clients { #legacy-mail-import }

- <span id="channelmigratelegacy"></span>**`channelMigrateLegacy`** — Remove this call. The current node handles migration of the former shared channel database. The commands below report conversations it could not assign.
- <span id="channelsubscribe"></span>**`channelSubscribe`** — Remove this call. Listen for [channelEvent](#the-channelevent-event) on the existing wrapper connection after authorization.

## Legacy conversation storage

After migration from the shared channel database, conversations for other apps can remain in `private/channels/unclaimed.db`. No page can open those messages. The following commands require `ADMIN` or a trusted operator session.

### channelUnclaimed

Pass `[]` to get `{apps}`. Each row lists the old `app` tag and the counts of `threads` and `messages`.

### channelUnclaimedDelete

Pass `[]` to permanently delete **all** set-aside conversations. The result's `deleted` field indicates whether there was anything to delete.

## Local profile state

### localProfileInfo

Reports whether local profiles can be used on this xite, whether the xite holds `LOCAL_PROFILE`, the user's own profile and the node's limits. It is the only local profile command that answers before the permission is granted, so call it first.

The command reports availability, grant state and limits without permission. Access to the profile and xID selection requires `LOCAL_PROFILE`.

No parameters. Pass `{}`.

**Returns:**

| Field | Type | Meaning |
| --- | --- | --- |
| `available` | boolean | `true`. |
| `granted` | boolean | Whether the xite holds `LOCAL_PROFILE`. |
| `profile` | object or null | The user's own [profile view](#localprofilecreate), or `null` before the profile exists and always without the grant. |
| `can_link_xid` | boolean | Whether an xID identity is selected for this xite, so [`localProfileLinkXid`](#localprofilelinkxid) can work. `false` without the grant. |
| `limits` | object | The node's limits, listed below. |

| `limits` field | Value | Meaning |
| --- | --- | --- |
| `group_members` | `8` | Members per private group, including the creator. |
| `text_bytes` | `4096` | Longest message text, in UTF-8 bytes. |
| `document_bytes` | `524288` | Largest `data.json` per user (512 KiB). |
| `public_history` | `128` | Public messages kept per user. |
| `private_history` | `32` | Private records kept per user. |
| `list_documents` | `64` | User documents accepted per list. |
| `list_attempts` | `128` | User documents attempted per list. |
| `list_bytes` | `8388608` | Bytes read per list (8 MiB). |
| `record_checks` | `512` | Message records checked per list. |
| `decrypt_attempts` | `256` | Decryption attempts per list. |

```js
async function loadLocalProfile() {
  var info = await epixFrame.cmd("localProfileInfo", {});
  if (info === null) {
    // An unknown command answers null: this node predates local profiles.
    showStatus("Update EpixNet to use this xite.");
    return null;
  }
  return info; // info.granted tells you whether to show the "Create profile" flow
}
```

Read the limits from this result instead of hard-coding them. On a public gateway the command fails with `Local profiles are unavailable on public gateways`.

### localProfileCreate

Creates the user's local profile for this xite, or changes its display name. The node signs the profile, saves it in the user's `data.json` and publishes it.

**Permission:** `LOCAL_PROFILE`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `display_name` | string | yes | The name to show. At most 80 bytes, not only whitespace, and no control characters other than newline and tab. |

**Returns:** `{"record": profile view, "publish": publish result}`.

The profile view:

| Field | Type | Meaning |
| --- | --- | --- |
| `author` | string | The profile's `epix1` signing address. It is also the user directory name: `data/users/<author>/`. |
| `display_name` | string | The display name. |
| `protocol` | string | New profiles use `epix-local-profile/2`. |
| `encryption_key` | string | Base64 X-Wing public key for a version 2 profile. |
| `own` | boolean | Whether this is the current user's profile. |
| `signed_profile` | object | The signed profile record. Treat it as opaque and pass it back unchanged to [`localProfileGroupCreate`](#localprofilegroupcreate). |
| `xid` | object or null | `null` without a link. Otherwise `{"name": string, "status": string}`; see [`localProfileLinkXid`](#localprofilelinkxid). |

The publish result, shared by every command that changes state:

| Field | Type | Meaning |
| --- | --- | --- |
| `status` | string | `"accepted_by_peers"` when at least one peer accepted the signed update, `"local_only"` when it is saved on this node only. |
| `peers` | number | How many peers accepted it. |
| `error` | string | Present when publishing failed: `Peer publication failed; the signed update is saved locally`. |

```js
var result = await epixFrame.cmd("localProfileCreate", { display_name: "Alice" });
console.log(result.record.author, result.publish.status);
```

Notes:

- Renaming keeps the profile's creation time and its xID link.
- Peer acceptance does not mean anyone has read anything, and the node does not keep a delivery queue for these updates: the update reaches other nodes through normal xite synchronization.
- Errors: `Missing display_name`, `Invalid text length or characters`, and `Signed profile update failed; reload and check this xite's user-content rules` when the signed write is refused, most often because the xite's user content rules do not allow it.

## Local profile messages and groups

### localProfilePublicPost

Publishes a signed public message in a room. Anyone who has the xite can read it.

**Permission:** `LOCAL_PROFILE`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `room` | string | yes | The room name, at most 80 bytes. Rooms are a convention of your xite; the node accepts any name that passes the text rules. |
| `text` | string | yes | The message, at most 4096 UTF-8 bytes. |

Both values must not be only whitespace and may contain no control characters other than newline and tab.

**Returns:** `{"record": public message view, "publish": publish result}`. The public message view has `kind` (`"public"`), `id`, `author`, `display_name`, `room`, `text`, `sent_at` (Unix seconds) and `own`.

```js
var text = input.value;
if (new TextEncoder().encode(text).length > info.limits.text_bytes) {
  throw new Error("Message is too long.");
}
var result = await epixFrame.cmd("localProfilePublicPost", { room: "lobby", text: text });
```

Notes:

- The node keeps the newest 128 public messages per user and removes older ones, and it also drops the oldest records when the document would exceed 512 KiB.
- Errors: `Create a local profile first`, `Missing room`, `Missing text`, `Invalid text length or characters`, and the signed write error described under [`localProfileCreate`](#localprofilecreate).

### localProfileGroupCreate

New groups require [version 2 profiles](../build/messaging.md#how-local-profiles-work) for every member. Pass the complete signed profiles with their encryption and signing keys intact.

Creates a private group from profiles that have reached this node, and stores an encrypted invitation that every member can open. Members see the group when they next list.

**Permission:** `LOCAL_PROFILE`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `title` | string | yes | The group title, at most 120 bytes. |
| `profiles` | array | yes | The other members, as the `signed_profile` objects from [`localProfileList`](#localprofilelist). Your own profile is added if it is missing. An empty array makes a group of one. |

**Returns:** `{"record": private message view, "publish": publish result}`. The record is the invitation, with `kind` `"invitation"` and an empty `text`. Its `group_id` identifies the new group.

The private message view:

| Field | Type | Meaning |
| --- | --- | --- |
| `group_id` | string | The group id, 64 hexadecimal characters. |
| `title` | string | The group title. |
| `members` | array | The members, as profile views. |
| `own_member` | boolean | `true`. |
| `kind` | string | `"invitation"` or `"message"`. |
| `id` | string | The record id, 64 hexadecimal characters. |
| `author`, `display_name` | string | The sender. |
| `sent_at` | number | Unix seconds. |
| `text` | string | The message. Empty for an invitation. |
| `own` | boolean | Whether the current user sent it. |

```js
var chosen = data.profiles
  .filter(function (p) { return selectedAuthors.indexOf(p.author) !== -1; })
  .map(function (p) { return p.signed_profile; });
var result = await epixFrame.cmd("localProfileGroupCreate", { title: "Weekend trip", profiles: chosen });
var groupId = result.record.group_id;
```

Notes:

- A group has 1 to 8 members, including you. Every member profile must be a valid profile of this xite and appear only once.
- Membership is fixed. To add or remove someone, create a new group.
- Errors: `Create a local profile first`, `Missing group profiles`, `Missing title`, `Invalid group size`, `Group members must be unique and sorted` (a profile appears twice), `Invalid text length or characters`.

### localProfileSeal

Encrypts a message for every member of a group, including you for your own history, and publishes it.

**Permission:** `LOCAL_PROFILE`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `group_id` | string | yes | A group the user belongs to, from `localProfileList().groups`. |
| `text` | string | yes | The message, at most 4096 UTF-8 bytes. |

**Returns:** `{"record": private message view, "publish": publish result}`, with `kind` `"message"`.

```js
var result = await epixFrame.cmd("localProfileSeal", { group_id: groupId, text: "See you at nine." });
```

Notes:

- The node knows a group only from records it could decrypt during the current read. If it is not found, the error is `Unknown private group`; list again and retry.
- The node keeps the newest 32 private records per user, invitations included.
- Other errors: `Create a local profile first`, `Missing group_id`, `Missing text`, `Invalid text length or characters`, `Private message exceeds the bounded format`.

## Reading and verifying local profile records

### localProfileList

Returns everything the node can verify for this xite: profiles, public messages, the private messages the user can decrypt, and the user's groups.

**Permission:** `LOCAL_PROFILE`.

No parameters. Pass `{}`.

**Returns:**

| Field | Type | Meaning |
| --- | --- | --- |
| `profiles` | array | Profile views, the user's own first when it exists. |
| `public_messages` | array | Public message views, oldest first. |
| `private_messages` | array | Private message views the user can open, oldest first. |
| `groups` | array | `{group_id, title, members, own_member}` for each group seen in those messages, sorted by `group_id`. |
| `truncated` | boolean | `true` when a read limit stopped the list early, so some records are not shown. |
| `rejected` | number | Documents or records that failed verification and were ignored. |

```js
async function refresh() {
  var info = await epixFrame.cmd("localProfileInfo", {});
  if (!info || !info.granted) return;
  var data = await epixFrame.cmd("localProfileList", {});
  render(info, data);
  if (data.truncated) showStatus("Some older messages or profiles are not shown.");
}

epixFrame.on("openWebsocket", refresh);
epixFrame.on("request", function (cmd) {
  if (cmd === "setSiteInfo") refresh();
});
```

Notes:

- **There is no dedicated event.** Other users' updates arrive as ordinary signed files, announced by `setSiteInfo` events (see [Events pushed to the page](xite.md#events-pushed-to-the-page)). The node does not send that event to the connection whose command made the change, so use the result of your own command or list again after it.
- Only files covered by verified, signed manifests count. Unsigned files, changed files and invalid signatures are counted in `rejected` and never shown.
- The node reads at most 128 user documents, accepts at most 64, reads at most 8 MiB, checks at most 512 messages and attempts at most 256 decryptions per call. When a limit is reached, `truncated` is `true`.
- xID link status is looked up for at most four linked profiles per call. The others report `status: "unknown"`.

### localProfileOpen

Verifies and decrypts one private envelope for the current user. Use it for an envelope your page read itself, for example from a user's `data.json` with `fileGet`.

**Permission:** `LOCAL_PROFILE`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `envelope` | object | yes | A private record, as stored in a user's `private_messages`. |

**Returns:** the private message view described under [`localProfileGroupCreate`](#localprofilegroupcreate).

```js
var raw = await epixFrame.fileGet("data/users/" + author + "/data.json", { required: false });
var doc = raw ? JSON.parse(raw) : { private_messages: [] };
for (var i = 0; i < doc.private_messages.length; i++) {
  try {
    var message = await epixFrame.cmd("localProfileOpen", { envelope: doc.private_messages[i] });
    console.log(message.title, message.text);
  } catch (result) {
    // "Not a recipient" for envelopes addressed to other people.
  }
}
```

Errors include `Not a recipient` (no content key could be opened by this user), `Not a private envelope`, `Invalid local profile signature`, `Invalid local profile scope or size` (a record of another xite or over 288 KiB), `Invalid recipient count` and `Not a group member`.

### localProfileVerify

Verifies one signed record and returns its view: a profile, a public message, or a private envelope, which it also decrypts.

**Permission:** `LOCAL_PROFILE`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `record` | object | yes | A record whose `kind` is `"profile"`, `"public"` or `"private"`. |

**Returns:** the profile view (see [`localProfileCreate`](#localprofilecreate)), the public message view (see [`localProfilePublicPost`](#localprofilepublicpost)) or the private message view (see [`localProfileGroupCreate`](#localprofilegroupcreate)).

```js
try {
  var view = await epixFrame.cmd("localProfileVerify", { record: doc.public_messages[0] });
  console.log(view.display_name + " in " + view.room + ": " + view.text);
} catch (result) {
  console.log("Rejected:", result.error);
}
```

A record of any other kind fails with `Unsupported local profile record`. Verification errors are the same as for [`localProfileOpen`](#localprofileopen).

### localProfileLinkXid

Links the local profile to the xID identity selected for this xite, so other users can see a name next to the profile. The node signs the link with the selected identity’s secp256k1 key and the profile’s ML-DSA-65 key. It embeds the link in the profile and publishes it. Existing version 1 links must be renewed before the profile can be upgraded.

**Permission:** `LOCAL_PROFILE`.

No parameters. Pass `{}`.

**Returns:** `{"record": profile view, "publish": publish result}`. The profile view's `xid` is `{"name": string, "status": string}`.

| `status` | Meaning |
| --- | --- |
| `"verified"` | The chain lookup lists the linking address as an active identity of the name. |
| `"stale"` | The same, but from a cached lookup. |
| `"revoked"` | The linking address is revoked or no longer active for the name. |
| `"unknown"` | No answer within 800 milliseconds, or the address is not listed. |

```js
var info = await epixFrame.cmd("localProfileInfo", {});
if (info.can_link_xid) {
  var result = await epixFrame.cmd("localProfileLinkXid", {});
  if (result.record.xid.status === "verified") showBadge(result.record.xid.name);
}
```

Notes:

- The user must have an xID identity selected for the xite; otherwise the error is `Select a linked xID first`. The user selects one in the node's account picker, which a page opens with `certXid`.
- A signed link is not proof of current name ownership. Show a verified label only for `"verified"`, and never treat a display name as proof of an xID.
- An offline or unresolved link never blocks local profile messaging.
- Other errors: `Create a local profile first`, and the signed write error described under [`localProfileCreate`](#localprofilecreate).

## Related pages

- [Channels and local profiles](../build/messaging.md) covers channel setup, privacy and an Epix Mesh Chat example.
- [API overview](index.md): how commands travel, errors, pushed events and the full command index.
- [Wrapper commands](wrapper.md): `wrapperPermissionAdd`, which asks for `PRIVATE_CHANNELS` or `LOCAL_PROFILE`.
- [Xite and server commands](xite.md): `channelJoin`, `siteInfo` and the `setSiteInfo` event.
- [The wrapper sandbox](../build/sandbox.md): the permission model.
- [Channel cryptography](../internals/channels-crypto.md): how channel messages are sealed.
- [Privacy and routing](../start/privacy.md): what peers and observers can still see.
