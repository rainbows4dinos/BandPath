import { Suspense } from "react";
import { getCurrentUser, getLinkedPeople, getMembership, isModerator } from "@/lib/auth/dal";
import { getListingClaim, isAppAdmin } from "@/lib/connections/claim";
import { InviteBandLink } from "@/components/invite-band-link";
import { keepPrivateLock } from "@/lib/connections/sharing";
import { todayISO } from "@/lib/outreach/labels";
import { BackButton } from "@/components/back-button";
import { AutosaveForm, AutosaveProvider } from "@/components/profile/autosave";
import { ProfilePanel } from "@/components/profile/panel";
import { ContactFields, FormError } from "@/components/profile/fields";
import { listSceneOptions } from "@/lib/scenes/queries";
import { getConnection, toFormValues } from "@/lib/connections/queries";
import { directoryHrefFor } from "@/lib/connections/directory";
import { loadPlayedOffer } from "@/lib/connections/played-together";
import { playsAll } from "@/lib/affiliations/instruments";
import { readVenueDetails } from "@/lib/connections/venue-details";
import { createClient } from "@/lib/supabase/server";
import { formatDate, formatLocality } from "@/lib/connections/labels";
import { linksPanelProps } from "@/lib/affiliations/rows";
import { KeepPrivate } from "@/components/keep-private";
import { SharedRecord } from "./shared-record";
import { MergedNotice, UnmergedNotice } from "@/components/merged-notice";
import { loadUndoableMerge, loadUndoneMerge } from "@/lib/connections/merge";
import { NoWorkspace } from "@/components/no-workspace";
import { PageLoader } from "@/components/metronome";
import { ListingRoster } from "@/components/listing-roster";
import { loadRoster } from "@/lib/band/roster";
import {
  ActivityPanel,
  BasicInfoPanel,
  ConnectionsPanel,
  NotesPanel,
  ProfileFooter,
  ProfileHeader,
  VenuePanel,
} from "./profile-sections";

export default function ConnectionPage({ params, searchParams }: PageProps<"/connections/[id]">) {
  return (
    <Suspense fallback={<PageLoader label="loading listing" />}>
      <Connection params={params} searchParams={searchParams} />
    </Suspense>
  );
}

