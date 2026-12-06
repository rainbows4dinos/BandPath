"use client";

import { Component, useEffect, useId, useRef, useState, useTransition, type ReactNode } from "react";
import { createClient } from "@/lib/supabase/client";
import { offline } from "@/lib/offline";
import {
  COPY_MAX,
  ORIGINAL_MAX,
  copy,
  encode,
  hasWebGL,
  isBlank,
  loadImage,
  resetCopier,
  resize,
} from "@/lib/photos/copier";
import { discardUpload, removePhoto, savePhoto } from "@/lib/photos/actions";
import { CONTRAST, EXPOSURE, GRIT, OFFSET, PLATES, SEED, type CopierSettings, type Plate } from "@/lib/photos/settings";

// Add or change a connection's photo (#37). Pick or drop a photo (phones get
// the camera or library), tune the copier, and save. The copier runs here;
// only the resized, EXIF-free original and the copy are uploaded.

export type PhotoProps = {
  connectionId: string;
  workspaceId: string;
  name: string;
  /** Signed links to the current copy and original, if there's a photo. */
  photoUrl: string | null;
  originalUrl: string | null;
  photoPath: string | null;
  originalPath: string | null;
  settings: CopierSettings | null;
  alt: string | null;
  /** Settings for a new photo: the plate follows the status. */
  defaults: CopierSettings;
  /** A Search Images link for finding a photo (#321), if there's something to search for. */
  searchUrl?: string | null;
  /**
   * A connection that isn't saved yet (the Add form): Save Photo hands the
   * encoded files back instead of uploading, and Remove clears them.
   * connectionId and workspaceId aren't used.
   */
  capture?: (photo: CapturedPhoto | null) => void;
};

/** A photo picked before its connection exists, uploaded once it's saved. */
export type CapturedPhoto = {
  original: Blob;
  originalExt: string;
  copy: Blob;
  copyExt: string;
  settings: CopierSettings;
  alt: string;
  /** Object URLs for the thumbnail and for re-copying. */
  copyUrl: string;
  originalUrl: string;
};

/**
 * Uploads a captured photo for a connection that now exists, and points the
 * connection at it. Returns an error message, or null.
 */
export async function uploadCaptured(workspaceId: string, connectionId: string, photo: CapturedPhoto, name: string) {
  const folder = `${workspaceId}/${connectionId}/`;
  const id = crypto.randomUUID();
  const bucket = createClient().storage.from("connection-photos");
  const originalPath = `${folder}${id}-original.${photo.originalExt}`;
  const path = `${folder}${id}.${photo.copyExt}`;
  const uploaded: string[] = [];
  try {
    for (const [p, blob] of [
      [originalPath, photo.original],
      [path, photo.copy],
    ] as const) {
      const { error } = await bucket.upload(p, blob, { contentType: blob.type, upsert: false });
      if (error) throw error;
      uploaded.push(p);
    }
    const result = await savePhoto(connectionId, {
      path,
      originalPath,
      settings: photo.settings,
      alt: photo.alt.trim() || `Photo of ${name}`,
    });
    if (result.error) throw new Error(result.error);
    return null;
  } catch {
    if (uploaded.length) await discardUpload(connectionId, uploaded).catch(() => {});
    return "Couldn't upload the photo.";
  }
}

const PLATE_LABELS: Record<Plate, string> = { none: "None", cyan: "C", magenta: "M", yellow: "Y" };
const PLATE_NAMES: Record<Plate, string> = { none: "No ink plate", cyan: "Cyan", magenta: "Magenta", yellow: "Yellow" };

export function PhotoCopier(props: PhotoProps & { open: boolean; onClose: () => void }) {
  const { open, onClose } = props;
  const dialog = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    const d = dialog.current;
    if (!d) return;
    if (open && !d.open) d.showModal();
    if (!open && d.open) d.close();
  }, [open]);

  return (
    <dialog
      ref={dialog}
      className="dialog window"
      aria-labelledby="copier-title"
      onClose={onClose}
      onClick={(e) => {
        // A click on the backdrop (the dialog itself, outside its box) closes it.
        if (e.target === e.currentTarget) e.currentTarget.close();
      }}
    >
      {open ? (
        <CopierBoundary onClose={() => dialog.current?.close()}>
          <CopierBody {...props} />
        </CopierBoundary>
      ) : null}
    </dialog>
  );
}

