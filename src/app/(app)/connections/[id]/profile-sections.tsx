import { Suspense } from "react";
import { LookingTag } from "@/components/looking-tag";
import Link from "next/link";
import { catalogNo } from "@/lib/connections/card";
import { NextActionPanel } from "@/components/next-action-panel";
import { AutosaveForm, SaveStatus } from "@/components/profile/autosave";
import { ProfilePanel } from "@/components/profile/panel";
import { BasicInfoFields } from "@/components/profile/basic-info";
import { FormError, VenueDetailFields } from "@/components/profile/fields";
import { Field } from "@/components/form-field";
import { noAutofill } from "@/lib/no-autofill";
import { listSceneOptions } from "@/lib/scenes/queries";
import { OutreachPanel } from "@/components/outreach-panel";
import { DateLines } from "@/components/date-line";
import { toFormValues } from "@/lib/connections/queries";
import { INSTRUMENTS, playsAll } from "@/lib/affiliations/instruments";
import { isStale, readVenueDetails, venueLine, venueTypeLabels } from "@/lib/connections/venue-details";
import { statusLabel, historyLine, formatDate, formatType } from "@/lib/connections/labels";
import { linksPanelProps } from "@/lib/affiliations/rows";
import { imageSearchUrl } from "@/lib/photos/search";
import { SECTION_ORDER } from "@/lib/affiliations/options";
import { ArchiveControl } from "@/components/archive-control";
import { NotActive } from "@/components/not-active";
import { MergeWith } from "@/components/merge-with";
import { MergedNotice } from "@/components/merged-notice";
import { loadUndoableMerge } from "@/lib/connections/merge";
import { namesMatch } from "@/lib/connections/duplicates";
import { LinksPanel } from "@/components/links-panel";
import { QuickStatus } from "@/components/quick-status";
import { PhotoPanel } from "@/components/photo-panel";
import { photoUrl } from "@/lib/photos/urls";
import { defaultSettings, readSettings } from "@/lib/photos/settings";
import type { ConnectionDetail } from "@/lib/connections/queries";
import type { ListingClaim } from "@/lib/connections/claim";
import type { PlayedOffer } from "@/lib/connections/played-together";

// The sections of your own listing's page (#126, #378), top to bottom. The
// page loads everything and decides which ones show; these just draw them.

type Detail = ConnectionDetail;
type C = Detail["connection"];
type Values = ReturnType<typeof toFormValues>;

