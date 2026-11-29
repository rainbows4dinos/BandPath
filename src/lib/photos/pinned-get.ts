// A GET to an address already checked (#380). The name stays on the
// request, for the Host header and TLS (the certificate is still checked
// against the name), but nothing looks the name up again: the connection
// goes to `to`. No redirects followed; the caller checks each hop.

import http from "node:http";
import https from "node:https";
import type { LookupFunction } from "node:net";
import type { Readable } from "node:stream";
import type { Address } from "./public-url.ts";

export type PinnedResponse = {
  status: number;
  header: (name: string) => string | null;
  body: Readable;
};

export function pinnedGet(
  url: URL,
  to: Address,
  { headers = {}, timeoutMs = 10_000 }: { headers?: Record<string, string>; timeoutMs?: number } = {},
): Promise<PinnedResponse> {
  // Every lookup the connection makes gets the checked address.
  const lookup: LookupFunction = (_host, options, done) => {
    if (options?.all) (done as (e: null, a: { address: string; family: number }[]) => void)(null, [to]);
    else done(null, to.address, to.family);
  };
  const client = url.protocol === "https:" ? https : http;
  return new Promise((resolve, reject) => {
    // The whole request, body included, gets timeoutMs; a slow trickle
    // doesn't keep it open.
    const deadline = setTimeout(() => req.destroy(new Error("timed out")), timeoutMs);
    const req = client.get(url, { headers, lookup, timeout: timeoutMs }, (res) => {
      res.on("close", () => clearTimeout(deadline));
      resolve({
        status: res.statusCode ?? 0,
        header: (name) => {
          const v = res.headers[name.toLowerCase()];
          return Array.isArray(v) ? v.join(", ") : (v ?? null);
        },
        body: res,
      });
    });
    req.on("timeout", () => req.destroy(new Error("timed out")));
    req.on("error", (e) => {
      clearTimeout(deadline);
      reject(e);
    });
  });
}
