CREATE TABLE "public"."connection_band_details" (
  "workspace_id"  uuid NOT NULL,
  "connection_id" uuid NOT NULL,
  CONSTRAINT "connection_band_details_pkey" PRIMARY KEY (workspace_id, connection_id),
  CONSTRAINT "connection_band_details_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "connection_band_details_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."connection_band_details"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "status" public.connection_status;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "played_together" boolean NOT NULL DEFAULT false;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "notes" text;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "email" text;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "phone" text;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "archived_at" timestamp WITH time zone;

ALTER TABLE "public"."connection_band_details"
  ADD COLUMN "updated_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."connection_band_details"
  ADD CONSTRAINT "connection_band_details_email_length" CHECK ((char_length(email) <= 320)) NOT VALID;

ALTER TABLE "public"."connection_band_details"
  ADD CONSTRAINT "connection_band_details_notes_length" CHECK ((char_length(notes) <= 10000)) NOT VALID;

ALTER TABLE "public"."connection_band_details"
  ADD CONSTRAINT "connection_band_details_phone_length" CHECK ((char_length(phone) <= 100)) NOT VALID;

CREATE INDEX connection_band_details_connection_idx ON public.connection_band_details USING btree (connection_id);

CREATE INDEX connection_band_details_status_idx ON public.connection_band_details USING btree (workspace_id, status);

CREATE TRIGGER connection_band_details_log_status
  AFTER INSERT OR UPDATE OF status ON public.connection_band_details
  FOR EACH ROW
  EXECUTE FUNCTION private.log_band_status_change();

CREATE TRIGGER connection_band_details_touch
  BEFORE UPDATE ON public.connection_band_details
  FOR EACH ROW
  EXECUTE FUNCTION private.touch_band_details();

CREATE POLICY "Members add their band's private details" ON "public"."connection_band_details"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND private.can_see_connection(connection_id)));

CREATE POLICY "Members change their band's private details" ON "public"."connection_band_details"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members read their band's private details" ON "public"."connection_band_details"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

REVOKE ALL ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_band_details" TO "service_role";

REVOKE ALL ("archived_at") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("archived_at"), UPDATE ("archived_at") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("connection_id") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("connection_id") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("email") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("email"), UPDATE ("email") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("notes") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("notes"), UPDATE ("notes") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("phone") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("phone"), UPDATE ("phone") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("played_together") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("played_together"), UPDATE ("played_together") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("status") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("status"), UPDATE ("status") ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ("workspace_id") ON TABLE "public"."connection_band_details" FROM "authenticated";

GRANT INSERT ("workspace_id") ON TABLE "public"."connection_band_details" TO "authenticated";

GRANT SELECT ON TABLE "public"."connection_band_details" TO "authenticated";

REVOKE ALL ON TABLE "public"."connection_band_details" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connection_band_details" TO "postgres";

REVOKE ALL ON TABLE "public"."connection_band_details" FROM "anon";