/** Photo, name, where things stand, tags, what they play, scenes. */
export function ProfileHeader({
  c,
  workspaceId,
  place,
  lastOutreach,
  nextAction,
  today,
  tz,
  ours,
  isYou,
  account,
  claim,
  isLabelMateWithUs,
  ourLabel,
  onRoster,
  sharedWithUs,
  plays,
}: {
  c: C;
  workspaceId: string;
  place: string | null;
  lastOutreach: Detail["outreach"][number] | undefined;
  nextAction: Detail["nextAction"];
  today: string;
  tz: string;
  ours: boolean;
  isYou: boolean;
  account: { userId: string; displayName: string } | undefined;
  claim: ListingClaim | null;
  isLabelMateWithUs: boolean;
  ourLabel: boolean;
  onRoster: boolean;
  sharedWithUs: string[];
  plays: ReturnType<typeof playsAll>;
}) {
  return (
    <header className="flex items-start gap-4">
      <PhotoPanel
        connectionId={c.id}
        workspaceId={workspaceId}
        name={c.name}
        photoUrl={photoUrl(c.photo_path, 320)}
        originalUrl={photoUrl(c.photo_original_path)}
        photoPath={c.photo_path}
        originalPath={c.photo_original_path}
        settings={readSettings(c.photo_settings)}
        alt={c.photo_alt}
        defaults={defaultSettings(c.status, ours)}
        searchUrl={imageSearchUrl({ ...c, town: c.localities?.name })}
      />
      <div className="flex min-w-0 flex-1 flex-col gap-2">
        {/* The name, and how saving is going where Edit Profile used to be. */}
        <div className="flex flex-wrap items-baseline justify-between gap-3">
          <h1 id="profile-name" className="min-w-0 display-l sm:display-xl break-words">
            {c.name}
          </h1>
          <SaveStatus />
        </div>
        <p className="text-muted">{[formatType(c), place, catalogNo(c)].filter(Boolean).join(" · ")}</p>
        {/* Where things stand in time: the latest outreach and the next plan. */}
        <DateLines lastOutreach={lastOutreach} nextAction={nextAction} today={today} />
        <div className="flex flex-wrap gap-2 pt-1 empty:hidden">
          {c.inactive_since ? (
            <span className="tag font-semibold">Not Active since {formatMonth(c.inactive_since, tz)}</span>
          ) : null}
          {ours ? <span className="tag font-semibold">This is us</span> : null}
          {isYou ? (
            <span className="tag font-semibold">This is you</span>
          ) : account ? (
            <span className="tag">Uses Seeens</span>
          ) : null}
          {claim?.joined && !claim.mine ? <span className="tag">Uses Seeens</span> : null}
          {c.kind === "group" && c.group_type === "band" ? (
            <Suspense fallback={null}>
              <LookingTag id={c.id} timeZone={tz} />
            </Suspense>
          ) : null}
          {isLabelMateWithUs ? <span className="tag">Label mate</span> : null}
          {ourLabel ? <span className="tag font-semibold">Our label</span> : null}
          {onRoster ? <span className="tag font-semibold">On Our Roster</span> : null}
          {sharedWithUs.length ? <span className="tag">Shares a member with us: {sharedWithUs.join(", ")}</span> : null}
        </div>
        {plays.length ? (
          <p className="text-sm">
            <span className="text-muted">Plays: </span>
            {plays.map((i, n) => (
              <span key={i}>
                {n ? ", " : null}
                <Link href={`/directory?type=people&plays=${i}`} className="link">
                  {INSTRUMENTS[i]}
                </Link>
              </span>
            ))}
          </p>
        ) : null}
        {c.scenes.length ? (
          <p className="text-sm">
            <span className="text-muted">Scenes: </span>
            {c.scenes.map((s, i) => (
              <span key={s.id}>
                {i ? ", " : null}
                <Link href={`/directory?scene=${s.id}`} className="link">
                  {s.name}
                </Link>
              </span>
            ))}
          </p>
        ) : null}
      </div>
    </header>
  );
}

/** Basic Info, and the status with its history (not on your own band). */
export function BasicInfoPanel({
  c,
  place,
  ours,
  values,
  sceneOptions,
  playedOffer,
  statusHistory,
  tz,
}: {
  c: C;
  place: string | null;
  ours: boolean;
  values: Values;
  sceneOptions: Awaited<ReturnType<typeof listSceneOptions>>;
  playedOffer: PlayedOffer | null;
  statusHistory: Detail["statusHistory"];
  tz: string;
}) {
  return (
    <ProfilePanel
      id="basic"
      title="Basic Info"
      summary={[formatType(c), place, ours ? null : statusLabel(c.status, c)].filter(Boolean).join(" · ")}
    >
      <AutosaveForm connectionId={c.id}>
        <BasicInfoFields values={values} scenes={sceneOptions} />
        <FormError />
      </AutosaveForm>
      {/* Status is how we relate to others; it doesn't apply to us. */}
      {ours ? null : (
        <div className="flex flex-col gap-2 pt-5">
          <QuickStatus
            id={c.id}
            initial={{
              status: c.status,
              playedTogether: c.played_together,
            }}
            type={{
              kind: c.kind,
              group_type: c.group_type,
              person_roles: c.person_roles,
            }}
            initialOffer={playedOffer}
          />
          {statusHistory.length > 1 ? (
            <details className="text-sm">
              <summary className="cursor-pointer text-muted">Status history</summary>
              <ol className="flex flex-col gap-1 pt-2">
                {statusHistory.map((h, i) => (
                  <li key={h.id}>
                    {historyLine(h, c, i === statusHistory.length - 1 ? "Added as" : "Set to")}
                    <span className="text-muted">
                      {" · "}
                      {[formatDate(h.changed_at, tz), h.by].filter(Boolean).join(" · ")}
                    </span>
                  </li>
                ))}
              </ol>
            </details>
          ) : null}
        </div>
      )}
    </ProfilePanel>
  );
}

