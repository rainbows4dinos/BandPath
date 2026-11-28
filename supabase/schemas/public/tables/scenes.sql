CREATE TABLE "public"."scenes" (
  "id"                           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"                 uuid                     NOT NULL,
  "name"                         text                     NOT NULL,
  "description"                  text,
  "locality_id"                  uuid,
  "created_at"                   timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"                   timestamp with time zone NOT NULL DEFAULT now(),
  "parent_id"                    uuid,
  "town_suggestion_dismissed_at" timestamp with time zone,
  CONSTRAINT "scenes_name_check" CHECK (((char_length(name) >= 1) AND (char_length(name) <= 120))),
  CONSTRAINT "scenes_parent_not_self" CHECK (((parent_id IS NULL) OR (parent_id <> id))),
  CONSTRAINT "scenes_pkey" PRIMARY KEY (id),
  CONSTRAINT "scenes_workspace_id_id_key" UNIQUE (workspace_id, id),
  CONSTRAINT "scenes_parent_same_workspace" FOREIGN KEY (workspace_id, parent_id) REFERENCES public.scenes(workspace_id, id) ON DELETE SET NULL (parent_id),
  CONSTRAINT "scenes_workspace_id_locality_id_fkey" FOREIGN KEY (workspace_id, locality_id) REFERENCES public.localities(workspace_id, id) ON DELETE SET NULL (locality_id),
  CONSTRAINT "scenes_workspace_id_name_key" UNIQUE (workspace_id, name),
  CONSTRAINT "scenes_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."scenes"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."scenes"
  ADD CONSTRAINT "scenes_description_length" CHECK ((char_length(description) <= 2000)) NOT VALID;

CREATE INDEX scenes_locality_id_idx ON public.scenes USING btree (locality_id);

CREATE INDEX scenes_parent_id_idx ON public.scenes USING btree (parent_id);

CREATE TRIGGER scenes_a_place_new
  BEFORE INSERT ON public.scenes
  FOR EACH ROW
  EXECUTE FUNCTION private.place_new_scene();

CREATE TRIGGER scenes_guard_nesting
  BEFORE INSERT OR UPDATE OF parent_id ON public.scenes
  FOR EACH ROW
  EXECUTE FUNCTION private.guard_scene_nesting();

CREATE TRIGGER scenes_set_updated_at
  BEFORE UPDATE ON public.scenes
  FOR EACH ROW
  EXECUTE FUNCTION private.set_updated_at();

CREATE POLICY "Members can add" ON "public"."scenes"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can edit" ON "public"."scenes"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can remove" ON "public"."scenes"
  FOR DELETE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view" ON "public"."scenes"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."scenes" TO "service_role";

REVOKE ALL ON TABLE "public"."scenes" FROM "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "public"."scenes" TO "authenticated";

REVOKE ALL ON TABLE "public"."scenes" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."scenes" TO "postgres";

REVOKE ALL ON TABLE "public"."scenes" FROM "anon";
