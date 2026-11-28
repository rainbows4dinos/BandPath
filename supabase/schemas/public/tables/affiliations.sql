CREATE TABLE "public"."affiliations" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"       uuid                     NOT NULL,
  "from_connection_id" uuid                     NOT NULL,
  "to_connection_id"   uuid                     NOT NULL,
  "role"               text,
  "is_current"         boolean                  NOT NULL DEFAULT true,
  "notes"              text,
  "created_at"         timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"         timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "affiliations_check" CHECK ((from_connection_id <> to_connection_id)),
  CONSTRAINT "affiliations_pkey" PRIMARY KEY (id),
  CONSTRAINT "affiliations_role_check" CHECK (((role IS NULL) OR ((char_length(role) >= 1) AND (char_length(role) <= 80)))),
  CONSTRAINT "affiliations_workspace_id_from_connection_id_fkey" FOREIGN KEY (workspace_id, from_connection_id) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE,
  CONSTRAINT "affiliations_workspace_id_to_connection_id_fkey" FOREIGN KEY (workspace_id, to_connection_id) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE
);

ALTER TABLE "public"."affiliations"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."affiliations"
  ADD COLUMN "kind" public.affiliation_kind NOT NULL DEFAULT 'other'::public.affiliation_kind;

ALTER TABLE "public"."affiliations"
  ADD CONSTRAINT "affiliations_notes_length" CHECK ((char_length(notes) <= 2000)) NOT VALID;

ALTER TABLE "public"."affiliations"
  ADD CONSTRAINT "affiliations_one_per_kind" UNIQUE (from_connection_id, to_connection_id, kind);

CREATE INDEX affiliations_kind_idx ON public.affiliations USING btree (workspace_id, kind);

CREATE INDEX affiliations_to_connection_id_idx ON public.affiliations USING btree (to_connection_id);

CREATE TRIGGER affiliations_set_updated_at
  BEFORE UPDATE ON public.affiliations
  FOR EACH ROW
  EXECUTE FUNCTION private.set_updated_at();

CREATE POLICY "Members can add" ON "public"."affiliations"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can edit" ON "public"."affiliations"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can remove" ON "public"."affiliations"
  FOR DELETE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view" ON "public"."affiliations"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."affiliations" TO "service_role";

REVOKE ALL ON TABLE "public"."affiliations" FROM "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "public"."affiliations" TO "authenticated";

REVOKE ALL ON TABLE "public"."affiliations" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."affiliations" TO "postgres";

REVOKE ALL ON TABLE "public"."affiliations" FROM "anon";
