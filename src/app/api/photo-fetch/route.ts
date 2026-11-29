import type { Readable } from "node:stream";
import { publicAddress } from "@/lib/photos/public-url";
import { pinnedGet } from "@/lib/photos/pinned-get";
import { getMembership } from "@/lib/auth/dal";
import { createClient } from "@/lib/supabase/server";
import { PRIVATE_HEADERS, fail } from "@/lib/http";

// Import photos (#321): browsers won't let a page read an image from another
// site, so this fetches one for the import page, which then runs it through
// the copier like any upload. Band members only; public web images only
// (never a private network address), at most 4 MB, nothing cached or logged.

// Under Vercel's 4.5 MB response limit.
const MAX_BYTES = 4 * 1024 * 1024;
const MAX_REDIRECTS = 3;
const IMAGE = /^image\/(jpeg|png|webp|gif|avif)$/;

export async function GET(request: Request) {
  const supabase = await createClient();
  const { data } = await supabase.auth.getClaims();
  if (!data?.claims?.sub) return fail(401, "Sign in first.");
  if (!(await getMembership().catch(() => null))) return fail(403, "Only band members can add photos.");

  let url: URL;
  try {
    url = new URL(new URL(request.url).searchParams.get("url") ?? "");
  } catch {
    return fail(400, "That isn't a link.");
  }

  try {
    for (let hop = 0; hop <= MAX_REDIRECTS; hop++) {
      // Checked, then fetched from that same address (#380), every hop.
      const to = await publicAddress(url);
      if (!to) return fail(400, "That link isn't a public web address.");
      const res = await pinnedGet(url, to, {
        // Uncompressed: unlike fetch, this doesn't unzip a gzipped reply.
        headers: { "user-agent": "Seeens (+https://www.seeens.com)", accept: "image/*", "accept-encoding": "identity" },
        timeoutMs: 10_000,
      });
      const next = res.status >= 300 && res.status < 400 ? res.header("location") : null;
      if (next) {
        res.body.destroy();
        url = new URL(next, url);
        continue;
      }
      const done = (status: number, message: string) => (res.body.destroy(), fail(status, message));
      if (res.status < 200 || res.status >= 300) return done(502, "Couldn't get that photo.");
      const type = (res.header("content-type") ?? "").split(";")[0].trim().toLowerCase();
      if (!IMAGE.test(type)) return done(415, "That link isn't a photo.");
      if (Number(res.header("content-length") ?? 0) > MAX_BYTES) return done(413, "That photo is too big.");
      const bytes = await readCapped(res.body);
      if (!bytes) return fail(413, "That photo is too big.");
      return new Response(bytes, { headers: { ...PRIVATE_HEADERS, "Content-Type": type } });
    }
    return fail(502, "That link redirects too many times.");
  } catch {
    return fail(502, "Couldn't get that photo.");
  }
}

async function readCapped(body: Readable): Promise<Uint8Array<ArrayBuffer> | null> {
  const chunks: Uint8Array[] = [];
  let size = 0;
  for await (const chunk of body as AsyncIterable<Uint8Array>) {
    size += chunk.byteLength;
    if (size > MAX_BYTES) {
      body.destroy();
      return null;
    }
    chunks.push(chunk);
  }
  const out = new Uint8Array(new ArrayBuffer(size));
  let at = 0;
  for (const c of chunks) {
    out.set(c, at);
    at += c.byteLength;
  }
  return out;
}
