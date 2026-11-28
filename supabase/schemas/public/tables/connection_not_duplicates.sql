CREATE TABLE "public"."connection_not_duplicates" (
  "workspace_id" uuid                     NOT NULL,
  "connection_a" uuid                     NOT NULL,
  "connection_b" uuid                     NOT NULL,
  "created_at"   timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "connection_not_duplicates_check" CHECK ((connection_a < connection_b)),
  CONSTRAINT "connection_not_duplicates_pkey" PRIMARY KEY (connection_a, connection_b),
  CONSTRAINT "connection_not_duplicates_workspace_id_connection_a_fkey" FOREIGN KEY (workspace_id, connection_a) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE,
  CONSTRAINT "connection_not_duplicates_workspace_id_connection_b_fkey" FOREIGN KEY (workspace_id, connection_b) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE,
  CONSTRAINT "connection_not_duplicates_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE,
  "created_by"   uuid                     DEFAULT auth.uid()
);

ALTER TABLE "public"."connection_not_duplicates"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX connection_not_duplicates_b_idx ON public.connection_not_duplicates USING btree (connection_b);

CREATE POLICY "Members can add" ON "public"."connection_not_duplicates"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can remove" ON "public"."connection_not_duplicates"
  FOR DELETE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view" ON "public"."connection_not_duplicates"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_not_duplicates" TO "anon", "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_not_duplicates" TO "service_role";

REVOKE ALL ON TABLE "public"."connection_not_duplicates" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_not_duplicates" TO "postgres";
