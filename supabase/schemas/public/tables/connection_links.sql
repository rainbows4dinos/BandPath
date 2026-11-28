CREATE TABLE "public"."connection_links" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"  uuid                     NOT NULL,
  "connection_id" uuid                     NOT NULL,
  "label"         text,
  "url"           text                     NOT NULL,
  "position"      smallint                 NOT NULL DEFAULT 0,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "connection_links_pkey" PRIMARY KEY (id),
  CONSTRAINT "connection_links_url_check" CHECK ((url ~* '^https?://'::text)),
  CONSTRAINT "connection_links_workspace_id_connection_id_fkey" FOREIGN KEY (workspace_id, connection_id) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE
);

ALTER TABLE "public"."connection_links"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."connection_links"
  ADD CONSTRAINT "connection_links_label_length" CHECK ((char_length(label) <= 100)) NOT VALID;

ALTER TABLE "public"."connection_links"
  ADD CONSTRAINT "connection_links_url_length" CHECK ((char_length(url) <= 2000)) NOT VALID;

CREATE INDEX connection_links_connection_id_idx ON public.connection_links USING btree (connection_id);

CREATE POLICY "Members can add" ON "public"."connection_links"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can edit" ON "public"."connection_links"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can remove" ON "public"."connection_links"
  FOR DELETE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view links of shared records" ON "public"."connection_links"
  FOR SELECT
  TO "authenticated"
  USING (private.can_see_connection(connection_id));

CREATE POLICY "Members can view" ON "public"."connection_links"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_links" TO "service_role";

REVOKE ALL ON TABLE "public"."connection_links" FROM "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "public"."connection_links" TO "authenticated";

REVOKE ALL ON TABLE "public"."connection_links" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_links" TO "postgres";

REVOKE ALL ON TABLE "public"."connection_links" FROM "anon";