/** A venue's details (#48), with a nudge when they're old. */
export function VenuePanel({
  id,
  venueDetails,
  values,
  today,
  tz,
}: {
  id: string;
  venueDetails: ReturnType<typeof readVenueDetails>;
  values: Values["venue"];
  today: string;
  tz: string;
}) {
  return (
    <ProfilePanel
      id="venue"
      title="Venue Details"
      summary={[venueTypeLabels(venueDetails).join(", "), venueLine(venueDetails)].filter(Boolean).join(" · ")}
    >
      <AutosaveForm connectionId={id}>
        <VenueDetailFields values={values} />
        <FormError />
      </AutosaveForm>
      {isStale(venueDetails.checked_on, today) ? (
        <p className="pt-4 text-sm text-muted">
          Details checked {formatMonth(venueDetails.checked_on!, tz)}. Worth a look.
        </p>
      ) : null}
    </ProfilePanel>
  );
}

/** The next action, earlier plans, and the outreach log. */
export function ActivityPanel({
  id,
  nextAction,
  detail,
  me,
  today,
  tz,
}: {
  id: string;
  nextAction: Detail["nextAction"];
  detail: Detail;
  me: string;
  today: string;
  tz: string;
}) {
  return (
    <ProfilePanel id="activity" title="Activity" summary={nextAction ? nextAction.description : "Nothing planned"}>
      <div className="flex flex-col gap-6">
        <section aria-labelledby="next-heading" className="flex flex-col gap-2">
          <h2 id="next-heading" className="label text-muted">
            Next action
          </h2>
          <NextActionPanel connectionId={id} current={nextAction} members={detail.members} me={me} today={today} />
          {detail.pastPlans.length ? (
            <details className="text-sm">
              <summary className="cursor-pointer text-muted">Earlier plans</summary>
              <ul className="flex flex-col gap-1 pt-2">
                {detail.pastPlans.map((p) => (
                  <li key={p.id}>
                    {p.description}
                    <span className="text-muted">
                      {" · "}
                      {p.status === "done" ? "done" : "dropped"}
                      {p.closed_at ? ` ${formatDate(p.closed_at, tz)}` : ""}
                    </span>
                  </li>
                ))}
              </ul>
            </details>
          ) : null}
        </section>
        <section aria-labelledby="log-heading" className="flex flex-col gap-2">
          <h2 id="log-heading" className="label text-muted">
            Outreach log
          </h2>
          <OutreachPanel connectionId={id} entries={detail.outreach} me={me} today={today} />
        </section>
      </div>
    </ProfilePanel>
  );
}

/** Members, bands, labels and the rest; label mates for a band. */
export function ConnectionsPanel({
  band,
  links,
  usesSeeens,
  labelMates,
}: {
  band: boolean;
  links: ReturnType<typeof linksPanelProps>;
  usesSeeens: string[] | undefined;
  labelMates: Detail["labelMates"];
}) {
  return (
    <ProfilePanel
      id="connections"
      title={band ? "Members & Connections" : "Connections"}
      summary={connectionsSummary(links.rows) || "None yet"}
    >
      <div className="flex flex-col gap-6">
        <LinksPanel {...links} heading={false} usesSeeens={usesSeeens} />
        {band && labelMates.length ? (
          <section aria-labelledby="mates-heading" className="flex flex-col gap-1">
            <h2 id="mates-heading" className="label text-muted">
              Label mates
            </h2>
            <ul className="flex flex-col gap-1">
              {labelMates.map((m) => (
                <li key={m.id}>
                  <Link href={`/connections/${m.id}`} className="link">
                    {m.name}
                  </Link>
                  {m.is_us ? <span className="text-muted"> (us)</span> : null}
                  {m.catalog ? <span className="text-xs text-muted whitespace-nowrap"> {m.catalog}</span> : null}
                </li>
              ))}
            </ul>
          </section>
        ) : null}
      </div>
    </ProfilePanel>
  );
}

