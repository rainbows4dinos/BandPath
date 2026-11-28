CREATE TABLE "public"."connections" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"  uuid                     NOT NULL,
  "name"          text                     NOT NULL,
  "can_help_with" text[]                   NOT NULL DEFAULT '{}'::text[],
  "locality_id"   uuid,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "connections_name_check" CHECK (((char_length(name) >= 1) AND (char_length(name) <= 200))),
  CONSTRAINT "connections_pkey" PRIMARY KEY (id),
  CONSTRAINT "connections_workspace_id_id_key" UNIQUE (workspace_id, id),
  "created_by"    uuid                     DEFAULT auth.uid()
);

ALTER TABLE "public"."connections"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."connections"
  ADD COLUMN "kind" public.connection_kind NOT NULL DEFAULT 'group'::public.connection_kind;

ALTER TABLE "public"."connections"
  ADD COLUMN "person_roles" public.person_role[] NOT NULL DEFAULT '{}'::public.person_role[];

ALTER TABLE "public"."connections"
  ADD COLUMN "group_type" public.group_type;

ALTER TABLE "public"."connections"
  ADD COLUMN "is_us" boolean NOT NULL DEFAULT false;

ALTER TABLE "public"."connections"
  ADD COLUMN "catalog_no" integer NOT NULL;

ALTER TABLE "public"."connections"
  ADD COLUMN "photo_path" text;

ALTER TABLE "public"."connections"
  ADD COLUMN "photo_original_path" text;

ALTER TABLE "public"."connections"
  ADD COLUMN "photo_settings" jsonb;

ALTER TABLE "public"."connections"
  ADD COLUMN "photo_alt" text;

ALTER TABLE "public"."connections"
  ADD COLUMN "attributes" jsonb NOT NULL DEFAULT '{}'::jsonb;

ALTER TABLE "public"."connections"
  ADD COLUMN "merged_into" uuid;

ALTER TABLE "public"."connections"
  ADD COLUMN "merged_at" timestamp WITH time zone;

ALTER TABLE "public"."connections"
  ADD COLUMN "keep_private" boolean NOT NULL DEFAULT false;

ALTER TABLE "public"."connections"
  ADD COLUMN "inactive_since" date;

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_attributes_object" CHECK ((jsonb_typeof(attributes) = 'object'::text));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_can_help_with_size" CHECK (((cardinality(can_help_with) <= 30) AND (char_length(array_to_string(can_help_with, ','::text)) <= 1000))) NOT VALID;

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_catalog_no_unique" UNIQUE (catalog_no);

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_kind_shape"
    CHECK ((((kind = 'person'::public.connection_kind) AND (group_type IS NULL) AND (cardinality(person_roles) > 0)) OR ((kind = 'group'::public.connection_kind) AND (group_type IS
    NOT NULL) AND (cardinality(person_roles) = 0))));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_merged_shape" CHECK (((merged_into IS NULL) = (merged_at IS NULL)));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_not_merged_into_self" CHECK ((merged_into IS DISTINCT FROM id));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_photo_alt_length" CHECK ((char_length(photo_alt) <= 300));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_photo_paths" CHECK ((((photo_path IS NULL) AND (photo_original_path IS NULL) AND (photo_settings IS NULL)) OR ((photo_path IS
    NOT NULL) AND (photo_original_path IS NOT NULL) AND (photo_settings IS
    NOT NULL) AND (photo_path ~~ ((((workspace_id)::text || '/'::text) || (id)::text) || '/%'::text)) AND
    (photo_original_path ~~ ((((workspace_id)::text || '/'::text) || (id)::text) || '/%'::text)) AND (jsonb_typeof(photo_settings) = 'object'::text))));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_us_is_group" CHECK (((NOT is_us) OR (kind = 'group'::public.connection_kind)));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_us_is_shared" CHECK ((NOT (is_us AND keep_private)));

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_workspace_id_merged_into_fkey" FOREIGN KEY (workspace_id, merged_into) REFERENCES public.connections(workspace_id, id) ON DELETE CASCADE;

CREATE INDEX connections_group_type_idx ON public.connections USING btree (workspace_id, group_type)
  WHERE (kind = 'group'::public.connection_kind);

CREATE INDEX connections_locality_id_idx ON public.connections USING btree (locality_id);

CREATE INDEX connections_merged_idx ON public.connections USING btree (merged_at)
  WHERE (merged_into IS NOT NULL);

CREATE INDEX connections_name_trgm_idx ON public.connections USING gin (name extensions.gin_trgm_ops);

CREATE UNIQUE INDEX connections_one_us_per_workspace ON public.connections USING btree (workspace_id)
  WHERE is_us;

CREATE INDEX connections_person_roles_idx ON public.connections USING gin (person_roles);

CREATE INDEX connections_workspace_name_idx ON public.connections USING btree (workspace_id, lower(name));

CREATE TRIGGER connections_add_band_details
  AFTER INSERT ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.add_band_details();

CREATE TRIGGER connections_assign_catalog_no
  BEFORE INSERT ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.assign_catalog_no();

CREATE TRIGGER connections_default_keep_private
  BEFORE INSERT ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.default_keep_private();

CREATE TRIGGER connections_guard_band
  BEFORE UPDATE OF workspace_id ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.guard_connection_band();

CREATE TRIGGER connections_guard_keep_private
  BEFORE UPDATE OF keep_private ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.guard_keep_private();

CREATE TRIGGER connections_guard_shared_merge
  BEFORE UPDATE OF merged_into ON public.connections
  FOR EACH ROW
  WHEN (((old.merged_into IS NULL) AND (new.merged_into IS NOT NULL)))
  EXECUTE FUNCTION private.guard_shared_merge();

CREATE TRIGGER connections_keep_catalog_no
  BEFORE UPDATE OF catalog_no ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.keep_catalog_no();

CREATE TRIGGER connections_move_claim_on_merge
  AFTER UPDATE OF merged_into ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.move_claim_on_merge();

CREATE TRIGGER connections_move_member_link
  AFTER UPDATE OF merged_into ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.move_member_link_on_merge();

CREATE TRIGGER connections_set_updated_at
  BEFORE UPDATE ON public.connections
  FOR EACH ROW
  WHEN
    ((NOT ((old.keep_private IS DISTINCT FROM new.keep_private) AND (((to_jsonb(old.*) - 'keep_private'::text) - 'updated_at'::text) = ((to_jsonb(new.*) - 'keep_private'::text) -
    'updated_at'::text)))))
  EXECUTE FUNCTION private.set_updated_at();

CREATE POLICY "Members can add" ON "public"."connections"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can edit" ON "public"."connections"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view" ON "public"."connections"
  FOR SELECT
  TO "authenticated"
  USING (((merged_into IS NULL) AND ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) OR ((NOT keep_private) AND (EXISTS ( SELECT 1
   FROM private.my_workspace_ids() my_workspace_ids(my_workspace_ids)))))));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connections" TO "service_role";

CREATE TRIGGER connections_stamp_created_by
  BEFORE INSERT OR UPDATE OF created_by ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION private.stamp_created_by();

REVOKE ALL ON TABLE "public"."connections" FROM "authenticated";

GRANT INSERT, SELECT, UPDATE ON TABLE "public"."connections" TO "authenticated";

REVOKE ALL ON TABLE "public"."connections" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."connections" TO "postgres";

REVOKE ALL ON TABLE "public"."connections" FROM "anon";
