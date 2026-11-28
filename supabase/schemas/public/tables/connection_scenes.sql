CREATE TABLE "public"."connection_scenes" (
  "workspace_id"  uuid                     NOT NULL,
  "connection_id" uuid                     NOT NULL,
  "scene_id"      uuid                     NOT NULL,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "connection_scenes_pkey" PRIMARY KEY (connection_id, scene_id),
  CONSTRAINT "connection_scenes_workspace_id_connection_id_fkey" FOREIGN KEY (workspace_id, connection_id) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE,
  CONSTRAINT "connection_scenes_workspace_id_scene_id_fkey" FOREIGN KEY (workspace_id, scene_id) REFERENCES public.scenes(workspace_id, id) ON DELETE CASCADE
);

ALTER TABLE "public"."connection_scenes"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX connection_scenes_scene_id_idx ON public.connection_scenes USING btree (scene_id);

CREATE POLICY "Members can add" ON "public"."connection_scenes"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can edit" ON "public"."connection_scenes"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can remove" ON "public"."connection_scenes"
  FOR DELETE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view" ON "public"."connection_scenes"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_scenes" TO "service_role";

REVOKE ALL ON TABLE "public"."connection_scenes" FROM "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "public"."connection_scenes" TO "authenticated";

REVOKE ALL ON TABLE "public"."connection_scenes" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_scenes" TO "postgres";

REVOKE ALL ON TABLE "public"."connection_scenes" FROM "anon";
