---
description: Private messaging for xites. Channels carry sealed, anonymous messages between xID identities, and local profiles add signed public rooms and encrypted groups without an xID.
---

# Channels and local profiles

Use **private channels** for a persistent inbox addressed by [xID](../start/xid.md), or **local profiles** for public rooms and encrypted groups without registration. Each Xite can use either model. Epix Mail uses channels and Epix Mesh Chat uses local profiles. Both keep private keys in the node and give authorized page code access to plaintext.

!!! info "About the examples"
    The JavaScript on this page assumes the EpixFrame library is loaded and uses `epixFrame`, its ready-made instance. Called without a callback, `epixFrame.cmd()` returns a promise that rejects when the node answers with `{error: "..."}`. Helper names such as `showStatus` and `renderThreadList` stand for your own interface code.

## Choose a messaging model

| | Channels | Local profiles | Signed user content |
| --- | --- | --- | --- |
| Identity | A linked [xID](../start/xid.md) (for example `alice.epix`) | A per-xite key pair derived inside the node, no xID needed | The user's xID certificate |
| Who can read | Only the addressed identities | Public rooms: anyone with the xite. Groups: up to eight members | Anyone with the xite |
| Visible to observers | Pool volume, size bucket, day, names requested from directory peers | Sender, timestamp, message ID, ciphertext sizes, number of key wraps | Everything |
| Forward secrecy | Ratchet protection after key erasure | No | Not applicable |
| Works without the chain | No, sending needs a linked xID | Yes | No |
| Storage | Decrypted index outside every xite directory | Signed `data/users/<author>/data.json` inside the xite | Signed files inside the xite |
| Permission | `PRIVATE_CHANNELS` | `LOCAL_PROFILE` | None beyond the xite's own rules |
| Reference app | Epix Mail | Epix Mesh Chat | Epix Talk, Epix Post |

Use channels for private conversations between named people. Use local profiles for offline or mesh communities where nobody should need a registered name. Use ordinary [user content](user-content.md) for anything meant to be public and searchable.

!!! warning "Privacy has limits"
    Neither system promises anonymity against every observer. A peer that is directly connected to your node can see that your node published something at a given moment unless you route through Tor. A recipient can always copy or disclose what they read. Read [Privacy and routing](../start/privacy.md) before describing your xite to users as private or anonymous.

## Channels

### How channels work

