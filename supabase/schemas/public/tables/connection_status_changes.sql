CREATE TABLE "public"."connection_status_changes" (
  "id"            bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  "workspace_id"  uuid   NOT NULL,
  "connection_id" uuid   NOT NULL,
  CONSTRAINT "connection_status_changes_pkey" PRIMARY KEY (id),
  CONSTRAINT "connection_status_changes_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE
);

ALTER TABLE "public"."connection_status_changes"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."connection_status_changes"
  ADD COLUMN "from_status" public.connection_status;

ALTER TABLE "public"."connection_status_changes"
  ADD COLUMN "to_status" public.connection_status;

ALTER TABLE "public"."connection_status_changes"
  ADD COLUMN "changed_by" uuid;

ALTER TABLE "public"."connection_status_changes"
  ADD COLUMN "changed_at" timestamp WITH time zone NOT NULL DEFAULT now();

CREATE INDEX connection_status_changes_connection_idx ON public.connection_status_changes USING btree (connection_id, changed_at DESC);

CREATE POLICY "Members can view status history" ON "public"."connection_status_changes"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

REVOKE ALL ON SEQUENCE "public"."connection_status_changes_id_seq" FROM "anon";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_status_changes_id_seq" TO "anon";

REVOKE ALL ON SEQUENCE "public"."connection_status_changes_id_seq" FROM "authenticated";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_status_changes_id_seq" TO "authenticated";

REVOKE ALL ON SEQUENCE "public"."connection_status_changes_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_status_changes_id_seq" TO "postgres";

REVOKE ALL ON SEQUENCE "public"."connection_status_changes_id_seq" FROM "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."connection_status_changes_id_seq" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_status_changes" TO "service_role";

REVOKE ALL ON TABLE "public"."connection_status_changes" FROM "authenticated";

GRANT SELECT ON TABLE "public"."connection_status_changes" TO "authenticated";

REVOKE ALL ON TABLE "public"."connection_status_changes" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_status_changes" TO "postgres";

REVOKE ALL ON TABLE "public"."connection_status_changes" FROM "anon";