// If the copier fails (#415), it says so inside its own window, and the page
// behind it (on Add, everything typed so far) stays as it was. Without this,
// an error in the copier took the whole page to "That didn't load."
class CopierBoundary extends Component<{ children: ReactNode; onClose: () => void }, { failed: boolean }> {
  state = { failed: false };
  static getDerivedStateFromError() {
    return { failed: true };
  }
  componentDidCatch(error: unknown) {
    console.error("Photo Copier error", error);
  }
  render() {
    if (!this.state.failed) return this.props.children;
    return (
      <div className="flex flex-col gap-4 p-4" role="alert">
        <h2 className="display-s">The Photo Copier jammed.</h2>
        <p className="text-muted">Nothing you typed is lost. Close it and try again, or try a different photo.</p>
        <div className="dialog-actions">
          <button type="button" className="button-primary" onClick={this.props.onClose}>
            Close
          </button>
        </div>
      </div>
    );
  }
}

function CopierBody({
  connectionId,
  workspaceId,
  name,
  originalUrl,
  photoPath,
  originalPath,
  settings: saved,
  alt: savedAlt,
  defaults,
  capture,
  searchUrl,
  onClose,
}: PhotoProps & { onClose: () => void }) {
  const ids = useId();
  const fileInput = useRef<HTMLInputElement>(null);
  const preview = useRef<HTMLCanvasElement>(null);
  const plain = useRef<HTMLCanvasElement>(null);

  const [original, setOriginal] = useState<HTMLCanvasElement | null>(null);
  const [source, setSource] = useState<HTMLCanvasElement | null>(null);
  const [fileChanged, setFileChanged] = useState(false);
  const [settings, setSettings] = useState<CopierSettings>(saved ?? defaults);
  // Before the connection is saved, a blank alt becomes "Photo of <name>" on upload.
  const [alt, setAlt] = useState(savedAlt ?? (capture ? "" : `Photo of ${name}`));
  const [showOriginal, setShowOriginal] = useState(false);
  const [loading, setLoading] = useState(Boolean(originalUrl));
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [pending, startTransition] = useTransition();
  const [webgl] = useState(() => hasWebGL());

  // Re-copying: start from the kept original.
  useEffect(() => {
    if (!originalUrl) return;
    let live = true;
    (async () => {
      try {
        const res = await fetch(originalUrl);
        if (!res.ok) throw new Error();
        const canvas = await loadImage(await res.blob(), ORIGINAL_MAX);
        if (!live) return;
        setOriginal(canvas);
        setSource(resize(canvas, COPY_MAX));
      } catch {
        if (live) setError("Couldn't load the original. Pick the photo again to re-copy it.");
      } finally {
        if (live) setLoading(false);
      }
    })();
    return () => {
      live = false;
    };
  }, [originalUrl]);

  // Run the copier whenever the photo or a setting changes.
  useEffect(() => {
    if (!source || !preview.current) return;
    runCopy(source, preview.current, settings);
  }, [source, settings]);
  useEffect(() => {
    const c = plain.current;
    if (!source || !c) return;
    c.width = source.width;
    c.height = source.height;
    c.getContext("2d")!.drawImage(source, 0, 0);
  }, [source, showOriginal]);

  async function pick(file: File | undefined) {
    if (!file) return;
    setError("");
    if (!file.type.startsWith("image/")) {
      setError("That isn't a photo. Try a JPEG, PNG, or WebP.");
      return;
    }
    try {
      const canvas = await loadImage(file, ORIGINAL_MAX);
      setOriginal(canvas);
      setSource(resize(canvas, COPY_MAX));
      setFileChanged(true);
      setMessage("Photo loaded. Tune the copy, then save.");
    } catch {
      setError("Couldn't open that photo. Try a JPEG, PNG, or WebP.");
    }
  }

  // A photo from a link (#321): Copy Image Address, a dragged-in image, or a
  // pasted address. Seeens fetches it, since a page can't read another
  // site's image; data: links (some image search thumbnails) load here.
  async function pickUrl(raw: string) {
    let url = raw.trim().split(/\s/)[0];
    // An image search result's page link: the image's own address is inside it.
    try {
      const u = new URL(url);
      const inner = /(^|\.)google\.[a-z.]+$/.test(u.hostname) ? u.searchParams.get("imgurl") : null;
      if (inner) url = inner;
    } catch {}
    if (!/^(https?:|data:image\/)/i.test(url)) return false;
    setError("");
    setMessage("Getting the photo…");
    try {
      const res = url.startsWith("data:")
        ? await fetch(url)
        : await fetch(`/api/photo-fetch?url=${encodeURIComponent(url)}`);
      if (!res.ok) throw new Error((await res.text().catch(() => "")) || "Couldn't get that photo.");
      const blob = await res.blob();
      await pick(new File([blob], "photo", { type: blob.type }));
    } catch (e) {
      setMessage("");
      const text = e instanceof Error && e.message.length < 120 ? e.message : "";
      setError(`${text || "Couldn't get that photo."} Try saving it and choosing the file instead.`);
    }
    return true;
  }

  // Paste (#321): a screenshot or a copied image, or a copied image address.
  // Typing in a field pastes text there as usual.
  useEffect(() => {
    const onPaste = (e: ClipboardEvent) => {
      const file = [...(e.clipboardData?.items ?? [])].find((i) => i.kind === "file" && i.type.startsWith("image/"));
      if (file) {
        e.preventDefault();
        pick(file.getAsFile() ?? undefined);
        return;
      }
      const t = e.target as HTMLElement | null;
      if (t?.closest("input, textarea, [contenteditable]")) return;
      const text = e.clipboardData?.getData("text/plain") ?? "";
      if (/^\s*(https?:|data:image\/)/i.test(text)) {
        e.preventDefault();
        pickUrl(text);
      }
    };
    document.addEventListener("paste", onPaste);
    return () => document.removeEventListener("paste", onPaste);
  });

  const set = <K extends keyof CopierSettings>(key: K, value: CopierSettings[K]) =>
    setSettings((s) => ({ ...s, [key]: value }));

  function save() {
    if (!original || !source || !preview.current) return;
    setError("");
    if (capture) {
      startTransition(async () => {
        try {
          capture(await capturePhoto(original, preview.current!, source, settings, alt));
          onClose();
        } catch (e) {
          setError(
            e instanceof Error && e.message.startsWith("Couldn") ? e.message : "Couldn't make the copy. Try again.",
          );
        }
      });
      return;
    }
    startTransition(async () => {
      try {
        await uploadPhoto({
          connectionId,
          folder: `${workspaceId}/${connectionId}/`,
          original,
          copyCanvas: preview.current!,
          source,
          settings,
          alt,
          originalPath: fileChanged || !originalPath ? null : originalPath,
          onStep: setMessage,
        });
        setMessage("Photo saved.");
        onClose();
      } catch (e) {
        setMessage("");
        setError(
          e instanceof Error && e.message.startsWith("Couldn") ? e.message : "Couldn't save the photo. Try again.",
        );
      }
    });
  }

  function remove() {
    if (capture) {
      capture(null);
      onClose();
      return;
    }
    startTransition(async () => {
      setError("");
      const result = await removePhoto(connectionId).catch(offline({ error: "Couldn't reach Seeens. Try again." }));
      if (result.error) setError(result.error);
      else onClose();
    });
  }

  const hasPhoto = Boolean(photoPath);

  return (
    <div className="flex flex-col">
      <div className="dialog-title">
        <h2 id="copier-title">The Photo Copier · {name}</h2>
        <button type="button" className="dialog-close" onClick={onClose} aria-label="Close">
          ×
        </button>
      </div>

      <div className="copier">
        <CopierStage
          preview={preview}
          plain={plain}
          source={source}
          showOriginal={showOriginal}
          name={name}
          loading={loading}
          searchUrl={searchUrl}
          onChoose={() => fileInput.current?.click()}
          onFile={pick}
          onLink={pickUrl}
        />

        <CopierControls
          ids={ids}
          settings={settings}
          set={set}
          ready={Boolean(source)}
          webgl={webgl}
          showOriginal={showOriginal}
          onShowOriginal={setShowOriginal}
          fileInput={fileInput}
          onFile={pick}
          searchUrl={searchUrl}
          alt={alt}
          onAlt={setAlt}
        />
      </div>

      <CopierActions
        canSave={Boolean(source)}
        pending={pending}
        onSave={save}
        onClose={onClose}
        error={error}
        message={message}
        hasPhoto={hasPhoto}
        onRemove={remove}
      />
    </div>
  );
}