async function Connection({
  params,
  searchParams,
}: {
  params: PageProps<"/connections/[id]">["params"];
  searchParams: PageProps<"/connections/[id]">["searchParams"];
}) {
  const membership = await getMembership();
  if (!membership) return <NoWorkspace />;

  const [{ id }, { saved, offer, missed_photo, missed_links, merged, unmerged, mine }] = await Promise.all([
    params,
    searchParams,
  ]);
  const tz = membership.timeZone;
  const [detail, user, sceneOptions, lastMerge, undone, linkedPeople, moderator, claim, admin, roster] =
    await Promise.all([
      getConnection(id),
      getCurrentUser(),
      listSceneOptions(),
      loadUndoableMerge(id, tz),
      typeof unmerged === "string" ? loadUndoneMerge(id, unmerged) : null,
      getLinkedPeople(),
      isModerator(),
      getListingClaim(id),
      isAppAdmin(),
      loadRoster(),
    ]);
  // One of this label's current bands (#357).
  const onRoster = roster.some((b) => b.id === id && b.is_current);
  // The label fixes its roster bands' details until they claim their own (#365).
  const rosterEdit = onRoster && !claim;
  const label = membership.kind === "label";
  const labelListing = (c: { kind: string; group_type: string | null }) =>
    c.kind === "group" && c.group_type === "label";
  const today = todayISO(new Date(), tz);
  // Another band's record (#185): theirs to change, ours to keep notes on.
  if (!detail.mine) {
    return (
      <SharedRecord
        detail={detail}
        band={membership.workspaceName}
        me={user.id}
        today={today}
        tz={tz}
        moderator={moderator}
        claim={claim}
        admin={admin}
        you={membership.connectionId === id}
        onRoster={onRoster}
        rosterEdit={rosterEdit}
        roster={
          labelListing(detail.connection) ? (
            <ListingRoster id={id} label={detail.connection.name} manage={label && Boolean(claim?.mine)} />
          ) : null
        }
      />
    );
  }
  const { ours, connection: c, nextAction, labelMates, sharedWithUs, isLabelMateWithUs, statusHistory } = detail;
  // A label we're on is "our label": from our band's label link, not a checkbox.
  const ourLabel = detail.affiliations.incoming.some((a) => a.kind === "on_label" && a.other?.is_us && a.is_current);
  const place = formatLocality(c.localities);
  const archived = Boolean(c.archived_at);
  // What they play, from their band roles, current and former (#140).
  const plays =
    c.kind === "person"
      ? playsAll(
          detail.affiliations.outgoing
            .filter((a) => a.kind === "member" && a.other)
            .map((a) => ({
              band: a.other!.name,
              role: a.role,
              current: a.is_current,
            })),
        )
      : [];
  // Just saved from the edit form with "played together" newly on (#124).
  const playedOffer =
    offer === "played" && c.played_together && !ours
      ? await loadPlayedOffer(await createClient(), membership.workspaceId, c.id)
      : null;

  // Who has a login (#44): you, a bandmate, or on the band's page, its members.
  const account = linkedPeople.get(c.id);
  const isYou = account?.userId === user.id;
  const usesSeeens = ours ? [...linkedPeople.keys()] : undefined;
  const values = toFormValues(c);
  const venue = c.kind === "group" && c.group_type === "venue";
  const band = c.kind === "group" && c.group_type === "band";
  const links = linksPanelProps(detail);
  const venueDetails = readVenueDetails(c.attributes);

  // One profile page that saves as you go (#126): who they are and where
  // things stand up top, then panels, each folding away to a one-line
  // summary. Status, plans, outreach, connections, and the photo save on
  // their own as before; the rest saves through AutosaveForm.
  return (
    // A merge or undo changes this one's fields from the server: start the
    // forms fresh rather than have them notice the change and save it back.
    <AutosaveProvider key={`${lastMerge?.id ?? ""}:${typeof unmerged === "string" ? unmerged : ""}`}>
      <article className="page-measure flex flex-col gap-8">
        <BackButton
          href={directoryHrefFor(c.kind, c.group_type, archived)}
          name={{ text: c.name, headingId: "profile-name" }}
          end={
            <>
              {admin && !claim ? <InviteBandLink connection={c} /> : null}
              {ours ? null : (
                <KeepPrivate
                  key={String(c.keep_private)}
                  id={c.id}
                  band={membership.workspaceName}
                  initial={c.keep_private}
                  // Groups: band owners; linked people: themselves (#195).
                  locked={keepPrivateLock(c, {
                    owner: membership.role === "owner",
                    moderator,
                    me: user.id,
                    linked: linkedPeople.get(c.id) ?? null,
                  })}
                />
              )}
            </>
          }
        />

        <p role="status" className="text-sm font-medium empty:hidden">
          {saved
            ? savedNote(missed_photo === "1", Number(missed_links) || 0)
            : mine && isYou
              ? "This is your page now. Bandmates can see you use Seeens."
              : ""}
        </p>

        {/* Just merged (#169): say what came in, with Undo. Later visits get a quiet line at the bottom. */}
        {undone ? <UnmergedNotice merged={undone} /> : null}
        {lastMerge && merged === "1" ? (
          <MergedNotice
            key={lastMerge.id}
            mergeId={lastMerge.id}
            keepName={c.name}
            merged={lastMerge.merged}
            until={lastMerge.until}
          />
        ) : null}

        {archived ? (
          <p className="window p-3 text-sm font-medium">
            Archived {formatDate(c.archived_at!, tz)}. Hidden from the directory; everything below is kept.
          </p>
        ) : null}

        <ProfileHeader
          c={c}
          workspaceId={membership.workspaceId}
          place={place}
          lastOutreach={detail.outreach[0]}
          nextAction={nextAction}
          today={today}
          tz={tz}
          ours={ours}
          isYou={isYou}
          account={account}
          claim={claim}
          isLabelMateWithUs={isLabelMateWithUs}
          ourLabel={ourLabel}
          onRoster={onRoster}
          sharedWithUs={sharedWithUs}
          plays={plays}
        />

        <BasicInfoPanel
          c={c}
          place={place}
          ours={ours}
          values={values}
          sceneOptions={sceneOptions}
          playedOffer={playedOffer}
          statusHistory={statusHistory}
          tz={tz}
        />

        {venue ? (
          <VenuePanel id={c.id} venueDetails={venueDetails} values={values.venue} today={today} tz={tz} />
        ) : null}

        {/* Plans and outreach are about other people, not us. */}
        {ours ? null : (
          <ActivityPanel id={c.id} nextAction={nextAction} detail={detail} me={user.id} today={today} tz={tz} />
        )}

        {labelListing(c) ? <ListingRoster id={c.id} label={c.name} manage={label && ours} /> : null}

        <ConnectionsPanel band={band} links={links} usesSeeens={usesSeeens} labelMates={labelMates} />

        <ProfilePanel
          id="contact"
          title="Contact & Links"
          summary={[c.email ?? "No email", c.connection_links.map((l) => l.label || "Link").join(", ") || null]
            .filter(Boolean)
            .join(" · ")}
        >
          <AutosaveForm connectionId={c.id} className="flex flex-col gap-5">
            <ContactFields values={values} />
            <FormError />
          </AutosaveForm>
        </ProfilePanel>

        <NotesPanel c={c} values={values} />

        <ProfileFooter c={c} detail={detail} tz={tz} lastMerge={lastMerge} merged={merged} archived={archived} />
      </article>
    </AutosaveProvider>
  );
}

// After Add: say if the photo or any links didn't make it, so they can be added here.
function savedNote(missedPhoto: boolean, missedLinks: number) {
  const missed = [
    missedPhoto ? "the photo" : null,
    missedLinks ? `${missedLinks} ${missedLinks === 1 ? "link" : "links"}` : null,
  ].filter(Boolean);
  return missed.length ? `Saved, but couldn't add ${missed.join(" or ")}. Add them again below.` : "Saved.";
}