export function NotesPanel({ c, values }: { c: C; values: Values }) {
  return (
    <ProfilePanel id="notes" title="Notes" summary={c.notes ? c.notes.split("\n")[0] : null}>
      <AutosaveForm connectionId={c.id} className="flex flex-col gap-5">
        <Field
          id="p-can_help_with"
          label="Can Help With"
          hint="Separate with commas, like: music videos, DJ sets, gear."
        >
          <input
            {...noAutofill}
            id="p-can_help_with"
            name="can_help_with"
            defaultValue={values.canHelpWith}
            className="field"
            aria-describedby="p-can_help_with-hint"
          />
        </Field>
        <Field id="p-notes" label="Notes">
          <textarea
            {...noAutofill}
            id="p-notes"
            name="notes"
            rows={5}
            maxLength={10000}
            defaultValue={values.notes}
            className="field"
          />
        </Field>
        <FormError />
      </AutosaveForm>
    </ProfilePanel>
  );
}

/** When it was added and fixed, the quiet merge line, and Merge, Archive, Not Active. */
export function ProfileFooter({
  c,
  detail,
  tz,
  lastMerge,
  merged,
  archived,
}: {
  c: C;
  detail: Detail;
  tz: string;
  lastMerge: Awaited<ReturnType<typeof loadUndoableMerge>>;
  merged: string | string[] | undefined;
  archived: boolean;
}) {
  return (
    <footer className="flex flex-col gap-4 rule-top pt-6">
      <p className="text-sm text-muted">
        Added {formatDate(c.created_at, tz)} · Updated {formatDate(c.updated_at, tz)}
        {detail.moderatedAt
          ? ` · Last fixed by ${detail.moderatedBy ?? "a moderator"} ${formatDate(detail.moderatedAt, tz)}`
          : null}
      </p>
      {lastMerge && merged !== "1" ? (
        <MergedNotice
          key={lastMerge.id}
          mergeId={lastMerge.id}
          keepName={c.name}
          merged={lastMerge.merged}
          until={lastMerge.until}
          quiet
        />
      ) : null}
      <div className="flex flex-wrap items-start gap-3">
        <MergeWith id={c.id} name={c.name} options={mergeOptions(c, detail.candidates)} />
        <ArchiveControl id={c.id} name={c.name} archived={archived} />
        <NotActive key={String(c.inactive_since)} id={c.id} initial={Boolean(c.inactive_since)} />
      </div>
    </footer>
  );
}

// Others to merge with, those with a matching name first (#169).
function mergeOptions(
  c: { name: string },
  candidates: {
    id: string;
    name: string;
    kind: string;
    group_type: string | null;
    person_roles: string[];
    catalog: string;
  }[],
) {
  const matches = (name: string) => namesMatch(c.name, name);
  return [...candidates]
    .sort((a, b) => Number(matches(b.name)) - Number(matches(a.name)))
    .map((o) => ({ value: o.id, label: o.name, hint: o.catalog }));
}

// "Members (2) · Labels (1)": what's linked, for a folded Connections panel.
function connectionsSummary(rows: { section: string; isCurrent: boolean }[]) {
  const counts = new Map<string, number>();
  for (const r of rows) if (r.isCurrent) counts.set(r.section, (counts.get(r.section) ?? 0) + 1);
  return SECTION_ORDER.filter((s) => counts.has(s))
    .map((s) => `${s} (${counts.get(s)})`)
    .join(" · ");
}

export function formatMonth(day: string, tz: string) {
  return new Date(`${day}T12:00:00Z`).toLocaleDateString("en-US", {
    month: "short",
    year: "numeric",
    timeZone: tz,
  });
}
