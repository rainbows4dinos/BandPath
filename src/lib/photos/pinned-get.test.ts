import { test } from "node:test";
import assert from "node:assert/strict";
import { createServer, type IncomingMessage, type ServerResponse } from "node:http";
import type { AddressInfo } from "node:net";
import { pinnedGet } from "./pinned-get.ts";
import { publicAddress } from "./public-url.ts";

// DNS rebinding (#380): a name that's public when checked and private when
// fetched. The fetch must go where the check said, without asking again.

async function serve(handler: (req: IncomingMessage, res: ServerResponse) => void) {
  const server = createServer(handler);
  await new Promise<void>((r) => server.listen(0, "127.0.0.1", r));
  return { port: (server.address() as AddressInfo).port, close: () => server.close() };
}

test("a lookup that changes its answer is asked once, and its first answer is kept", async () => {
  let calls = 0;
  const rebinding = async () =>
    calls++ === 0 ? [{ address: "93.184.216.34", family: 4 }] : [{ address: "127.0.0.1", family: 4 }];
  const to = await publicAddress(new URL("https://photos.example/p.jpg"), rebinding);
  assert.deepEqual(to, { address: "93.184.216.34", family: 4 });
  assert.equal(calls, 1);
});

test("any private answer and the link is refused", async () => {
  const mixed = async () => [
    { address: "93.184.216.34", family: 4 },
    { address: "10.0.0.5", family: 4 },
  ];
  assert.equal(await publicAddress(new URL("https://photos.example/p.jpg"), mixed), null);
  assert.equal(await publicAddress(new URL("https://photos.example/p.jpg"), async () => []), null);
});

test("the request goes to the pinned address, not wherever the name resolves", async () => {
  let host = "";
  const s = await serve((req, res) => {
    host = req.headers.host ?? "";
    res.writeHead(200, { "content-type": "image/png" }).end("png");
  });
  try {
    // .invalid never resolves (RFC 2606): this only works if nothing looks it up.
    const res = await pinnedGet(new URL(`http://rebind.invalid:${s.port}/p.png`), { address: "127.0.0.1", family: 4 });
    assert.equal(res.status, 200);
    assert.equal(res.header("content-type"), "image/png");
    let body = "";
    for await (const chunk of res.body) body += chunk;
    assert.equal(body, "png");
    assert.equal(host, `rebind.invalid:${s.port}`, "the name still goes in the Host header");
  } finally {
    s.close();
  }
});

test("a response that never finishes is cut off at the deadline", async () => {
  const s = await serve((_req, res) => {
    res.writeHead(200, { "content-type": "image/png" });
    res.write("p"); // and nothing more
  });
  try {
    const res = await pinnedGet(
      new URL(`http://slow.invalid:${s.port}/`),
      { address: "127.0.0.1", family: 4 },
      { timeoutMs: 300 },
    );
    const started = Date.now();
    await assert.rejects(async () => {
      for await (const _ of res.body) void _;
    });
    assert.ok(Date.now() - started < 2_000);
  } finally {
    s.close();
  }
});
