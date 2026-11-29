CREATE TABLE "public"."connection_merges" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"   uuid                     NOT NULL,
  "keep_id"        uuid                     NOT NULL,
  "merged_ids"     uuid[]                   NOT NULL,
  "merged_summary" jsonb                    NOT NULL DEFAULT '[]'::jsonb,
  "log"            jsonb                    NOT NULL DEFAULT '[]'::jsonb,
  "merged_at"      timestamp with time zone NOT NULL DEFAULT now(),
  "undone_at"      timestamp with time zone,
  "undone_by"      uuid,
  "purged_at"      timestamp with time zone,
  CONSTRAINT "connection_merges_merged_ids_check" CHECK (((cardinality(merged_ids) >= 1) AND (cardinality(merged_ids) <= 20))),
  CONSTRAINT "connection_merges_pkey" PRIMARY KEY (id),
  CONSTRAINT "connection_merges_workspace_id_keep_id_fkey" FOREIGN KEY (workspace_id, keep_id) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE,
  CONSTRAINT "connection_merges_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE,
  "merged_by"      uuid                     DEFAULT auth.uid()
);

ALTER TABLE "public"."connection_merges"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX connection_merges_keep_idx ON public.connection_merges USING btree (keep_id, merged_at DESC);

CREATE INDEX connection_merges_merged_ids_idx ON public.connection_merges USING gin (merged_ids);

CREATE POLICY "Members can view merges" ON "public"."connection_merges"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_merges" TO "anon", "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_merges" TO "service_role";

REVOKE ALL ON TABLE "public"."connection_merges" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_merges" TO "postgres";
