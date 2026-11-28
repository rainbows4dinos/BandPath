CREATE TABLE "public"."workspaces" (
  "id"                   uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "name"                 text                     NOT NULL,
  "created_at"           timestamp with time zone NOT NULL DEFAULT now(),
  "time_zone"            text                     NOT NULL DEFAULT 'America/Los_Angeles'::text,
  "listing_id"           uuid,
  "kind"                 text                     NOT NULL DEFAULT 'band'::text,
  "invited_by_workspace" uuid,
  CONSTRAINT "workspaces_kind_check" CHECK ((kind = ANY (ARRAY['band'::text, 'label'::text, 'promoter'::text]))),
  CONSTRAINT "workspaces_name_check" CHECK (((char_length(name) >= 1) AND (char_length(name) <= 120))),
  CONSTRAINT "workspaces_pkey" PRIMARY KEY (id),
  CONSTRAINT "workspaces_invited_by_workspace_fkey" FOREIGN KEY (invited_by_workspace) REFERENCES public.workspaces(id) ON DELETE SET NULL,
  CONSTRAINT "workspaces_time_zone_valid" CHECK (private.is_time_zone(time_zone))
);

ALTER TABLE "public"."workspaces"
  ENABLE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX workspaces_listing_idx ON public.workspaces USING btree (listing_id)
  WHERE (listing_id IS NOT NULL);

CREATE POLICY "Members can see bands that share records" ON "public"."workspaces"
  FOR SELECT
  TO "authenticated"
  USING (((EXISTS ( SELECT 1
   FROM private.my_workspace_ids() my_workspace_ids(my_workspace_ids))) AND (EXISTS ( SELECT 1
   FROM public.connections c
  WHERE ((c.workspace_id = workspaces.id) AND (NOT c.keep_private) AND (c.merged_into IS NULL))))));

CREATE POLICY "Members can view their workspaces" ON "public"."workspaces"
  FOR SELECT
  TO "authenticated"
  USING ((id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."workspaces" TO "service_role";

REVOKE ALL ON TABLE "public"."workspaces" FROM "authenticated";

GRANT SELECT ON TABLE "public"."workspaces" TO "authenticated";

REVOKE ALL ON TABLE "public"."workspaces" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."workspaces" TO "postgres";

REVOKE ALL ON TABLE "public"."workspaces" FROM "anon";
