---
description: Grant a developer access to one directory, revoke it, or require several approvals for xite releases.
---

# Co-signers and directory access

Choose access based on what the person should be able to publish. Each signer uses their own profile or wallet. Keep the owner's private key and profile backup with the owner.

| What you want | Where to start |
| --- | --- |
| A developer can ship HTML under `web/` independently | [Directory publishing](#delegate-a-directory) on a native 63-character xite |
| A second person must approve each release, including EVX code | [Root co-signers](#approve-a-root-update) with a threshold of at least two |
| Visitors publish posts under their own names | [User content](user-content.md) |
| A group contributes to a shared JSON file | [Merge records](files.md#hybrid-merge-records) |

## Delegate a directory

Upgrade the owner, developer and seeding nodes first. Both people open the **same xite address** and go to **Manage → Directory publishing**. The owner needs the saved publishing keys and a root they can approve alone. The panel cannot override a multi-person threshold.

1. **Developer** — Under **My ML-DSA-65 public key**, choose **Copy public key** and send the public key to the owner. Verify the full fingerprint together over a trusted channel.
2. **Owner** — Enter a relative directory, such as `web` or `web/assets`, and paste the public key. Choose **Grant access**. Check the xite, directory and fingerprint before choosing **Grant and publish**.
3. **Developer** — Sync the root and directory, refresh the panel and check the grant. Edit the files in your local copy. Review **all** changes under the directory, then choose **Sign and publish** beside it.
4. **Owner** — Sync the update. Check the new files and `web/content.json`. The developer signs that child manifest with their own ML-DSA-65 key. Publishing subsequent changes there leaves the root unchanged.

The first grant can move entries for already signed files into an owner-signed child. Review and sign any new or edited files separately. Use a static directory governed by one direct include. Keep independent publishers' directories separate, with no overlapping or nested grants. A directory publisher cannot change root settings, declare EVX programs, create nested signing rules or add publishers. A fresh clone drops the grants.

!!! warning "Choose who can publish scripts"
    A directory limits which files a developer can change. HTML or JavaScript loaded from that directory can run in the context of your xite. Give access to executable content only to people you trust with that capability.

**Developer recovery.** Back up your own profile seed. Restoring it and syncing the same xite recreates your directory key. Aliases of the same xite use that key. Other xites get different keys. The current signed root determines your access.

### Revoke access

1. Review the local files or restore a known good copy. If the departing developer signed the current version, choose **Sign as owner** and publish first to avoid a gap in availability.
2. In **Directory publishing**, find the directory and the exact fingerprint. Choose **Revoke**, then **Revoke and publish**.
3. Check that another node has received the new root. Retry publishing if needed. Offline peers may still have the previous rules and files.

If you revoked first, the owner or another active publisher can sign the files again. Removing the last developer leaves the directory protected by both owner keys. Granting the same key access again creates a new grant ID. Old signatures cannot be reused under it.

## Approve a root update

Use **Manage → Root co-signers** on a native xite or **Delegated addresses** on an older one. A root approval covers the whole release. This includes changes to EVX programs that the publishing policy authorizes.

| Root | Effect of requiring two signatures |
| --- | --- |
| Native or enrolled hybrid | Both owner signatures count together as one approval. One other eligible signer must approve the same update. Even at a threshold of one, the owner is mandatory. |
| Classical, without hybrid enrollment | Two distinct eligible addresses must sign. At a threshold of one, a delegated publishing address can publish independently. |

### Add a co-signer

1. The co-signer selects a linked identity in **Overview** or chooses **Connect wallet** in the signing panel. Epix Wallet can sign with an eligible account. Hardware wallets need message signing support.
2. Use **Copy address** and confirm the full 43-character signing address with the owner. A directory public key serves a different purpose.
3. The owner enters the address, sets **Signatures required after adding** and chooses **Add**. Use two to require an additional approval on a hybrid root. Review the policy and sign the change.
4. If prompted for another signature, collect approvals as below. A pending update leaves the published version unchanged.

### Exchange approvals

1. For a file update, give each signer the same candidate files. A copied approval does not transfer the files. Each signer should review the local changes.
2. Sign in the panel with the appropriate owner, identity or wallet control. Choose **Copy approval** and pass the approval to the next signer.
3. The next signer opens **Add an approval**, pastes it and chooses **Review approval**. Check the address, proposed changes, digest and previous approvals. Stop if the files or proposed policy differ.
4. Repeat for each required signer. The last signer chooses **Sign and publish**. If delivery fails after signing, use **Retry publishing**.

Only the owner can change the list or threshold. Use **Signatures required** and **Apply** to adjust the threshold, or **Remove** beside an address to withdraw it. If the threshold would exceed the remaining signer count, lower it first. Verify the final policy on a synced node.

See [Owner keys](publishing.md#owner-keys) for backup and recovery and [content.json](content-json.md#delegated-signers-on-the-root) for the signed fields.