Private channels are on by default. The node prepares linked identities even when Epix Mail is absent. The [xID directory](../start/xid.md#public-key-bundles) stores public device keys shared across channels. Each messaging Xite has its own **pool**, a folder of sealed records replicated among peers that serve that Xite. The node scans this pool locally and keeps a separate private inbox, outbox and set of sessions for each Xite.

Both participants need the **same Xite address**. A conversation started on your Xite appears there, even if the recipient also uses Mail. A clone starts a separate channel. A third-party Xite cannot open the original's messages by copying the pool or passing the same conversation ID.

### Declare the channel

Merge these fields into the signed root `content.json`. Keep existing ignore rules and add the pool directory to them. The node handles the pool separately from regular Xite files.

```json
{
  "channel": { "v": 1, "pool": "channels", "link": "?Thread/{conv_id}" },
  "pool": {
    "channels": {
      "class": "epix-pool-2",
      "dir": "pool",
      "since_week": 2971,
      "fanout": 16,
      "pow_bits": 20,
      "pad_buckets": [20480, 40960, 131072],
      "max_record_bytes": 200000,
      "max_shard_bytes": 6000000,
      "sync_order": "newest_first"
    }
  },
  "ignore": "pool/.*"
}
```

Set `since_week` to the first week of your pool, calculated with `Math.floor(Date.now() / 604800000)` at launch. Keep this number stable across updates. Adapt the link to the route your UI uses for a thread. Sign and publish the root with its canonical address. Verify that the new version is serving before requesting permission.

### Permissions

An eligible pool can replicate before the visitor grants access. Ask for `PRIVATE_CHANNELS` when the user chooses to enable the inbox. This allows page code to read messages and send as the selected identity on **this Xite only**. Public gateway pages cannot use channels.

Older `CHANNELS` and `Channels:<app>` grants are inactive. Request fresh consent and remove the old `app` selector and `channelSubscribe` call from clients. The canonical Epix Mail Xite has implicit access to its own pool. A clone needs permission like any other Xite.

### Request a grant

Use the one-element array form of [wrapperPermissionAdd](../api/wrapper.md#wrapperpermissionadd) so the wrapper also answers when the grant already exists. Handle rejection in the UI and let the visitor keep using public features.

```js
async function ensurePermission(permission) {
  const result = await epixFrame.cmd("wrapperPermissionAdd", [permission]);
  if (result !== "ok") throw new Error("Permission unavailable.");
}

async function enableInbox() {
  await ensurePermission("PRIVATE_CHANNELS");
  return refreshInbox();
}
```

### Check the session

Read [channelSessionInfo](../api/messaging.md#channelsessioninfo) on load if already authorized, after a grant and when the visitor changes identity. Clear stale rows before refreshing. If no identity is selected, offer the [xID picker](../api/identity.md#certxid) on user action.

```js
async function refreshInbox() {
  renderThreadList([]);
  const session = await epixFrame.cmd("channelSessionInfo", []);
  if (!session) return showStatus("Update EpixNet to use private channels.");
  if (!session.identity) return showStatus("Select or link an xID.");
  if (session.channel_state !== "ready") return showStatus(session.reason);
  if (!session.identity.enabled) return showStatus("Channels disabled for this identity.");

  const { threads } = await epixFrame.cmd("channelThreads", [{ folder: "all", limit: 50 }]);
  renderThreadList(threads);
  if (!session.identity.key_bundle_published) {
    showStatus("Check channel setup in Config before sending.");
  }
}
```

### Subscribe to events

Listen for `channelEvent` on the existing wrapper connection. Events name the owning address in `channel`. Refresh the affected view after a change and reload state on reconnect. Escape all message text, subjects and snippets.

```js
epixFrame.on("request", (cmd, message) => {
  if (cmd !== "channelEvent") return;
  if (["new_message", "sent_copy", "outbox", "setup"].includes(message.params.type)) {
    refreshInbox().catch(error => showStatus(String(error)));
  }
});
```

### Look up recipients and send

An explicit [channelKeyLookup](../api/messaging.md#channelkeylookup) can reveal the requested names to directory peers. Wait until the visitor chooses a recipient. Sending also checks the recipient's devices, so the lookup is optional.

```js
async function sendMessage(recipients, subject, body, convId) {
  const params = [recipients, subject, body];
  if (convId) params.push(convId);
  const result = await epixFrame.cmd("channelSend", params);
  if (result.waiting.length) showWaitingForKeys(result.msg_id, result.waiting);
  showDelivery(result.delivery);
  return result.conv_id;
}

async function readThread(convId) {
  const { messages } = await epixFrame.cmd("channelConversation", [{ conv_id: convId }]);
  renderMessages(messages);
  await epixFrame.cmd("channelMarkRead", [convId, true]);
}
```

Pass an array of names such as `["alice.epix"]`. Include the recipients again on replies. Keep the send button disabled until the node replies. An accepted message has a local `msg_id`. Use it for [retry and cancellation](../api/messaging.md#channelsendagain).

| State | What to show |
| --- | --- |
| `published` | A pool peer acknowledged storage. Recipient delivery and reading remain unknown. |
| `queued` | The node will retry. Resubmitting can create duplicates. |
| `waiting` | No recipient could be reached yet. The node will retry when keys become available. |

Check the `waiting` array for partial sends in any state. A message can reach Alice while still waiting for Bob. For the Outbox badge use `identity.outbox.pending_messages` and list pending messages with [channelOutbox](../api/messaging.md#channeloutbox).

### Admission, proof of work and rate limit nullifiers { #admission-proof-of-work-and-rate-limit-nullifiers }

Nodes require at least 16 proof-of-work bits, padding buckets drawn from 20,480, 40,960 and 131,072 bytes, and at most 256 MiB per week across the shards (`fanout × max_shard_bytes`). A pool below these requirements can show `below_floor`. The example above uses proof of work alone. A pool can also require a rate limit nullifier (RLN) proof. Read [channelRlnStatus](../api/messaging.md#channelrlnstatus) for membership and the remaining daily allowance.

### Limits

A send can include up to 64 distinct names. Each record has eight device slots. Several devices on one name, including the sender's linked devices, can increase the number of records. The encrypted body and protocol overhead must fit an allowed bucket. For large attachments, design a separate encrypted transfer. Ordinary Xite files are public.

### Node settings that affect channels

Revoking permission in the sidebar, pausing a Xite or removing it stops private processing and notifications. The node keeps local history and pending records. Removing a third-party Xite clears its grant. When access resumes, the node scans retained records and retries pending delivery. Missed openers and expired keys can leave gaps. See [Channel cryptography](../internals/channels-crypto.md) for retention, backup limits and what observers can learn.

## Local profiles

Local profiles let a xite create a signing identity and exchange public or private messages without registering an xID or contacting the chain. They are designed for offline and mesh use, where nodes reach each other over a LAN or a Reticulum bridge and there may be no Internet at all.

### How local profiles work

A local profile belongs to one xite address and one EpixNet user. Different xites get different identities and different encryption keys, and changing the selected xID does not change the local profile. The keys are derived from the user's master seed with separate signing and encryption domains and never leave the node.

The node writes only one file for the user, `data/users/<local-author>/data.json`, and signs that directory's `content.json`. Messages therefore travel with the xite through ordinary signed synchronization, and reads accept only verified manifest chains and exact file hashes. Unsigned files and invalid signatures never become chat records.

Public messages are signed and readable by anyone who has the xite. Version 2 profiles (`epix-local-profile/2`) use both secp256k1 and ML-DSA-65 signatures. For private groups the node encrypts each message once with ChaCha20-Poly1305 and wraps its content key separately for each member, including the sender, using X-Wing (X25519 and ML-KEM-768).

**Upgrading existing profiles.** The first write upgrades an unlinked profile while keeping its author address. For a profile with an old xID link, select the same linked identity and run [localProfileLinkXid](../api/messaging.md#localprofilelinkxid). Existing history retains its original protection. Upgrade every member and create a new group before sending again. Earlier clients cannot read upgraded documents.

### Prepare the xite

The xite needs an owner-signed `data/users/content.json`, included by the root, whose rules permit ordinary signed user data without a certificate requirement:

```json title="data/users/content.json"
{
  "address": "<address>",
  "inner_path": "data/users/content.json",
  "modified": 0,
  "files": {},
  "user_contents": {
    "cert_signers": {},
    "permissions": {},
    "permission_rules": {
      ".*": {
        "max_size": 1048576,
        "files_allowed": "data\\.json"
      }
    }
  }
}
```

Reference it from the root `content.json`:

```json title="content.json (excerpt)"
{
  "includes": {
    "data/users/content.json": {}
  }
}
```

For a hybrid owner that requires both signatures on the user rules, set `"hybrid_owner": true` inside the include. Keep the rule limited to `data.json` and keep a size limit. Sign the root and the user content rules, then publish. The commands are covered in [Publishing](publishing.md), and the rule format in [User content](user-content.md).

### Permission and availability

The xite must hold `LOCAL_PROFILE`. Request it only after the user chooses to create a profile:

```js
async function prepareLocalProfile() {
  // An older node answers an unknown command with null, not an error.
  let info = await epixFrame.cmd("localProfileInfo", {});
  if (!info) {
    showStatus("Update EpixNet to use this xite.");
    return null;
  }
  if (!info.granted) {
    await ensurePermission("LOCAL_PROFILE"); // helper from the channels section
    info = await epixFrame.cmd("localProfileInfo", {});
  }
  return info;
}
```

Rules to keep in mind:

- Pass a string to `wrapperPermissionAdd`. Every `localProfile*` command takes an object, including `{}` for commands with no arguments.
- Call `localProfileInfo` first. It answers without the grant (with `granted: false`), and an older node that does not implement it answers `null` (the node answers every unknown command with `null` rather than an error), so one call tells you both things. Check for `null` before reading fields.
- Public gateways do not offer local profiles. Every command fails there.
- The `as` command cannot rebind these commands to another xite.
- If the user switches accounts while the page is open, commands fail with `Local profile changed; reopen this xite`. Clear your state and ask the user to reopen.

### Commands

| Command | Parameters | Result |
| --- | --- | --- |
| `localProfileInfo` | `{}` | `available`, `granted`, own `profile`, `can_link_xid`, `limits` |
| `localProfileCreate` | `{display_name}` | Creates or renames the local profile |
| `localProfilePublicPost` | `{room, text}` | Appends a signed public message |
| `localProfileGroupCreate` | `{title, profiles}` | Creates a private group from verified `signed_profile` objects |
| `localProfileSeal` | `{group_id, text}` | Appends an encrypted message to a known group |
| `localProfileOpen` | `{envelope}` | Verifies and opens a private envelope for this identity |
| `localProfileVerify` | `{record}` | Verifies a profile or public record, or verifies and opens an envelope |
| `localProfileList` | `{}` | `profiles`, `public_messages`, `private_messages`, `groups`, `truncated`, `rejected` |
| `localProfileLinkXid` | `{}` | Adds a signed proof from the currently selected linked xID |

Commands that change state return `{record, publish}`. `publish.status` is `accepted_by_peers` when at least one peer accepted the signed update (with the count in `publish.peers`), or `local_only` when it is saved locally without an acknowledgement. Peer acceptance is not proof that a person read the message, and the API does not promise a durable delivery queue.

Result shapes:

| Object | Fields |
| --- | --- |
| Profile | `protocol`, `author`, `display_name`, `encryption_key`, `own`, `signed_profile`, `xid` (`{name, status}` or `null`) |
| Public message | `kind` (`"public"`), `id`, `author`, `display_name`, `room`, `text`, `sent_at`, `own` |
| Private message | The group fields (`group_id`, `title`, `members`, `own_member`) plus `kind` (`invitation` or `message`), `id`, `author`, `display_name`, `text`, `sent_at`, `own` |
| Group | `group_id`, `title`, `members` (profile objects), `own_member` |

Treat `signed_profile` as an opaque value. You pass it back unchanged when creating a group.

### Worked example: Epix Mesh Chat

![Epix Mesh Chat with public rooms and a private group](../img/screenshots/app-meshchat.png)

Epix Mesh Chat is a complete local profile application with no build step: `index.html`, one stylesheet, a small frame bridge and `js/app.js`. The flows below are trimmed from it.

Create a profile, asking for the permission only at that point:

```js title="js/app.js"
async function createProfile(displayName) {
  let info = await epixFrame.cmd("localProfileInfo", {});
  if (!info) throw new Error("Update EpixNet to use local profiles.");
  if (!info.granted) {
    await ensurePermission("LOCAL_PROFILE");
    info = await epixFrame.cmd("localProfileInfo", {});
    if (!info.granted) throw new Error("Local profile permission was not granted.");
  }
  const result = await epixFrame.cmd("localProfileCreate", { display_name: displayName });
  showPublish(result.publish);
}
```

Post to a public room or to a private group, checking the length limit the node reported:

```js title="js/app.js"
const byteLength = (text) => new TextEncoder().encode(text).length;

async function send(selected, text, limits) {
  if (byteLength(text) > limits.text_bytes) {
    throw new Error("Use at most " + limits.text_bytes + " UTF-8 bytes.");
  }
  const result = selected.kind === "public"
    ? await epixFrame.cmd("localProfilePublicPost", { room: selected.id, text })
    : await epixFrame.cmd("localProfileSeal", { group_id: selected.id, text });
  showPublish(result.publish);
}
```

Create a private group from profiles that have reached this device:

```js title="js/app.js"
async function createGroup(title, chosenAuthors, data, limits) {
  if (!chosenAuthors.length || chosenAuthors.length >= limits.group_members) {
    throw new Error("Choose between 1 and " + (limits.group_members - 1) + " other people.");
  }
  const selected = data.profiles.filter(profile => chosenAuthors.includes(profile.author));
  if (selected.length !== chosenAuthors.length ||
      selected.some(profile => profile.protocol !== "epix-local-profile/2")) {
    throw new Error("Refresh the profiles and check that everyone has upgraded.");
  }
  const profiles = selected.map(profile => profile.signed_profile);
  const result = await epixFrame.cmd("localProfileGroupCreate", { title, profiles });
  return result.record.group_id;
}
```

Refresh by listing, and tell the user when history was cut or records were rejected:

```js title="js/app.js"
async function refresh() {
  const info = await epixFrame.cmd("localProfileInfo", {});
  if (!info.granted) return;
  const data = await epixFrame.cmd("localProfileList", {});
  render(info, data);
  if (data.truncated) showStatus("Some older messages or profiles are not shown.");
  else if (data.rejected) showStatus("Some stored records failed verification and were ignored.");
}

epixFrame.on("openWebsocket", refresh);
epixFrame.on("request", (cmd) => { if (cmd === "setSiteInfo") refresh(); });
```

Mesh Chat reports delivery honestly, and your interface should too:

```js title="js/app.js"
function publishLabel(publish) {
  if (publish && publish.status === "accepted_by_peers" && publish.peers > 0) {
    return "Saved locally; accepted by " + publish.peers + " peer(s). This does not confirm anyone read it.";
  }
  return "Saved locally; no peer accepted yet.";
}
```

Rooms are a convention of the application. The node accepts any room name of up to 80 bytes, and Mesh Chat restricts its own rooms to lowercase letters, digits, `_` and `-`.

### Link an xID

A link is optional. It binds the xite, the local signing identity and the encryption key to the currently selected linked xID, so other users can see a name next to the profile.

```js
async function linkXid() {
  await epixFrame.cmd("certXid", {});            // opens the node's account picker
  const result = await epixFrame.cmd("localProfileLinkXid", {});
  showPublish(result.publish);
}
```

A profile's `xid` object carries a `name` and a `status` of `verified`, `stale`, `revoked` or `unknown`, depending on the chain-backed resolution available to the node at that moment. A signed link alone is not proof of current name ownership, so show a verified label only for `verified`. A display name never proves ownership of an xID. Offline or unresolved links never prevent local profile messaging.

### Privacy and limits

Public profiles, public messages and signed user metadata are public xite data. Private message bodies, group titles and member lists are inside authenticated ciphertext. The outer envelope still exposes the sender, the timestamp, the message ID, the ciphertext sizes and the number of key wraps. It does not list recipient identities.

!!! warning "No forward secrecy"
    Local profile groups do not provide forward secrecy. A compromised master seed can decrypt retained history, and a recipient can copy or disclose plaintext. Group membership is immutable: create a new group to add or remove members, and note that this does not revoke copies that former members already hold.

| Limit | Value |
| --- | --- |
| Group members, including yourself | 8 |
| Message text | 4096 UTF-8 bytes |
| Display name and room name | 80 bytes |
| Group title | 120 bytes |
| Public records kept per user | 128 |
| Private records kept per user | 32 |
| Version 2 request or record | 288 KiB |
| User document size | 512 KiB |
| Documents attempted and accepted per list | 128 attempted, 64 accepted, 8 MiB read |
| Messages checked per list | 512 |
| Decrypt attempts per list | 256 |

When a history limit is reached, the oldest records are removed. Back up any messages you need to keep. Read the live values from `localProfileInfo().limits` (`group_members`, `text_bytes`, `document_bytes`, `public_history`, `private_history` and the list budgets) instead of hard-coding them.

Restoring the same user backup or master seed restores the keys. Recovering the saved profile and message history also needs the xite data, either from a backup or from peers. A seed alone cannot reconstruct messages that no peer or backup retains.

The API does not expose private keys, arbitrary signing, arbitrary decryption or a general file write.

## Common errors

| Error text | Cause | What to do |
| --- | --- | --- |
| `channels are not enabled` | The operator turned channels off | Explain that the node has private messages disabled |
| `channels: this xite has no channel permission` | No active pool or grant | Check the signed root and request `PRIVATE_CHANNELS` after user action |
| `channels: only the selected identity is available` | The page named another identity | Omit `auth_address` and `xid`. Let the visitor switch with `certXid`. |
| `Channels are unavailable on public gateways` | The page is served by a gateway | Ask the user to open the xite on their own node |
| `xID required: select or link an identity for this xite` | No identity is selected | Send the user to pick or link an xID |
| `<name> has not published channel keys` | The recipient has no usable bundle on this node yet | Check with `channelKeyLookup` before sending |
| `<name>'s identity has been revoked` | The chain reports the name as revoked | Do not retry |
| `LOCAL_PROFILE permission required` | The grant is missing or was removed | Request it again from a user action |
| `Local profiles are unavailable on public gateways` | The page is served by a gateway | Ask the user to open the xite on their own node |
| `Create a local profile first` | A post was attempted before `localProfileCreate` | Run the create flow |
| `Unknown private group` | The `group_id` is not known to this identity | Refresh with `localProfileList` |

## Related pages

- [Messaging API reference](../api/messaging.md)
- [The wrapper sandbox and permissions](sandbox.md)
- [User content](user-content.md)
- [Channel cryptography](../internals/channels-crypto.md)
- [Privacy and routing](../start/privacy.md)
- [Featured xites](../start/apps.md)
