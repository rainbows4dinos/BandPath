// Errors the database raises on purpose, by code (#375). The app used to
// tell them apart by their wording, so rewording one in SQL quietly broke the
// copy people saw. Each one now raises its own SQLSTATE (SE + area + number),
// set in its function's file in supabase/schemas/, and the app checks that.
// The messages stay, for logs and the database tests.
//
// Areas: 1xx bands and invites, 2xx linking people, 3xx rosters,
// 4xx listings and moderators, 5xx merges, 6xx town nicknames, 7xx limits.
// A new one: pick the next free code in its area, raise it with
// `using errcode = 'SE...'`, add it here, and assert it in a pgTAP test.

export const DB_ERROR = {
  /** owners only */
  ownersOnly: "SE101",
  /** a band needs an owner */
  bandNeedsOwner: "SE102",
  /** the last owner can't leave */
  lastOwner: "SE103",
  /** only the sender or an owner */
  senderOrOwner: "SE104",
  /** wrong email */
  wrongEmail: "SE105",
  /** invite closed */
  inviteClosed: "SE106",
  /** band has members */
  bandHasMembers: "SE107",
  /** someone else */
  linkedToSomeoneElse: "SE201",
  /** not a person / not a person here */
  notAPerson: "SE202",
  /** already linked */
  alreadyLinked: "SE203",
  /** only a label's members can change its roster */
  labelMembersOnly: "SE301",
  /** only bands go on a roster */
  onlyBandsOnRoster: "SE302",
  /** a name is required */
  nameRequired: "SE401",
  /** a claimed band stays a band */
  claimedStaysBand: "SE402",
  /** you stay a person */
  youStayAPerson: "SE403",
  /** only moderators / only moderators can edit other bands' records */
  moderatorsOnly: "SE404",
  /** our band can only be merged into a group */
  usMergesIntoGroup: "SE501",
  /** undo the later merge first */
  laterMergeFirst: "SE502",
  /** that merge is more than 30 days old */
  mergeTooOld: "SE503",
  /** that merge was already undone */
  alreadyUndone: "SE504",
  /** already a nickname */
  alreadyNickname: "SE601",
  /** not a nickname */
  notANickname: "SE602",
  /** too many / too many invites / too many today / too many rows */
  tooMany: "SE701",
} as const;

export type DbError = (typeof DB_ERROR)[keyof typeof DB_ERROR];

/** Whether a Supabase error is the database raising this one. */
export function isDbError(error: { code?: string } | null | undefined, code: DbError): boolean {
  return error?.code === code;
}
