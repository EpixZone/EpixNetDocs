class MySite extends EpixFrame {
  onOpenWebsocket() {
    this.cmd("serverInfo", info => this.log("Server info", info));
    this.cmd("siteInfo", info => {
      this.modified = info?.content?.modified;
    });
    // The watch belongs to this page and resumes itself after a reconnect.
    if (this.messages) return;
    const list = document.getElementById("messages");
    const status = document.getElementById("messages-status");
    this.messages = this.watchDbQuery(
      "SELECT body FROM message ORDER BY added DESC, message_id DESC LIMIT 5",
      rows => {
        list.replaceChildren(...rows.map(row => {
          const item = document.createElement("li");
          item.textContent = row.body;
          return item;
        }));
        status.textContent = rows.length ? "" : "No messages yet.";
      },
      {onError() { status.textContent = "Could not refresh the messages. Check the local database."; }}
    );
  }

  onRequest(cmd, message) {
    if (cmd !== "setSiteInfo") return;
    // Signing the root in another open tab can send a snapshot without
    // a file event. Ignore routine snapshots with the same revision.
    const info = message.params;
    const modified = info?.content?.modified;
    if (modified == null || modified === this.modified) return;
    this.modified = modified;
    if (!info.event) this.messages?.refresh();
  }
}

window.my_site = new MySite();
