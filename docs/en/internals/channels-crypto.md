---
description: How private channels use per-Xite pools, signed xID device bundles, hybrid key exchange and the ECX Triple Ratchet. Covers peer verification, storage, backups and privacy limits.
---

# Channel cryptography

A **channel** belongs to one Xite. A **pool** is the set of sealed records its peers replicate. The **xID directory** holds the public device keys needed to start conversations. A single device can use the same published bundle on several Xites while keeping separate private conversations and sessions on each.

Epix Mail is one client. Any eligible Xite can use [private channels](../build/messaging.md#channels) after the user grants access. The page receives decrypted messages, so its code is part of the trust boundary.

!!! warning "Review status"
    The [ECX protocol specification](https://github.com/EpixZone/EpixNet/blob/main/docs/channel-crypto-spec.md) describes a custom construction. Its authors report no independent cryptographic review. Existing symbolic models cover selected properties of an earlier bundle version. Classical authentication remains part of first contact and xID authorization.

## The anonymous pool

The signed root names an `epix-pool-2` pool. Nodes that serve the Xite replicate public shards under paths such as `pool/w<week>/<shard>.json`. A channel grant allows private indexing and sending. Possession of the public shards alone grants no such access.

Each record uses a fresh signing key. Its signature and proof of work cover the channel address, which the verifier obtains from the pool rule. The handshake also binds the channel. Copying a record to another Xite, including a clone, fails verification.

### Admission

Peers check the record's allowed fields, signature, epoch, size and proof of work before accepting it. Nodes impose minimum work and maximum resource limits even on signed rules. A pool can additionally require a rate limit nullifier (RLN) proof. Membership is per identity. The node accounts for usage across its identities for that channel and day. See [channelRlnStatus](../api/messaging.md#channelrlnstatus) for the counters.

## Identity keys and bundles

When private channels are enabled, each linked device publishes a version 6 bundle in the [xID directory](../start/xid.md#public-key-bundles). Files under `data/users/<name>.epix/` include the signed child manifest, `data.json` for one device and `data-<auth-address>.json` for additional devices. The bundle contains public material only.

| Fields | Purpose |
| --- | --- |
| `v`, `xid`, `auth` | Format version, canonical name and linked device address |
| `ik`, `dsa_pk` | Permanent X25519 identity key and ML-DSA-65 signing key |
| `spk`, `pqk` | X25519 and ML-KEM-1024 public prekeys for starting sessions |
| `pk_idx`, `exp`, `inst` | Generation number, last usable week and device instance identifier |
| `auth_sig`, `dsa_sig` | Recoverable secp256k1 and ML-DSA-65 signatures on the same canonical bundle payload |

Both signatures must verify. A single invalid or missing signature rejects the bundle. This authenticates the device's **published keys**. Individual messages carry no long-term sender signature.

### First use and key continuity { #anti-spoofing }

1. The node checks the signed directory manifest, declared sizes, file hashes, bundle fields and signatures. The name and device must match the location.
2. Enrolling a remote device requires an active linked address in a [finalized xID snapshot](xid-light-client.md). The generation must be usable and the identity binding unambiguous.
3. The node pins the permanent X25519 key and SHA-256 fingerprint of the decoded ML-DSA-65 public key for that name and address. The pins persist across restarts and apply across channel Xites.
4. Later bundles must match both values, even with a higher generation number. During a resolver outage a known binding can still be used. A new binding requires verification. Known revocations take precedence.

The first binding still relies on EpixChain's classical authorization. A newly linked address has its own binding. Restoring a seed without the private identity database requires fresh verification of remote keys. The [application credential API](../api/identity.md#hybrid-credentials) uses a separate key and pin for each Xite.

### Key rotation and recovery

The node derives permanent keys from the user's seed and linked address. It generates prekey secrets with fresh randomness. A device normally creates another generation after eight weeks plus up to seven days. Senders can open sessions with a generation for 16 weeks. A device holds up to four generations.

After expiration, the device normally waits another two weeks and completes a final pool refresh and scan before deleting the secrets. There is a six-week upper limit with a short catch-up opportunity on restart. A device that misses the opener before those keys are gone can lose that conversation, even if it later retrieves every public record.

If two computers restore the same device identity, they can publish conflicting generations. A node that sees a generation it never made can place publication on hold. [Choose the active computer](../start/xid.md#several-devices-one-name) or link each device separately.

## Key agreement

A sender resolves the recipient's active devices and starts a separate pairwise session with each. First contact combines X25519 exchanges with ML-KEM-1024 encapsulation. The key schedule binds the recipient bundle, channel and handshake transcript. The first-contact header carries the sender's permanent X25519 key inside authenticated encryption.

The recipient checks that key against a verified bundle for the claimed name. This step still depends on X25519 for implicit sender authentication. The device's hybrid bundle alone does not establish post-quantum authentication of every message.

### Unconfirmed senders

Only a first message that the device can open can prompt an automatic lookup for its claimed sender. Public pool metadata and lists of other participants cannot trigger those lookups. The node keeps the message and session out of the visible inbox until verification succeeds.

- Automatic directory requests for unknown senders are enabled by default. The node limits them to one request per name and 256 names per minute across channels. Directory peers can see which names it requests.
- Turning off **Automatically verify unknown senders** lets the user [approve missing key lookups](../start/xid.md#public-key-bundles). Checks against local bundles continue. An authorized client can still explicitly look up a recipient.
- The node checks pending messages again on startup, on bundle arrival and once a minute. Each channel holds up to 256 pending messages or 16 MiB for up to 30 days. Eviction or expiry can lose a message.

## ECX Triple Ratchet

After the opener, each message combines an X25519 Double Ratchet key with a key from a separate post-quantum chain. An incremental ML-KEM-1024 exchange refreshes that chain and the keys used to find messages and open headers. The protocol follows parts of Signal's Triple Ratchet and ML-KEM Braid designs and uses its own wire format.

- **Forward secrecy** depends on effective deletion of prior keys. A copy of the device can expose openers addressed to generations still present, as well as readable local history.
- **Recovery after a temporary compromise** requires both devices to contribute fresh randomness and exchange enough messages. Each pair of devices recovers separately. There is no fixed recovery time.
- **Automatic control records** can advance an established exchange when people are not actively replying. They require a prior local send on the session or a verified linked-device session. An unsolicited opener alone cannot solicit a reply. Controls can reveal that a device processed traffic. They provide no evidence that a person read a message.

## Finding your own messages

Each padded ciphertext contains eight 32-byte detection tags, eight 1,888-byte device slots and an encrypted body. The sender uses a fresh content key per record, seals it for each destination device and fills unused slots with random data. The protected slot payload binds the encrypted body. The three permitted ciphertext sizes are 20,480, 40,960 and 131,072 bytes.

The node scans replicated shards locally. It looks for tags belonging to known sessions, then checks potential openers with the prekeys covering the record's week. Persistent scan marks avoid repeating failed probes. A ledger shared across the device's channels prevents reuse of a consumed opener after loss of an individual channel file.

Small groups use pairwise sessions. One send may produce multiple records if the number of destination devices exceeds eight. Additional copies can synchronize sent history to the sender's other devices. An observer sees the day, size bucket and total pool volume. Closely timed records and network activity can still link sends, even though the record omits explicit sender, recipient and conversation IDs.

## Delivery and storage

A delivery acknowledgement establishes that a pool peer stored the record. It says nothing about recipient access. The node retries queued records and can wait for usable recipient keys. A late record can become unsendable when its week leaves retention or the opening keys expire. See [outbox states](../api/messaging.md#channelsend).

The node keeps the following files under `private/channels/`, outside the served Xites.

| File | Contents |
| --- | --- |
| `identity.db` | Device keys, prekey generations, remote pins, revocations, setup state and consumed openers |
| `<channel address>.db` | Messages, search index, read state, sessions and outbox for one Xite |
| `unclaimed.db` | Conversations set aside when migrating older non-Mail apps from shared storage |

The built-in backup excludes these private files and public pool folders. Restoring the master seed can recover the permanent keys for a linked address. It cannot recreate random prekeys, sessions, trusted peer pins or inbox history. Re-fetching the pool depends on peers retaining copies and the local node still holding the necessary keys.

### Upgrading

Upgrade communicating devices together. A version 5 client needs to upgrade and publish a version 6 bundle before current clients can address it. Existing xID links remain valid. Setup publishes a fresh generation and preserves sessions, indexed history, publication holds and revocations. The new identity database schema is incompatible with older clients. Preserve a complete copy of the previous node before upgrading if rollback matters.

## Settings that affect privacy

| Setting in Config | Default | Effect |
| --- | --- | --- |
| Private channels | On | Prepares linked identities independently of any messaging client |
| Automatically verify unknown senders | On | Allows bounded directory lookups for first messages |
| History (weeks) | 4 | Controls initial backfill. Zero requests all retained weeks. A longer absence can trigger additional catch-up. |
| Send delay (seconds) | 0 | Adds a random delay up to this value before publication |
| Group send gap (seconds) | 60 | Spaces records from a large send |
| Message snippets | Off | Includes subject text in dashboard entries |
| Unread badges by identity | On | Shows separate unread badges, which can expose linked accounts on a shared screen |
| Encrypt channel index | Off | Encrypts selected local data including bodies, session state and prekey secrets. Metadata and lookup tags can remain visible. |

Pool retention is separate from initial backfill. The local default keeps public history indefinitely, subject to the Xite's retention rules. Shortening retention can remove older shards immediately while leaving the private inbox intact. A direct network peer may still see which node first offers a record. See [Privacy and routing](../start/privacy.md).

## Further reading

- [Channel implementation and operation](https://github.com/EpixZone/EpixNet/blob/main/docs/channels.md)
- [Cryptographic protocol and limits](https://github.com/EpixZone/EpixNet/blob/main/docs/channel-crypto-spec.md)
- [Xite integration guide](../build/messaging.md)
- [Messaging API](../api/messaging.md)
