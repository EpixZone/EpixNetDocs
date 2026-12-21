---
description: xID from a user's point of view. Register a .epix name, set a profile, link your node identities, point a name at a xite, and understand what is public on chain.
---

# xID: names and identity

xID is EpixNet's naming and identity system. It gives you a readable name such as `alice.epix`, a small public profile, and a way for readers to check which devices can post under your name. This page is for users: how to get a name, how to use it in apps, and what becomes public when you do. Developers should read [xID for developers](../web3/xid.md).

A xite is a website published on EpixNet. See the [glossary](../reference/glossary.md) for other terms.

## What an xID is

An xID is a record on Epix Chain, the blockchain EpixNet uses for naming. It has four parts.

| Part | What it is | Who can change it |
| --- | --- | --- |
| **Name** | `yourname.epix`. Permanent once registered. | Nobody. The owner can transfer it. |
| **Profile** | An avatar address and a short bio. | The owner |
| **Records** | Where the name points. The main one is a xite address. | The owner |
| **Linked identities** | The node identities that are allowed to act under this name. | The owner |

Two kinds of keys are involved, and it helps to keep them apart:

- Your **wallet** owns the name. Registering, editing the profile, and linking identities are chain transactions that the wallet approves.
- Your **node identity** signs what you post on xites. It is a key your node keeps for you, and it never needs to hold funds.

Linking tells the chain "this node identity speaks for this name". After that, apps can show your posts under `yourname.epix`, and other people's nodes can check that claim against the chain for themselves.

