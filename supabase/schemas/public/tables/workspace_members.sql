CREATE TABLE "public"."workspace_members" (
  "workspace_id" uuid NOT NULL,
  "user_id"      uuid NOT NULL,
  CONSTRAINT "workspace_members_pkey" PRIMARY KEY (workspace_id, user_id),
  CONSTRAINT "workspace_members_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "public"."workspace_members"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."workspace_members"
  ADD COLUMN "role" public.member_role NOT NULL DEFAULT 'member'::public.member_role;

ALTER TABLE "public"."workspace_members"
  ADD COLUMN "display_name" text NOT NULL;

ALTER TABLE "public"."workspace_members"
  ADD COLUMN "created_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."workspace_members"
  ADD COLUMN "connection_id" uuid;

ALTER TABLE "public"."workspace_members"
  ADD COLUMN "getting_started_dismissed_at" timestamp WITH time zone;

ALTER TABLE "public"."workspace_members"
  ADD CONSTRAINT "workspace_members_display_name_check" CHECK (((char_length(display_name) >= 1) AND (char_length(display_name) <= 80)));

CREATE UNIQUE INDEX workspace_members_connection_idx ON public.workspace_members USING btree (workspace_id, connection_id)
  WHERE (connection_id IS NOT NULL);

CREATE INDEX workspace_members_user_id_idx ON public.workspace_members USING btree (user_id);

CREATE POLICY "Members can view fellow members" ON "public"."workspace_members"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."workspace_members" TO "service_role";

REVOKE ALL ON TABLE "public"."workspace_members" FROM "authenticated";

GRANT SELECT ON TABLE "public"."workspace_members" TO "authenticated";

REVOKE ALL ON TABLE "public"."workspace_members" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."workspace_members" TO "postgres";

REVOKE ALL ON TABLE "public"."workspace_members" FROM "anon";
