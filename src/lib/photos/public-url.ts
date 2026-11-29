// Whether a link is safe for Seeens' server to fetch (#321): a public web
// address, never one on a private network. Used by the photo fetcher.

import { lookup } from "node:dns/promises";
import { isIP } from "node:net";

export type Address = { address: string; family: 4 | 6 };
type Lookup = (host: string) => Promise<{ address: string; family: number }[]>;
const dnsLookup: Lookup = (host) => lookup(host, { all: true });

/**
 * The address to fetch a link from, once it's checked (#380): http(s) on
 * the default ports, to a host that resolves only to public addresses.
 * Null if it isn't one. Connect to this address, not the name: looking the
 * name up again could get a different answer (DNS rebinding).
 */
export async function publicAddress(url: URL, resolve: Lookup = dnsLookup): Promise<Address | null> {
  if (url.protocol !== "https:" && url.protocol !== "http:") return null;
  if (url.port && url.port !== "80" && url.port !== "443") return null;
  if (url.username || url.password) return null;
  const host = url.hostname.replace(/^\[|\]$/g, "");
  if (!host || host === "localhost" || host.endsWith(".localhost") || host.endsWith(".internal")) return null;
  const found = isIP(host) ? [{ address: host, family: isIP(host) }] : await resolve(host).catch(() => []);
  if (!found.length || found.some((a) => isPrivateAddress(a.address))) return null;
  const { address, family } = found[0];
  return { address, family: family === 6 ? 6 : 4 };
}

/** Whether a link is safe to fetch; see publicAddress. */
export async function isPublic(url: URL, resolve?: Lookup): Promise<boolean> {
  return (await publicAddress(url, resolve)) !== null;
}

/** Loopback, private, link-local, carrier-grade NAT, and other non-public ranges. */
export function isPrivateAddress(address: string): boolean {
  const v4 = /^(?:::ffff:)?(\d+)\.(\d+)\.(\d+)\.(\d+)$/i.exec(address);
  if (v4) {
    const [a, b] = [Number(v4[1]), Number(v4[2])];
    return (
      a === 0 ||
      a === 10 ||
      a === 127 ||
      (a === 100 && b >= 64 && b <= 127) ||
      (a === 169 && b === 254) ||
      (a === 172 && b >= 16 && b <= 31) ||
      (a === 192 && b === 168) ||
      (a === 192 && b === 0) ||
      (a === 198 && (b === 18 || b === 19)) ||
      a >= 224
    );
  }
  const v6 = address.toLowerCase();
  return v6 === "::" || v6 === "::1" || /^f[cd]/.test(v6) || /^fe[89ab]/.test(v6) || v6.startsWith("::ffff:");
}
