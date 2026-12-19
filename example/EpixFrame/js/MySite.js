class MySite extends EpixFrame {
  onOpenWebsocket() {
    this.cmd("serverInfo", info => this.log("Server info", info));
    this.cmd("siteInfo", info => this.log("Xite info", info));
  }
}

window.my_site = new MySite();
