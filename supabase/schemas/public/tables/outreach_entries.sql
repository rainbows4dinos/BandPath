CREATE TABLE "public"."outreach_entries" (
  "id"            uuid NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"  uuid NOT NULL,
  "connection_id" uuid NOT NULL,
  "occurred_on"   date NOT NULL DEFAULT CURRENT_DATE,
  CONSTRAINT "outreach_entries_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "outreach_entries_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."outreach_entries"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."outreach_entries"
  ADD COLUMN "channel" public.outreach_channel NOT NULL DEFAULT 'other'::public.outreach_channel;

ALTER TABLE "public"."outreach_entries"
  ADD COLUMN "summary" text NOT NULL;

ALTER TABLE "public"."outreach_entries"
  ADD COLUMN "created_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."outreach_entries"
  ADD COLUMN "updated_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."outreach_entries"
  ADD CONSTRAINT "outreach_entries_summary_check" CHECK (((char_length(summary) >= 1) AND (char_length(summary) <= 4000)));

CREATE INDEX outreach_entries_connection_idx ON public.outreach_entries USING btree (connection_id, occurred_on DESC);

CREATE TRIGGER outreach_entries_set_updated_at
  BEFORE UPDATE ON public.outreach_entries
  FOR EACH ROW
  EXECUTE FUNCTION private.set_updated_at();

CREATE POLICY "Members can view outreach" ON "public"."outreach_entries"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."outreach_entries" TO "service_role";

ALTER TABLE "public"."outreach_entries"
  ADD COLUMN "author_id" uuid DEFAULT auth.uid();

ALTER TABLE "public"."outreach_entries"
  ADD CONSTRAINT "outreach_entries_workspace_id_author_id_fkey" FOREIGN KEY (workspace_id, author_id) REFERENCES public.workspace_members(workspace_id, user_id) ON DELETE
    SET NULL (author_id);

CREATE POLICY "Authors can edit their outreach" ON "public"."outreach_entries"
  FOR UPDATE
  TO "authenticated"
  USING (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND (author_id = ( SELECT auth.uid() AS uid))))
  WITH
    CHECK (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND (author_id = ( SELECT auth.uid() AS uid)) AND private.can_see_connection(connection_id)));

CREATE POLICY "Authors can remove their outreach" ON "public"."outreach_entries"
  FOR DELETE
  TO "authenticated"
  USING (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND (author_id = ( SELECT auth.uid() AS uid))));

CREATE POLICY "Members can log outreach as themselves" ON "public"."outreach_entries"
  FOR INSERT
  TO "authenticated"
  WITH
    CHECK (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND (author_id = ( SELECT auth.uid() AS uid)) AND private.can_see_connection(connection_id)));

REVOKE ALL ON TABLE "public"."outreach_entries" FROM "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "public"."outreach_entries" TO "authenticated";

REVOKE ALL ON TABLE "public"."outreach_entries" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."outreach_entries" TO "postgres";

REVOKE ALL ON TABLE "public"."outreach_entries" FROM "anon";