You can browse without an xID. Some apps require a linked name to post. Others, such as Epix Mesh Chat, can use a [local profile](../build/messaging.md#local-profiles) offline.

## Open the xID manager

Open **xID** under **Discover** on the Dashboard to register and manage names. Its address is `epix1xauthduuyn63k6kj54jzgp4l8nnjlhrsyaku8c`.

![The xID manager with its Register, Search, My Names, Prices and Stats pages](../img/screenshots/app-xid.png)

Its pages are **Register**, **Search**, **My Names**, **Prices**, and **Stats**. Searching and reading need no wallet. Anything that changes the chain needs a wallet connection. In [EpixNet Browser](browser-wallet.md) the built-in Epix Wallet appears first in the wallet picker.

## Register a name

You need a wallet on Epix Chain with enough EPIX to cover the registration fee and the network fees for both transactions.

1. Open the xID manager. The **Register** page is the first one you see.
2. Type the name you want. Availability and the fee are checked as you type.
3. Click **Connect wallet** and approve the connection. Connecting is free and sends no transaction. If your wallet is on another network, the page offers to switch it to Epix.
4. Review the one-time registration fee, estimated network fees and your balance under **Cost and wallet**.
5. Click **Register**. On EpixChain v0.7.6 and later, approve the first transaction to submit a hidden commitment to your chosen name. Keep the same wallet connected.
6. After the next block, approve the registration transaction. Only this second transaction gives you the name. If you stop after the first approval, try again in the same browser and wallet so the [xID manager](https://github.com/EpixZone/EpixNet-xAuth#name-registration) can resume while the commitment is valid.
7. When the page reads "*yourname*.epix is yours", choose **Manage your name** to continue.

### Name rules

- 1 to 64 characters.
- The letters `a` to `z`, the digits `0` to `9`, and hyphens. A name cannot start or end with a hyphen.
- Names are stored in lowercase. You can type `alice` or `alice.epix`.

### What it costs

- The registration fee depends on the length of the name. The **Prices** page shows the current price tiers and a fee calculator. Both are read from the chain, so check them there instead of relying on a figure quoted elsewhere.
- The fee is paid once. There are no renewals, and names do not expire.
- Registration fees are burned, which means they are destroyed and paid to nobody.
- Each transaction has its own network fee. Your wallet shows the final amount.

The manager checks the quoted price again and simulates the transaction before asking the wallet. Prices or availability may still change before the chain processes the registration.

If you do not have enough EPIX, the card's funding help shows your receive address and where to look for EPIX.

!!! warning "Names are permanent and public"
    A name cannot be renamed or deleted, and its history stays on the chain. Choose one you are comfortable being known by. See [What is public](#what-is-public).

## Manage your names

**My Names** lists every name your connected wallet owns. Click **View** to open a name's detail page.

### Primary name

A wallet can own several names. The **primary** name is the one shown when someone looks up your wallet address. Use **Set Primary** in the list, or **Set as Primary Name** on the name's page.

### Profile

Click **Edit** in the profile section to set:

- an **Avatar URL**, up to 256 bytes;
- a **Bio**, up to 512 bytes including formatting. The editor supports Markdown with Bold, Italic, Heading, List, Quote, Code, and Link buttons and a **Preview** tab.

Raw HTML in a bio is shown as text, and embedded images are shown as their description only. Links are checked before they are displayed.

Saving a profile is a chain transaction with a network fee.

!!! note
    The avatar is an address, not an upload. Whoever views your profile fetches the image from wherever it is hosted, and that host sees the request.

### Transfer

**Transfer Name** at the bottom of a name's page moves ownership to another wallet address. This is irreversible. The profile and records travel with the name. The [chain revokes existing active identities](https://github.com/EpixZone/EpixChain/blob/main/x/xid/keeper/registration.go) on transfer. The new owner should review the destination and link their own devices.

## Link your node identity

Linking is what makes a name usable in apps. It connects the identity your node uses for signing to the name your wallet owns.

### From an app

The usual way is to start in the app you want to use.

1. In the app, choose the option to sign in or connect an xID. The node shows a picker titled "Select the xID account you want to use on this site".
2. Pick an identity you already linked, or choose **New** to link another.
3. Choosing **New** opens the xID manager in a three-step wizard: **Connect wallet**, **Choose name**, **Link and return**.
4. Select a name you own, or register one on the spot. Linking requires its own transaction after registration.
5. Approve the link transaction in your wallet.
6. The wizard waits until your node has confirmed the link on the chain, then sends you back to the app with the identity selected.

If the confirmation takes too long, use **Retry confirmation**. You can also go back and pick the name in the app's identity picker. You do not need to register again.

### From the Config page

Open **Configuration** in the Dashboard menu and scroll to **Identities**.

| Control | What it does |
| --- | --- |
| **Linked xIDs** | A table of the identities this node holds, with the name and the identity address. |
| **Make default** | Sets the identity used on every xite that has not chosen its own. |
| **Remove** | Removes the identity from this node's list. Its key stays in the node's key file, and content it already published stays valid. |
| **Link a new identity** | Starts the same wizard as above. |
| **Find identities already linked to my addresses** | Asks the chain which names already list one of this node's addresses and records them. Useful after restoring a backup. |

### From a name's page

Open the name’s **Linked Identities** section and choose **Link as Identity** or use **+ Link Identity** to enter an address and a public label. Start on the device that holds the identity key. The node signs a link proof before the wallet asks you to approve a new link. If you only change the label of an already active identity, you can do that from another device.

### Several devices, one name

Each node has its own identities. To post under the same name from a second computer or a phone, link that device's identity to the name as well. Give each linked identity a public label you can recognize.

If you restore the same keys on two computers, both can try to publish different message keys for the same device. EpixNet can pause publication and show **hold** in **Config → Identities → Channels**. Choose **Use this computer** on the computer you want to keep publishing from, or **Retire this computer** to leave publication to the other one. Retiring stops local publication. To remove the device's authority on chain, [revoke its identity](#revoke-an-identity).

### Choosing an identity per xite

Your default identity applies everywhere until you choose otherwise. To use a different one on a particular xite, or none at all, open that xite's [sidebar](dashboard.md#the-xite-sidebar), go to **Identity** on the Overview tab, and click **Change**. **Disconnect** removes the selection for that xite.

### Revoke an identity

If a device is lost or a key may have been copied, open the name's page and click **Revoke** next to that identity.

- The identity is marked **Revoked** on the chain, with the block number at which it was revoked. It stays in the list as a record.
- Revoking leaves previously published files on peers. Earlier signatures can still be checked against the retained revocation record.
- A name supports [32 identity records](https://github.com/EpixZone/EpixNet-xAuth#linked-identities), including revoked ones. Removing a revoked entry frees a slot, but old content can lose its attribution to that name. The address remains reserved to the same name. Removing a record on chain is separate from forgetting a local identity in Config.

## Point a name at a xite

A name can also be the address of a xite, so that visitors type `yourname.epix` instead of a long `epix1...` address.

**Check the address length first.** New Xites and clones have 63-character addresses. Older Xites keep their 43-character addresses. Your wallet and linked identity addresses stay the same.

!!! warning "Native addresses and the xID manager"
    The current [manager input check](https://github.com/EpixZone/EpixNet-xAuth/blob/main/js/wallet/XidContract.js) uses the [20-byte account validator](https://github.com/EpixZone/EpixNet-xAuth/blob/main/js/utils/Bech32.js). It rejects native 63-character Xite addresses, including in URLs. The chain can store the full address. Use a compatible client or the [precompile instructions](../web3/xid.md#give-your-xite-a-name). Never shorten the address or substitute your wallet address.

For a 43-character Xite, use the manager.

1. Publish your Xite and open it in EpixNet.
2. Copy its entire `epix1…` address or the full URL.
3. On the name's page, open **Xite & other records** and choose to set a record. The **EpixNet xite** record type is selected for you.
4. Paste the address. A preview shows the destination. Only the xite address is stored.
5. Click **Save xite address** and approve the transaction.

After the transaction confirms, EpixNet nodes can resolve the name to your xite. Nodes cache name lookups, so the change can take a while to appear everywhere. On your own node you can speed that up with **Clear xID Cache** on the Config page.

This record only points visitors to the xite. It does not publish content and it does not give anyone access to your account. The xite side of the setup is described in [Publishing](../build/publishing.md).

### Other record types

The same section can store standard DNS-style records.

| Type | Holds |
| --- | --- |
| A | An IPv4 address |
| AAAA | An IPv6 address |
| CNAME | Another host name |
| TXT | Text, such as a verification code |
| MX | A mail server with its priority |
| NS | A name server |
| SRV | A service location: priority, weight, port, and host name |

Rules that apply to every record:

- A name holds one value per record type. Saving replaces the existing value.
- A value can be up to 1,024 bytes.
- The optional cache duration is `0` for the default, or between 60 and 604,800 seconds (7 days).

!!! info "These are not public DNS"
    The records are settings stored on Epix Chain. The xID manager does not provide DNS hosting, and saving a record does not make your name resolve on the ordinary internet. Only software that reads xID records uses them. An MX record does not create a mailbox, and it does not configure Epix Mail.

## Look up names

The **Search** page works without a wallet.

- **Find a name** tells you whether a name is free, and its fee, or shows its owner and profile if it is taken.
- **Find a wallet's names** lists every name owned by a `0x...` or `epix1...` wallet address.
- An identity lookup shows which name a node identity address is linked to.

The **Stats** page lists registered names from the chain. Its **Last updated** date comes from the signed user manifest on your device and can be blank for names you have never downloaded.

## How apps use your xID

- **Epix Talk** and **Epix Post** identify you by your xID. Your posts appear under your name, and your content is stored on the xite in a folder that belongs to your identity.
- **Private channels** let people message you by name. Epix Mail is optional. Each messaging Xite keeps its own inbox. Both people need to open the same Xite and grant it access to use that inbox.
- **Other apps** can ask you to sign a challenge as your selected identity. Check the Xite, identity, purpose and message in the prompt before approving.

When another person's node receives something you posted, it does not take the name on trust. It checks with the chain that the signing identity really is an active linked identity of that name. Your node does the same for content from others. The technical details are in [How the node verifies xID](../internals/xid-light-client.md).

!!! note
    Because that check depends on the chain, a node that cannot reach any chain endpoint may hold back content from named users until it can verify it.

See [Featured xites](apps.md) for the apps themselves.

## Public key bundles

**Private channels** are enabled by default under **Config → Channels**. When you link an identity, EpixNet prepares and publishes a small public file in the xID Xite. This **key bundle** gives other devices the public keys they need to start an encrypted conversation with you. The node keeps the private keys. The public file can reveal which names use channels, how many devices are linked for messaging and when their keys were updated.

You can check publication under **Config → Identities → Channels**. **Published** means your bundle is in your signed directory. If setup is pending, let the xID Xite sync and check that the node can reach the chain. You can choose **Retry setup**. To prevent future publication for one identity, choose **Turn channels off**. Previously published files can remain on peers.

**Upgrading an existing identity.** Update all devices that exchange messages. The node publishes a new bundle signed with both your linked key and an ML-DSA-65 key. A normal upgrade needs no new registration, wallet transaction or manual key entry. Config shows the device's signing fingerprint after publication. If you lose a device's seed, link a new device address and revoke the old one.

### What gets downloaded

Your node keeps the xID Xite's shared files and the directories for names linked on this device. It can serve your own signed files without mirroring everyone else. When you send a message or check a recipient, the node asks peers for that name's files and verifies them. A reachable peer with a copy is needed for a first lookup if the person's device is offline.

**Config → Storage → Mirror the xID directory** downloads the whole directory. **Keep full copies** also enables mirroring. Both are optional. Turning mirroring off leaves already downloaded files in place.

### Unknown senders

By default, **Automatically verify unknown senders** lets your node look up missing public keys when it opens a first message. The message stays hidden until the sender checks out. Directory peers can see which names you request.

For more privacy, turn off **Config → Channels → Automatically verify unknown senders**. When a key is missing, choose **Verify unconfirmed sender** beside the name under **Config → Identities → Channels**. This approves the lookup. The same verification still applies. Existing conversations, checks with local keys and explicit recipient lookups continue.

## What is public

The following information is part of the public chain history. Anyone can read it, with or without EpixNet. Public messaging bundles are stored separately on the xID Xite. Private messages travel through each app’s encrypted channel.

| Public | Details |
| --- | --- |
| The name and its owner | Your wallet address is shown as the owner. Anyone can list all names a wallet owns. |
| The registration | The transaction, its time, and the fee paid from your wallet. |
| Profile | The avatar address and bio, including earlier versions in the chain's history. |
| Records | Every record you set, including the xite a name points to. |
| Linked identities | Every identity address, its label, when it was linked, and when it was revoked. |
| Transfers | Past and present owners. |

What follows from that:

- Using the same xID on several xites deliberately connects your activity on them. If you want activity kept apart, use different names, and consider registering them from different wallets, because anyone can see which names a wallet owns.
- Labels are public. Do not put anything sensitive in a label such as a device name.
- A wallet that received funds from an exchange or another identifiable source can connect a name to you through the chain's history.

Routing options such as Tor protect your network address. They do not hide anything on this list. See [Privacy and routing](privacy.md).

## Troubleshooting

| Symptom | What to try |
| --- | --- |
| "Switch your wallet to Epix" | Approve the network switch. The wallet can add Epix if it is missing. |
| "Add EPIX to continue" | Your balance does not cover the registration fee plus the network fee. Open the funding help for your receive address. |
| "The registration price changed" | The fee was updated between the quote and the approval. Review the new fee and try again. |
| The wizard says the link is saved on chain but the node has not confirmed it | Use **Retry confirmation**, or return to the app and choose the name in its identity picker. |
| An app does not offer a name you own | Open the name's page and check that this node's identity is listed as **Active**. If it is not, link it. If it is, use **Find identities already linked to my addresses** on the Config page. |
| A name still opens the old xite after you changed its record | Use **Clear xID Cache** on the Config page and reload. |

## Related pages

- [EpixNet Browser and Epix Wallet](browser-wallet.md): the wallet that owns your names.
- [Dashboard, sidebar, and node settings](dashboard.md): the Identities section and backing up your node keys.
- [User content](../build/user-content.md): how xites store what named users post.
- [xID for developers](../web3/xid.md): resolving and verifying names from a xite.
