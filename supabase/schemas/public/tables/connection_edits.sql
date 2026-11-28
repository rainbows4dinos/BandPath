CREATE TABLE "public"."connection_edits" (
  "id"            bigint                   GENERATED ALWAYS AS IDENTITY NOT NULL,
  "connection_id" uuid                     NOT NULL,
  "edited_by"     uuid,
  "edited_at"     timestamp with time zone NOT NULL DEFAULT now(),
  "changes"       jsonb                    NOT NULL,
  "by_band"       text,
  CONSTRAINT "connection_edits_edited_by_fkey" FOREIGN KEY (edited_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "connection_edits_pkey" PRIMARY KEY (id),
  CONSTRAINT "connection_edits_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE
);

ALTER TABLE "public"."connection_edits"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX connection_edits_connection_idx ON public.connection_edits USING btree (connection_id, edited_at DESC);

CREATE POLICY "The record's band and moderators read its edits" ON "public"."connection_edits"
  FOR SELECT
  TO "authenticated"
  USING ((public.is_moderator() OR (EXISTS ( SELECT 1
   FROM public.connections c
  WHERE ((c.id = connection_edits.connection_id) AND (c.workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))))));

REVOKE ALL ON SEQUENCE "public"."connection_edits_id_seq" FROM "anon";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_edits_id_seq" TO "anon";

REVOKE ALL ON SEQUENCE "public"."connection_edits_id_seq" FROM "authenticated";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_edits_id_seq" TO "authenticated";

REVOKE ALL ON SEQUENCE "public"."connection_edits_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_edits_id_seq" TO "postgres";

REVOKE ALL ON SEQUENCE "public"."connection_edits_id_seq" FROM "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_edits_id_seq" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_edits" TO "service_role";

REVOKE ALL ON TABLE "public"."connection_edits" FROM "authenticated";

GRANT SELECT ON TABLE "public"."connection_edits" TO "authenticated";

REVOKE ALL ON TABLE "public"."connection_edits" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_edits" TO "postgres";

REVOKE ALL ON TABLE "public"."connection_edits" FROM "anon";