// Where the photo is: the copy (or the original) on a canvas, or a way to
// pick one. Drop a file or an image from another tab (#321).
function CopierStage({
  preview,
  plain,
  source,
  showOriginal,
  name,
  loading,
  searchUrl,
  onChoose,
  onFile,
  onLink,
}: {
  preview: React.RefObject<HTMLCanvasElement | null>;
  plain: React.RefObject<HTMLCanvasElement | null>;
  source: HTMLCanvasElement | null;
  showOriginal: boolean;
  name: string;
  loading: boolean;
  searchUrl?: string | null;
  onChoose: () => void;
  onFile: (file: File) => void;
  onLink: (link: string) => void;
}) {
  const [dragging, setDragging] = useState(false);
  return (
    <div
      className="copier-stage"
      data-dragging={dragging || undefined}
      onDragOver={(e) => {
        e.preventDefault();
        setDragging(true);
      }}
      onDragLeave={() => setDragging(false)}
      onDrop={(e) => {
        e.preventDefault();
        setDragging(false);
        // A file, or an image dragged in from another tab (#321).
        const file = e.dataTransfer.files[0];
        if (file) return void onFile(file);
        const link = e.dataTransfer.getData("text/uri-list") || e.dataTransfer.getData("text/plain");
        if (link) onLink(link);
      }}
    >
      {source ? (
        <>
          <canvas
            ref={preview}
            className="copier-canvas"
            hidden={showOriginal}
            role="img"
            aria-label={`Copy of the photo of ${name}`}
          />
          <canvas
            ref={plain}
            className="copier-canvas"
            hidden={!showOriginal}
            role="img"
            aria-label={`Original photo of ${name}`}
          />
        </>
      ) : (
        <div className="copier-empty">
          {loading ? (
            <p className="text-muted">Loading the photo…</p>
          ) : (
            <>
              <button type="button" className="button-primary" onClick={onChoose}>
                Choose a Photo
              </button>
              <p className="text-sm text-muted max-sm:hidden">
                or drop one here. Paste a screenshot or an image link with <kbd>{isMac() ? "⌘V" : "Ctrl+V"}</kbd>.
              </p>
              {searchUrl ? (
                <a href={searchUrl} target="_blank" rel="noopener noreferrer" className="link text-sm">
                  Search Images
                </a>
              ) : null}
            </>
          )}
        </div>
      )}
      <p className="caption text-muted">
        Photos of people: press shots, or ones taken with their OK. Location data is removed before upload.
        <br />
        Not AI, just a shader effect.
      </p>
    </div>
  );
}

