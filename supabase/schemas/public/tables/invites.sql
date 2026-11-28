CREATE TABLE "public"."invites" (
  "id"           uuid NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id" uuid NOT NULL,
  "email"        text,
  "name"         text,
  CONSTRAINT "invites_email_check" CHECK (((email IS NULL) OR (email = lower(btrim(email))))),
  CONSTRAINT "invites_name_check" CHECK (((name IS NULL) OR ((char_length(name) >= 1) AND (char_length(name) <= 80)))),
  CONSTRAINT "invites_pkey" PRIMARY KEY (id),
  CONSTRAINT "invites_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."invites"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."invites"
  ADD COLUMN "role" public.member_role NOT NULL DEFAULT 'member'::public.member_role;

ALTER TABLE "public"."invites"
  ADD COLUMN "token_hash" text NOT NULL;

ALTER TABLE "public"."invites"
  ADD COLUMN "invited_by" uuid;

ALTER TABLE "public"."invites"
  ADD COLUMN "invited_by_name" text NOT NULL;

ALTER TABLE "public"."invites"
  ADD COLUMN "created_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."invites"
  ADD COLUMN "sent_at" timestamp WITH time zone;

ALTER TABLE "public"."invites"
  ADD COLUMN "expires_at" timestamp WITH time zone NOT NULL DEFAULT (now() + '30 days'::interval);

ALTER TABLE "public"."invites"
  ADD COLUMN "accepted_at" timestamp WITH time zone;

ALTER TABLE "public"."invites"
  ADD COLUMN "accepted_by" uuid;

ALTER TABLE "public"."invites"
  ADD COLUMN "revoked_at" timestamp WITH time zone;

ALTER TABLE "public"."invites"
  ADD COLUMN "revoked_by" uuid;

ALTER TABLE "public"."invites"
  ADD COLUMN "connection_id" uuid;

ALTER TABLE "public"."invites"
  ADD CONSTRAINT "invites_accepted_by_fkey" FOREIGN KEY (accepted_by) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."invites"
  ADD CONSTRAINT "invites_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE SET NULL;

ALTER TABLE "public"."invites"
  ADD CONSTRAINT "invites_invited_by_fkey" FOREIGN KEY (invited_by) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."invites"
  ADD CONSTRAINT "invites_revoked_by_fkey" FOREIGN KEY (revoked_by) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."invites"
  ADD CONSTRAINT "invites_token_hash_key" UNIQUE (token_hash);

CREATE INDEX invites_inviter_idx ON public.invites USING btree (invited_by, created_at DESC);

CREATE UNIQUE INDEX invites_one_open_per_email ON public.invites USING btree (workspace_id, email)
  WHERE ((email IS NOT NULL) AND (accepted_at IS NULL) AND (revoked_at IS NULL));

CREATE INDEX invites_workspace_idx ON public.invites USING btree (workspace_id, created_at DESC);

CREATE POLICY "Members can view their band's invites" ON "public"."invites"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

REVOKE ALL ON TABLE "public"."invites" FROM "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."invites" TO "service_role";

REVOKE ALL ("accepted_at") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("accepted_at") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("accepted_by") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("accepted_by") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("created_at") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("created_at") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("email") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("email") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("expires_at") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("expires_at") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("id") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("id") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("invited_by_name") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("invited_by_name") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("invited_by") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("invited_by") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("name") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("name") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("revoked_at") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("revoked_at") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("revoked_by") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("revoked_by") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("role") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("role") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("sent_at") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("sent_at") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ("workspace_id") ON TABLE "public"."invites" FROM "authenticated";

GRANT SELECT ("workspace_id") ON TABLE "public"."invites" TO "authenticated";

REVOKE ALL ON TABLE "public"."invites" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."invites" TO "postgres";

REVOKE ALL ON TABLE "public"."invites" FROM "anon";
