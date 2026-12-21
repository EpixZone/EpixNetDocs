---
template: home.html
title: EpixNet documentation
description: Run an EpixNet node, build and publish xites, integrate Epix Chain wallets and identity, and develop with AI coding agents.
hide:
  - navigation
  - toc
---

# EpixNet documentation

## Start here

Pick the path that matches what you want to do today.

<div class="grid cards cols-4" markdown>

-   :material-download-circle-outline:{ .lg .middle } **Use EpixNet**

    ---

    Install the node on your computer or phone, open your first xites, and learn what the dashboard shows.

    [:octicons-arrow-right-24: Install EpixNet](start/install.md)

-   :material-hammer-wrench:{ .lg .middle } **Build a xite**

    ---

    Go from an empty folder to a signed, published xite with a database and user content.

    [:octicons-arrow-right-24: Quick start](build/quickstart.md)

-   :material-wallet-outline:{ .lg .middle } **Add web3**

    ---

    Connect wallets with EpixKit, call contracts on Epix Chain, and use xID names as identity.

    [:octicons-arrow-right-24: Epix Chain for xites](web3/index.md)

-   :material-robot-outline:{ .lg .middle } **Build with AI**

    ---

    Give your coding agent the right context and let it build xites that work on the first refresh.

    [:octicons-arrow-right-24: AI-assisted development](ai/index.md)

</div>

## Updating an existing setup

These guides follow the [Rust node on main](https://github.com/EpixZone/EpixNet). Installed builds can differ. [Check feature compatibility](start/install.md#check-feature-compatibility) before upgrading a publisher or connecting peers.

| If you are… | Start here |
| --- | --- |
| Moving a xite to another device | [Back up your publishing profile](build/publishing.md#owner-keys) and keep the signed root. |
| Sharing publishing duties | [Grant a directory or require co-signers](build/signing-access.md). |
| Using private messages | [Check sender verification and key downloads](start/xid.md#public-key-bundles). Mail is optional. |
| Connecting two phones without internet | [Set up nearby mesh](start/privacy.md#nearby-phones). |
| Building for many users | [Fetch selected user directories](build/user-content.md#selective-user-sync). |
| Adding an interactive app | [Run an EVX session](build/evx.md#interactive-sessions) with permission to connect and save state. |

## Understand the platform

A xite is a folder of ordinary web files with a signed manifest. Peers that visit it keep a copy and serve it to others.

<div class="grid cards cols-4" markdown>

-   :material-lan:{ .lg .middle } **How EpixNet works**

    ---

    Addresses, signatures, peers, names, databases and routing, explained once and in order.

    [:octicons-arrow-right-24: Read the concepts](start/how-it-works.md)

-   :material-shield-lock-outline:{ .lg .middle } **Privacy and routing**

    ---

    What Tor, I2P, LAN discovery and mesh transports do, and what they do not promise.

    [:octicons-arrow-right-24: Privacy and routing](start/privacy.md)

-   :material-card-account-details-outline:{ .lg .middle } **xID names and identity**

    ---

    Human-readable `.epix` names and profiles, registered on Epix Chain and verified by your node.

    [:octicons-arrow-right-24: xID for users](start/xid.md)

-   :material-apps:{ .lg .middle } **Featured xites**

    ---

    Forum, mail, social feed, blog, wiki, video and more, all running on the network today.

    [:octicons-arrow-right-24: Explore the apps](start/apps.md)

</div>

## Developer reference

Everything a xite can ask the node to do, and the libraries that make it convenient.

<div class="grid cards cols-3" markdown>

-   :material-api:{ .lg .middle } **EpixFrame API**

    ---

    Every command a page can send, with parameters, permissions, return values and examples.

    [:octicons-arrow-right-24: API reference](api/index.md)

-   :material-package-variant-closed:{ .lg .middle } **Libraries**

    ---

    EpixFrame, EpixKit, the React template, smart contract kits and the Epix UI kit.

    [:octicons-arrow-right-24: Library overview](libraries/index.md)

-   :material-file-code-outline:{ .lg .middle } **content.json**

    ---

    The signed manifest that defines a xite: files, signers, permissions and user content rules.

    [:octicons-arrow-right-24: content.json reference](build/content-json.md)

-   :material-database-outline:{ .lg .middle } **Database**

    ---

    Map JSON files into a local SQLite database and query it from the page.

    [:octicons-arrow-right-24: Database guide](build/database.md)

-   :material-security:{ .lg .middle } **Sandbox and security**

    ---

    What a xite page can and cannot do, and how to port an existing web app.

    [:octicons-arrow-right-24: Sandbox model](build/sandbox.md)

-   :material-sitemap-outline:{ .lg .middle } **Internals**

    ---

    Architecture, the peer protocol, EDX distribution and the xID light client.

    [:octicons-arrow-right-24: Architecture](internals/architecture.md)

</div>

## Get involved

EpixNet is open source under the MIT License. The node, the official xites, the libraries and these docs all live in the [EpixZone organization on GitHub](https://github.com/EpixZone).

[Contribute to EpixNet](contributing/index.md){ .md-button }
[Improve these docs](contributing/docs.md){ .md-button }