// The copier's settings, the photo pickers, and the description.
function CopierControls({
  ids,
  settings,
  set,
  ready,
  webgl,
  showOriginal,
  onShowOriginal,
  fileInput,
  onFile,
  searchUrl,
  alt,
  onAlt,
}: {
  ids: string;
  settings: CopierSettings;
  set: <K extends keyof CopierSettings>(key: K, value: CopierSettings[K]) => void;
  /** A photo is loaded. */
  ready: boolean;
  webgl: boolean;
  showOriginal: boolean;
  onShowOriginal: (on: boolean) => void;
  fileInput: React.RefObject<HTMLInputElement | null>;
  onFile: (file: File | undefined) => void;
  searchUrl?: string | null;
  alt: string;
  onAlt: (alt: string) => void;
}) {
  return (
    <div className="copier-controls">
      <Slider
        id={`${ids}-exposure`}
        label="Lighter / Darker"
        readout={
          <>
            {settings.exposure > 0 ? "+" : ""}
            {settings.exposure.toFixed(2)}
          </>
        }
        range={EXPOSURE}
        value={settings.exposure}
        disabled={!ready}
        valueText={
          settings.exposure === 0
            ? "Normal"
            : `${Math.abs(settings.exposure).toFixed(2)} ${settings.exposure > 0 ? "lighter" : "darker"}`
        }
        hint="Logos and colored artwork usually want it lighter."
        onChange={(v) => set("exposure", v)}
      />

      <Slider
        id={`${ids}-contrast`}
        label="Contrast"
        readout={settings.contrast.toFixed(1)}
        range={CONTRAST}
        value={settings.contrast}
        disabled={!ready}
        onChange={(v) => set("contrast", v)}
      />

      <Slider
        id={`${ids}-grit`}
        label="Toner grit"
        readout={settings.grit.toFixed(2)}
        range={GRIT}
        value={settings.grit}
        disabled={!ready}
        onChange={(v) => set("grit", v)}
      />

      {/* Which grain (was New Grain): slide through them and stop on one you like. */}
      <Slider
        id={`${ids}-seed`}
        label="Grain"
        readout={<>No. {settings.seed % 1000}</>}
        range={SEED}
        value={settings.seed % 1000}
        disabled={!ready || !webgl}
        valueText={`Grain number ${settings.seed % 1000}`}
        onChange={(v) => set("seed", v)}
      />

      <fieldset className="flex flex-col gap-1" disabled={!ready}>
        <legend className="label pb-1">Ink plate</legend>
        <div className="segmented segmented-radio">
          {PLATES.map((p) => (
            <label key={p} title={PLATE_NAMES[p]}>
              <input
                type="radio"
                name={`${ids}-plate`}
                value={p}
                checked={settings.plate === p}
                onChange={() => set("plate", p)}
              />
              {p === "none" ? null : <span className={`plate-chip plate-${p}`} aria-hidden="true" />}
              <span aria-hidden={p === "none" ? undefined : "true"}>{PLATE_LABELS[p]}</span>
              {p === "none" ? null : <span className="sr-only">{PLATE_NAMES[p]}</span>}
            </label>
          ))}
        </div>
      </fieldset>

      <Slider
        id={`${ids}-offset`}
        label="Plate offset"
        readout={<>{settings.offset} px</>}
        range={OFFSET}
        value={settings.offset}
        disabled={!ready || settings.plate === "none"}
        hint="How far the ink plate slips. At 0 it hides under the black."
        onChange={(v) => set("offset", v)}
      />

      <label className="flex items-center gap-2 text-sm">
        <input
          type="checkbox"
          checked={showOriginal}
          disabled={!ready}
          onChange={(e) => onShowOriginal(e.target.checked)}
        />
        Show original
      </label>

      <div className="flex flex-wrap gap-2">
        <button type="button" className="button-secondary" onClick={() => fileInput.current?.click()}>
          {ready ? "Different Photo" : "Choose a Photo"}
        </button>
        {ready && searchUrl ? (
          <a href={searchUrl} target="_blank" rel="noopener noreferrer" className="button-secondary">
            Search Images
          </a>
        ) : null}
        <input
          ref={fileInput}
          type="file"
          accept="image/*"
          className="sr-only"
          tabIndex={-1}
          aria-hidden="true"
          onChange={(e) => {
            onFile(e.target.files?.[0]);
            e.target.value = "";
          }}
        />
      </div>

      {webgl ? null : (
        <p className="text-sm text-muted">
          This browser can&rsquo;t run the Photo Copier, so photos get a plain black-and-white look.
        </p>
      )}

      <div className="flex flex-col gap-1">
        <label htmlFor={`${ids}-alt`} className="label">
          Description
        </label>
        <input
          id={`${ids}-alt`}
          className="field"
          value={alt}
          maxLength={300}
          onChange={(e) => onAlt(e.target.value)}
          aria-describedby={`${ids}-alt-hint`}
        />
        <p id={`${ids}-alt-hint`} className="text-sm text-muted">
          Read out by screen readers.
        </p>
      </div>
    </div>
  );
}

