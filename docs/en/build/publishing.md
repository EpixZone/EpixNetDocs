---
description: Sign, publish and maintain a xite, including keys, names, cloning, git workflow and troubleshooting.
---

# Publishing

Use the sidebar or the node's command line to publish files, back up your signing keys and recover them on another machine. For a first xite, start with the [quick start](quickstart.md). To give someone else publishing access, see [Co-signers and directory access](signing-access.md).

## Signing and publishing are two steps

**Signing** is local. The node reads `content.json` from the xite folder, hashes every file that belongs to the xite, records sizes and hashes, sets a new `modified` time and signs the result under the rules for that manifest. After signing, your node holds a new, self-consistent version. Nobody else has it yet.

**Publishing** is the network step. The node offers the freshly signed `content.json` to the peers it can reach. Each peer verifies it and downloads the files that changed.

Most of the time you do both with one button, but it helps to know they are separate: signing can succeed while publishing reaches nobody, and that is not an error.

## From the xite sidebar

Open the xite, then drag the round EpixNet button in the top right corner to the left. The sidebar has three tabs: **Overview**, **Files** and **Manage**. Publishing lives in **Manage**.

![The xite sidebar showing the Manage tab with ownership and publishing controls](../img/screenshots/xite-sidebar.png)

1. Switch on **This is my xite**. It reveals the owner controls. For a xite you created on this node it is already on.
2. Optionally edit **Xite title**, **Xite description** and **xID name**, then choose **Save xite settings**. This writes the values to `content.json` and, when the owner key is saved on this node, signs it.
3. Under **Content publishing**, check that **Content file** names the manifest you want to sign. `content.json` is the root. If the xite has child manifests declared in `includes`, they are listed below the field.
4. For a new xite, check that **Hybrid signing** shows **Built in**. For an older xite, read [Enroll an existing xite](#enroll-an-existing-xite) before using the switch.
5. Choose **Sign and publish**. If the root needs more approvals, use the [co-signer panel](signing-access.md#approve-a-root-update).

The menu button next to it offers **Sign** and **Publish** as separate actions. Use **Sign** to produce a signed version without contacting peers, and **Publish** to push the already signed version again.

Below the heading, the sidebar shows whether a key is stored: **Private key saved.** with a **Forget** link, or **No saved private key** with **Add saved private key**. When prompted, enter the xite’s secp256k1 private key. Hybrid signing also needs the original profile, even if you enter the private key each time.

### The modified files panel

When files already listed in `content.json` differ from their signed hashes, the wrapper shows a panel at the bottom of the page: the number of modified files, their names and a **Sign & Publish** button. It signs and publishes the root manifest, the same as the sidebar.

The panel only notices changes to listed files. A file you have just added is not listed yet, so sign from the sidebar after adding files.

## From the command line

The node binary is also the authoring tool. The action name is the first argument.

```sh
epix-server siteSign <address> [privatekey] [inner_path] [--full] [--keep-missing] [--hybrid]
epix-server sitePublish <address> [inner_path]
epix-server siteVerify <address>
```

| Action | What it does |
| --- | --- |
| `siteSign` | Signs the manifest that governs `inner_path` (default `content.json`). Uses the saved owner key when you do not pass one. |
| `sitePublish` | Publishes the already signed manifest. It does not sign. |
| `siteVerify` | Checks the root’s required files against their signed sizes and hashes and prints `[CHANGED] <path>` for each mismatch. |

Options for `siteSign`:

| Option | Meaning |
| --- | --- |
| `--full` | Re-read and re-hash every file. By default the signer trusts a cache keyed on each file's size and modification time, stored in `.sign-cache.json` in the xite folder, so that large xites sign quickly. Use `--full` if a tool may have changed file content without changing those. |
| `--keep-missing` | Keep `files_optional` entries whose files are no longer on your disk. By default they are removed, so that deleting an optional file removes it from the xite. |
| `--hybrid` | Enroll an existing 43-character root. This is a one-time change. Leave the flag out for new xites and routine updates. |

To sign a specific child as the owner with the saved key, use `epix-server siteSign "$XITE" stored assets/content.json`. Publish that manifest with `epix-server sitePublish "$XITE" assets/content.json`.

How these commands interact with a running node depends on the platform:

=== "Linux and macOS"

    When a node is running on the same data folder, `siteSign` and `sitePublish` are handed to it through its local admin socket. This is the preferred way: the running node already has peers and keeps its internal stores in step with the new version.

    When no node is running, the commands work on the data folder directly. An offline `sitePublish` can only reach peers on the ordinary internet, not onion or I2P peers, and fails if it reaches nobody.

    `siteVerify` always works on the data folder and needs the node to be stopped.

=== "Windows"

    There is no admin socket on Windows, and the data folder can only be used by one process at a time. Stop the node before running these commands, or use the sidebar while the node runs.

On Linux and macOS, scripts can send supported commands to a running node. Some actions, including the interactive management of publishing access, are reserved for the wrapper.

```sh
epix-server siteCmd <address> <command> '<json params>'
```

For example, `epix-server siteCmd <address> siteInfo` prints the same object a page receives. Other actions are listed in [Running a node](../start/running.md).

!!! warning "Keys on the command line"
    A private key passed as an argument can end up in your shell history and is visible to other processes while the command runs. Prefer the saved key: create the xite on the node, or add the key once in the sidebar, and call `siteSign <address>` without it.

## How an update spreads

<figure class="epix-diagram-figure" markdown="0">
<div class="epix-diagram">
--8<-- "docs/en/img/diagrams/publish-flow.svg"
</div>
<figcaption>Signing and publishing are separate steps. Peers fetch only the files whose hashes changed.</figcaption>
</figure>

1. You sign. Your node now has a manifest with a newer `modified` time.
2. You publish. Your node offers the manifest to peers of this xite. For changed JSON data files it also sends a compact difference, so peers can patch small changes in place.
3. Each peer verifies the signature and the rules, and ignores the manifest unless its `modified` time is newer than the copy it has.
4. The peer downloads the files whose hashes changed. Only when they have arrived does the new manifest become that peer's current version, so a visitor is never served a mix of old and new files.
5. Pages open on that peer receive `setSiteInfo` events and can update live ([Events pushed to the page](anatomy.md#events-pushed-to-the-page)).
6. A peer that accepted the update passes it on. Nodes that were offline catch up through their regular sync when they next run.

One accepting peer is enough for the update to enter the network. If publishing reports that no peer was reachable, the version stays on your node and spreads when peers next sync with you.

What publishing cannot do:

- It cannot reach nodes that are offline, and it cannot make anyone keep a copy. Availability depends on reachable peers that hold the xite.
- It cannot retract anything. Peers that already fetched a file may keep it. Publishing a new version without the file stops your xite from listing it; it does not delete other people's copies.

Visitors can ask for the latest version at any time with **Update** in the sidebar's **Overview** tab or in the Dashboard.

## Owner keys

Check the [node version](../start/install.md#check-feature-compatibility), full address and **Manage → Content publishing** before moving to another computer. All three cases use the `epix1` prefix.

| Address and status | What a root update needs |
| --- | --- |
| 63 characters, **Built in** | Both owner signatures from the first publication. The address commits to both public keys. This is the default for new xites and fresh clones. |
| 43 characters, **Enabled** | Both signatures. Readers remember the ML-DSA-65 key from the accepted root. A new reader without that history depends on the original address for first contact. |
| 43 characters, switch off | The existing classical signing rules. You can enroll without changing the address. |

A root can also require [additional approvals](signing-access.md). Upgrade readers, publishers and seeders before distributing a new address or enabling hybrid signing. To bind both public keys in the address of an older project, create a new xite or clone, verify it and share the **new** address with readers. Enrollment preserves the old address.

### Where the key is

For a xite created by this profile, the node derives the secp256k1 owner key from the master seed and a random index. It saves the key in `<data folder>/private/users.json` and records the index as `address_index` in the signed root. `siteCreate` also prints this private key.

The node derives the owner's ML-DSA-65 key from the same profile seed and the owner's 43-character account address. That gives each new xite its own key. For an enrolled older xite, the input is its existing canonical address. There is no separate ML-DSA key to paste into the sidebar.

### Back it up

Keep a protected copy of `private/users.json` with the original master seed and saved keys, plus the signed root `content.json` for each xite. Back up imported private keys separately. Test recovery on another installation before relying on your backup. See the [Dashboard backup controls](../start/dashboard.md).

!!! warning "A xite export contains public files"
    **Save as .zip** does not back up your keys. Keep profile backups and private keys outside the xite folder and outside source control.

### Recover it

1. Restore the original publishing profile. Open the exact xite address and sync its signed root, or restore your copy.
2. In **Manage**, switch on **This is my xite**. The node can recover a derived owner key using the seed and the original `address_index`. The number of other xites in the backup and their creation order do not matter.
3. For an imported key or a root without an index, restore the saved key or choose **Add saved private key**. The key must match the owner. The original seed is still required for hybrid signing.
4. Check the address and signing status before signing. If a required key cannot be recovered, there is no reset or downgrade. Copies already held by peers remain readable.

`cryptPrivatekeyToAddress` returns the classical account address. It cannot reconstruct a native xite address from a single key.

### Remove it from a node

**Forget** removes the saved secp256k1 key from that profile. The original seed and index may still let the node recover it. For a machine that should only serve files, use a separate profile without publishing secrets. To withdraw someone else's authorization, [revoke access](signing-access.md#revoke-access) in the signed root.

### Enroll an existing xite

For a 43-character xite with one required approval, first back up the original publishing profile and root. Select `content.json` in **Manage → Content publishing**, turn on **Hybrid signing**, choose **Sign** or **Sign and publish**, and confirm **Enable and sign**. The modified files panel offers the same option.

On the command line, run `epix-server siteSign "$XITE" --hybrid` once with the saved owner key. Verify the result with the node stopped and publish as usual.

**Enrollment takes effect when you sign locally.** The switch changes to **Enabled**. If no peer receives it, retry **Publish**. Subsequent root signatures use both keys automatically. Child manifests and user certificates have their own rules.

## Working with more than one signer

- To require a second person to approve a whole release, set a root signature threshold. The owner's two signatures count as **one approval**.
- To let a developer update `web/` without either owner key, grant their ML-DSA-65 public key access to that directory on a native xite.
- For open participation, give visitors their own signed directories using [user content](user-content.md).

Follow [Co-signers and directory access](signing-access.md) for setup, review and revocation. The [manifest reference](content-json.md#delegated-signers-on-the-root) describes the signed policy.

## Give your xite a .epix name

A `.epix` name such as `mysite.epix` is registered on Epix Chain through xID and points at a xite address. Names are managed in the xID xite. You need the Epix Wallet and some EPIX for the registration fee; see [xID](../start/xid.md).

!!! note "Check the address format first"
    The current xID manager form accepts 43-character addresses. The on-chain record can store the full 63-character value. For a native xite, share the full address directly or use a compatible client for the [xID precompile](../web3/xid.md#give-your-xite-a-name). Never shorten the address or substitute the owner's wallet account.

1. **Register the name.** Open the [xID xite](../start/xid.md) and register `mysite.epix` with your wallet.
2. **Point the name at the xite.** For an older xite, set the **EpixNet xite** record in the xID manager. For a native xite, a compatible client can set record type `65280` to the entire address. Check that the name resolves to this exact xite before sharing it.
3. **Claim the name in the xite.** In the xite sidebar's **Manage** tab, enter `mysite.epix` in **xID name** and choose **Save xite settings**, then **Sign and publish**. This sets `domain` in `content.json`.

Both directions matter. The record makes `mysite.epix` resolve to your address. The `domain` claim lets a node that reached the xite by address learn the name; the node only displays it after checking that the name really resolves to this address. Once verified, opening the address form redirects to the name form.

Setting `domain` alone registers nothing, and the name's wallet is separate from the xite's owner key: the wallet controls where the name points, the owner key controls what the xite contains.

For the on-chain side and for resolving names from code, see [xID for developers](../web3/xid.md).

## Cloning

Cloning creates a new xite, with a new address and a new owner key on your node, from the files of an existing one. It is how the Dashboard's **Create new xite** works (it clones the Dashboard's `template-new` directory) and how a blog or forum app can be reused by anyone.

### Clone a xite

In the Dashboard, open the menu of a xite that allows it and choose **Clone**. The action appears when the xite's `content.json` has `"cloneable": true`. From a page, the same thing is the `siteClone` command ([Xite and server commands](../api/xite.md)).

The clone gets the title "My" plus the original title ("My New Epix Xite" when the clone root is a `template-` directory, as with **Create new xite**), `cloned_from` and `clone_root` fields recording its origin, a fresh `address_index`, and an empty `files` list that is filled when the node signs it. A fresh clone starts with its own hybrid owner keys. Review the new root before publishing. The source’s `domain` claim and directory publishing grants do not carry over.

### Make your xite cloneable

A good template starts clean, without your posts and users. The node supports this with a naming convention:

- A path containing `-default` is the starting state. `data-default/` in the source becomes `data/` in the clone, and `settings.json-default` becomes `settings.json`.
- The source's live counterpart (`data/`) is **not** copied when a `-default` variant exists.
- If `content.json-default` exists, it is used as the clone's manifest instead of your live `content.json`. Use it to give clones sensible metadata and rules.
- A `template-` directory without its own `content.json-default` borrows the root `content.json`, but the clone starts with `description`, `favicon`, `ignore` and the other descriptive and pattern fields empty, and without `order_policy`, `distribution` or `postmessage_nonce_security`. **Create new xite** produces such a clone.
- The `-default` files are copied too, so a clone can itself be cloned.

A typical cloneable xite therefore has:

```text
content.json            your live manifest, with "cloneable": true
content.json-default    the manifest clones start from (optional)
data/                   your live data, not copied
data-default/           clean starting data, copied to data/
```

Child manifests that the clone's `includes` declare and that were copied from the source (for example from a `-default` template) are signed under the new owner’s credentials during cloning, so the clone's user content rules are valid from the start.

### Upgrade a clone

When the original app improves, owners of clones can take the new code. In the Dashboard menu of a xite you own that has `cloned_from`, choose **Upgrade code**. The node copies the source's files over yours again, keeps your `content.json` and your existing data, and signs. Local changes you made to the app's code files are overwritten, so the Dashboard asks for confirmation first.

## Keep the xite folder in git

The xite folder can be a git working copy. The official xites are developed this way: the repository root is the xite root, and `content.json` is committed along with the code.

Recommended setup:

- **Exclude git from signing.** Add `\\.git` to `ignore` in `content.json`. Check this before signing. A new template can start with an empty `ignore`. Exclude development-only files the same way, for example `tests/.*`, `node_modules/.*` and `package(-lock)?\\.json`.
- **Exclude other people's data from git.** A `.gitignore` like the one the official xites use keeps user content and local artifacts out of the repository:

    ```text
    *.db
    *.db-shm
    *.db-wal
    data/users/*/
    .sign-cache.json
    ```

    The signer's `.sign-cache.json` is never signed or sent to peers, but git would otherwise commit it.

- **Commit the signed manifest.** A commit then records exactly what was published.

Set `XITE` to the full address, then run the release steps from the working copy.

```sh
# 1. edit, preview at http://127.0.0.1:42222/<address>/, commit
git add -A && git commit -m "Add note filters"

# 2. sign and publish what is on disk
epix-server siteSign "$XITE"
epix-server sitePublish "$XITE"

# 3. commit the manifest the signer produced
git add content.json && git commit -m "Publish"
```

Things to watch:

- **Sign what you intend to publish.** Signing takes the working copy as it is, including uncommitted and untracked files that `ignore` does not exclude. Check `git status` first.
- **Do not hand-merge `content.json`.** The generated sections cannot be merged by hand. Resolve conflicts in your own fields and sign again.
- **After `git checkout` or `git pull`, sign with `--full` if in doubt.** The signer's cache trusts file size and modification time.
- **Signed JSON and the database.** Checking out a different version of a declared `.json` file makes it differ from its signed hash until you sign again. See [Only signed inputs are loaded](database.md#only-signed-inputs-are-loaded).
- **A repository clone is not a xite clone.** Someone who clones your repository gets your files but not your key. They can run the code as a new xite of their own (create a xite, copy the files in, sign), which is the usual way to contribute to or fork an app.

## Revert unsigned edits

To throw away local changes to a file and return to the published version, open the built-in file browser at `http://127.0.0.1:42222/list/<address>/` (or **Browse files** in the sidebar's **Files** tab), choose **Revert** beside the file and confirm.

![The built-in file browser listing a xite's files](../img/screenshots/file-browser.png)

Revert restores the version recorded in the signed manifest, from a verified local copy or from a reachable peer. Your edited file is kept until a verified replacement is available. It is offered for files declared in xites you own. It cannot undo a change that has already been signed, and it cannot restore `content.json` itself.

## Export and import

**Save as .zip** in the sidebar's **Files** tab (also in the Dashboard's xite menu) downloads the xite's signed public files and manifests, including optional files you have downloaded. It leaves out private encrypted files, unsigned edits, node settings and keys. If a required file is missing or modified, the export reports an error; finish downloading or sign first. Exports run one at a time, with limits of 8 GiB per file and 16 GiB of file data per archive.

To bring xites into a node from an archive whose top-level directories are named by xite address:

```sh
epix-server importBundle <bundle.zip>
```

Each xite in the archive is extracted, verified and served. Run it with the node stopped.

## Common publishing problems

**"Content publish failed: no peers reachable right now. It will spread on the next sync."**
Signing succeeded locally. No peer accepted the push. Normal for a new xite that nobody else has. Otherwise check that your node is online ([Dashboard](../start/dashboard.md) shows network status). The update is not lost.

**"Enter your private key" appears every time.**
No owner key is saved on this node. Choose **Add saved private key** in the sidebar, or switch **This is my xite** off and on to attempt recovery from the master seed.

**"That private key belongs to ..., not to this xite" or "private key address ... does not own xite ...".**
The supplied key does not match the expected owner. Check the publishing profile and full xite address. Co-signers should use the [approval panel](signing-access.md#exchange-approvals).

**"that is not a valid private key".**
The text is not a key the node can use. Check for missing characters or stray whitespace.

**"No saved Xite private key" (command line).**
Check that the data folder belongs to the publishing profile, then [recover the key](#recover-it). A correct account key paired with a different master seed cannot sign a hybrid root.

**"Another EpixNet process owns ..." (command line).**
A node is running on this data folder and the action needs exclusive access. Stop the node, or on Linux and macOS use an action that is forwarded to the running node (`siteSign`, `sitePublish`, `siteCmd`).

**"refusing to sign an unloadable manifest".**
The file set breaks a manifest rule, most often a path that is not portable (see [files](content-json.md#files)) or two paths that differ only by letter case. Rename the file named in the message and sign again.

**"could not parse content.json before signing".**
A hand edit left invalid JSON. A common cause is a single backslash in a pattern; write `\\.` in JSON.

**A file matching the shard pattern "is not on disk".**
A file listed as optional matches `shard` but you do not hold it. Fetch it or remove its entry, then sign.

**Signing is slow.**
The first sign of a large xite hashes everything. Later signs reuse the cache and only hash files that changed.

**Signed files I did not mean to publish.**
Add a pattern to `ignore` and sign again. Remember that peers who already fetched a file may keep it.

**The database is empty or stale after I edited JSON files.**
Declared JSON files must match their signed hashes to be loaded. Sign the xite. See [Database](database.md#only-signed-inputs-are-loaded).

**"This node is a read-only gateway; changes are disabled here".**
You are using a public gateway. Publish from your own node.

**Visitors report that the xite is too large.**
Each visitor's node has a per-xite size limit, 1000 MB by default, and asks before going beyond it. Move large media to optional files ([Files](files.md)).

## Related pages

- [content.json reference](content-json.md)
- [Xite anatomy](anatomy.md)
- [Running a node](../start/running.md): every command line action and setting.
- [Data directory layout](../internals/data-directory.md)
