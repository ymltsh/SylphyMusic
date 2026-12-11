/// <reference path="../sylphy.d.ts" />
// Entry: register synchronously. Host calls run only in dispatched handlers.
sylphy.command('hello.inspect', async () => {
  const config = await sylphy.call('config.get', {});
  return { message: 'Hello, ' + config.name };
});
