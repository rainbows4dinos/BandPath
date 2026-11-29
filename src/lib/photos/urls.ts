import { UUID_SOURCE } from "../ids.ts";
export const PHOTO_BUCKET = "connection-photos";

/** Widths the photo route serves besides the full copy: list rows, the page header, cards. */
export const PHOTO_WIDTHS = [160, 320, 640] as const;
export type PhotoWidth = (typeof PHOTO_WIDTHS)[number];
export const isPhotoWidth = (w: number): w is PhotoWidth => (PHOTO_WIDTHS as readonly number[]).includes(w);

// workspace/connection/file, as the copier writes them.
const PATH = new RegExp(`^${UUID_SOURCE}/${UUID_SOURCE}/${UUID_SOURCE}(-original)?\\.(webp|jpg)$`);
export const isPhotoPath = (p: string) => PATH.test(p);

/**
 * Where a smaller copy of a photo is kept (#376), next to it in the same
 * folder, so the same storage policies cover it: `<file>-w320.webp`. The
 * photo route makes each one the first time it's asked for, then serves it
 * from storage.
 */
export function sizedPath(path: string, width: PhotoWidth): string {
  return path.replace(/\.(webp|jpg)$/, `-w${width}.webp`);
}

/** These photo files and their smaller copies, for deleting them together. */
export function withSizes(paths: string[]): string[] {
  return paths.flatMap((p) => (isPhotoPath(p) ? [p, ...PHOTO_WIDTHS.map((w) => sizedPath(p, w))] : [p]));
}

/**
 * A stored photo's address on this site (/api/photos/…), stable for as long as
 * the photo is, so the browser caches it. Optionally a smaller copy.
 */
export function photoUrl(path: string | null | undefined, width?: PhotoWidth): string | null {
  if (!path || !isPhotoPath(path)) return null;
  return `/api/photos/${path}${width ? `?w=${width}` : ""}`;
}

/** srcset for a photo shown at several sizes (cards). */
export function photoSrcSet(path: string | null | undefined): string | undefined {
  const base = photoUrl(path);
  return base ? `${base}?w=320 320w, ${base}?w=640 640w, ${base} 800w` : undefined;
}
