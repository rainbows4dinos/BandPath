CREATE TABLE "public"."roster_links" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"  uuid                     NOT NULL,
  "connection_id" uuid                     NOT NULL,
  "is_current"    boolean                  NOT NULL DEFAULT true,
  "added_by"      uuid,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "roster_links_added_by_fkey" FOREIGN KEY (added_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "roster_links_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "roster_links_pkey" PRIMARY KEY (id),
  CONSTRAINT "roster_links_workspace_id_connection_id_key" UNIQUE (workspace_id, connection_id),
  CONSTRAINT "roster_links_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."roster_links"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX roster_links_connection_idx ON public.roster_links USING btree (connection_id);

CREATE POLICY "Members can view" ON "public"."roster_links"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."roster_links" TO "anon", "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."roster_links" TO "service_role";

REVOKE ALL ON TABLE "public"."roster_links" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."roster_links" TO "postgres";