// One setting as a slider, with its value beside the label.
function Slider({
  id,
  label,
  readout,
  range,
  value,
  disabled,
  valueText,
  hint,
  onChange,
}: {
  id: string;
  label: string;
  readout: React.ReactNode;
  range: { min: number; max: number; step: number };
  value: number;
  disabled: boolean;
  valueText?: string;
  hint?: string;
  onChange: (value: number) => void;
}) {
  return (
    <div className="flex flex-col gap-1">
      <div className="flex justify-between">
        <label htmlFor={id} className="label">
          {label}
        </label>
        <output htmlFor={id} className="label tabular-nums">
          {readout}
        </output>
      </div>
      <input
        id={id}
        type="range"
        className="range"
        {...range}
        value={value}
        disabled={disabled}
        aria-describedby={hint ? `${id}-hint` : undefined}
        aria-valuetext={valueText}
        onChange={(e) => onChange(Number(e.target.value))}
      />
      {hint ? (
        <p id={`${id}-hint`} className="text-sm text-muted">
          {hint}
        </p>
      ) : null}
    </div>
  );
}

// Save, Cancel, how it's going, and Remove Photo (asks first).
function CopierActions({
  canSave,
  pending,
  onSave,
  onClose,
  error,
  message,
  hasPhoto,
  onRemove,
}: {
  canSave: boolean;
  pending: boolean;
  onSave: () => void;
  onClose: () => void;
  error: string;
  message: string;
  hasPhoto: boolean;
  onRemove: () => void;
}) {
  const [confirmRemove, setConfirmRemove] = useState(false);
  return (
    <div className="dialog-actions">
      <div className="flex flex-wrap items-center gap-3">
        <button type="button" className="button-primary" disabled={!canSave || pending} onClick={onSave}>
          {pending ? "Saving…" : "Save Photo"}
        </button>
        <button type="button" className="button-secondary" onClick={onClose} disabled={pending}>
          Cancel
        </button>
        <p role="status" className="text-sm empty:hidden">
          {error ? <span className="text-error">{error}</span> : message}
        </p>
      </div>
      {hasPhoto ? (
        confirmRemove ? (
          <div className="flex flex-wrap items-center gap-3">
            <span className="text-sm">Remove the photo?</span>
            <button type="button" className="button-secondary" onClick={onRemove} disabled={pending}>
              Remove
            </button>
            <button type="button" className="action-link text-sm" onClick={() => setConfirmRemove(false)}>
              Keep It
            </button>
          </div>
        ) : (
          <button type="button" className="action-link text-sm" onClick={() => setConfirmRemove(true)}>
            Remove Photo
          </button>
        )
      ) : null}
    </div>
  );
}

