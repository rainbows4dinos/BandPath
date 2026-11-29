// The database types the Supabase clients use (#391): the generated types,
// plus what the generator can't say.
//
// database.types.ts is written by `npm run db:types`; never edit it by hand,
// or the next regen undoes it (CI fails if it's out of date). Anything to
// correct goes here instead.
//
// The generator marks every function argument as required and non-null.
// These functions take NULL on purpose (no email yet, no person picked, the
// default Home layout), and the app passes null for them.

import type { Database as Generated } from "./database.types";

type Functions = Generated["public"]["Functions"];

/** A function whose listed arguments also take null. Optional ones stay optional. */
type TakesNull<F extends keyof Functions, K extends keyof Functions[F]["Args"]> = Omit<Functions[F], "Args"> & {
  Args: { [P in keyof Functions[F]["Args"]]: P extends K ? Functions[F]["Args"][P] | null : Functions[F]["Args"][P] };
};

type Corrected = {
  accept_invite: TakesNull<"accept_invite", "p_display_name">;
  create_invite: TakesNull<"create_invite", "p_email" | "p_name" | "p_person_id">;
  invite_band: TakesNull<"invite_band", "p_listing_id" | "p_band" | "p_email" | "p_name" | "p_person_id">;
  invite_roster_band: TakesNull<"invite_roster_band", "p_email" | "p_name">;
  moderate_connection: TakesNull<"moderate_connection", "p_group_type">;
  save_connection: TakesNull<"save_connection", "p_status">;
  set_home_layout: TakesNull<"set_home_layout", "p_shown" | "p_hidden">;
  submit_feedback: TakesNull<
    "submit_feedback",
    "p_path" | "p_user_agent" | "p_screen" | "p_error_digest" | "p_screenshot_path"
  >;
  update_feedback: TakesNull<"update_feedback", "p_github_url">;
};

export type Database = Omit<Generated, "public"> & {
  public: Omit<Generated["public"], "Functions"> & {
    Functions: Omit<Functions, keyof Corrected> & Corrected;
  };
};

export type { Json } from "./database.types";
