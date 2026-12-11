// Experimental bundled script. Requires explicit sources.read grant.
sylphy.on("app.started", async () => {
  return await sylphy.call("sources.list", {});
});
sylphy.command("demo.inspect", async () => {
  return await sylphy.call("sources.list", {});
});