// For a listing that isn't saved yet: the copy and original as files, to
// upload when the form saves.
async function capturePhoto(
  original: HTMLCanvasElement,
  copyCanvas: HTMLCanvasElement,
  source: HTMLCanvasElement,
  settings: CopierSettings,
  alt: string,
): Promise<CapturedPhoto> {
  if (!runCopy(source, copyCanvas, settings)) throw new Error("Couldn't run the Photo Copier. Try again.");
  const o = await encode(original, 0.85);
  const c = await encode(copyCanvas, 0.9);
  return {
    original: o.blob,
    originalExt: o.ext,
    copy: c.blob,
    copyExt: c.ext,
    settings,
    alt,
    copyUrl: URL.createObjectURL(c.blob),
    originalUrl: URL.createObjectURL(o.blob),
  };
}

// Saving from the copier: the original (only when it's a new photo), then
// a fresh copy, then the connection points at them. Anything uploaded is
// deleted again if a later step fails.
async function uploadPhoto({
  connectionId,
  folder,
  original,
  copyCanvas,
  source,
  settings,
  alt,
  originalPath,
  onStep,
}: {
  connectionId: string;
  folder: string;
  original: HTMLCanvasElement;
  copyCanvas: HTMLCanvasElement;
  source: HTMLCanvasElement;
  settings: CopierSettings;
  alt: string;
  /** The original to keep; null uploads this one. */
  originalPath: string | null;
  onStep: (message: string) => void;
}) {
  const id = crypto.randomUUID();
  const uploaded: string[] = [];
  const bucket = createClient().storage.from("connection-photos");
  try {
    let nextOriginal = originalPath;
    if (!nextOriginal) {
      onStep("Uploading the original…");
      const { blob, ext } = await encode(original, 0.85);
      nextOriginal = `${folder}${id}-original.${ext}`;
      const { error } = await bucket.upload(nextOriginal, blob, { contentType: blob.type, upsert: false });
      if (error) throw error;
      uploaded.push(nextOriginal);
    }
    // Always write a fresh copy: it's small, and saving again repairs a
    // copy that came out wrong (say, blank from a dropped WebGL context).
    onStep("Uploading the copy…");
    // Make sure the canvas holds exactly what's saved, and never save
    // a blank copy: if the copier lost its context, start a fresh one.
    if (!runCopy(source, copyCanvas, settings)) throw new Error("Couldn't run the Photo Copier. Try saving again.");
    const { blob, ext } = await encode(copyCanvas, 0.9);
    const nextPath = `${folder}${id}.${ext}`;
    const { error } = await bucket.upload(nextPath, blob, { contentType: blob.type, upsert: false });
    if (error) throw error;
    uploaded.push(nextPath);
    onStep("Saving…");
    const result = await savePhoto(connectionId, {
      path: nextPath,
      originalPath: nextOriginal,
      settings,
      alt,
    }).catch(offline({ error: "Couldn't reach Seeens. Try again." }));
    if (result.error) throw new Error(result.error);
  } catch (e) {
    if (uploaded.length) await discardUpload(connectionId, uploaded).catch(() => {});
    throw e;
  }
}

// Runs the copier onto the canvas. If it comes out blank (a lost WebGL
// context), starts a fresh copier and tries once more. False: still blank.
function runCopy(source: HTMLCanvasElement, canvas: HTMLCanvasElement, settings: CopierSettings): boolean {
  copy(source, canvas, settings);
  if (isBlank(canvas)) {
    resetCopier();
    copy(source, canvas, settings);
  }
  return !isBlank(canvas);
}

function isMac() {
  return typeof navigator !== "undefined" && /Mac|iPhone|iPad/.test(navigator.platform || navigator.userAgent);
}
