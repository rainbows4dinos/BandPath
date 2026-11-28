CREATE TABLE "public"."localities" (
  "id"           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id" uuid                     NOT NULL,
  "name"         text                     NOT NULL,
  "region"       text,
  "country"      text,
  "created_at"   timestamp with time zone NOT NULL DEFAULT now(),
  "place_id"     integer,
  "region_code"  text,
  "country_code" text,
  "latitude"     double precision,
  "longitude"    double precision,
  CONSTRAINT "localities_name_check" CHECK (((char_length(name) >= 1) AND (char_length(name) <= 120))),
  CONSTRAINT "localities_one_per_place" UNIQUE (workspace_id, place_id),
  CONSTRAINT "localities_pkey" PRIMARY KEY (id),
  CONSTRAINT "localities_workspace_id_id_key" UNIQUE (workspace_id, id),
  CONSTRAINT "localities_workspace_id_name_region_country_key" UNIQUE NULLS NOT DISTINCT (workspace_id, name, region, country),
  CONSTRAINT "localities_place_id_fkey" FOREIGN KEY (place_id) REFERENCES public.places(id)
);

ALTER TABLE "public"."localities"
  ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Members can add" ON "public"."localities"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can edit" ON "public"."localities"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can remove" ON "public"."localities"
  FOR DELETE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

CREATE POLICY "Members can view towns of shared records" ON "public"."localities"
  FOR SELECT
  TO "authenticated"
  USING (((EXISTS ( SELECT 1
   FROM private.my_workspace_ids() my_workspace_ids(my_workspace_ids))) AND (EXISTS ( SELECT 1
   FROM public.connections c
  WHERE ((c.locality_id = localities.id) AND (c.workspace_id = localities.workspace_id) AND (NOT c.keep_private) AND (c.merged_into IS NULL))))));

CREATE POLICY "Members can view" ON "public"."localities"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."localities" TO "service_role";

REVOKE ALL ON TABLE "public"."localities" FROM "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "public"."localities" TO "authenticated";

REVOKE ALL ON TABLE "public"."localities" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."localities" TO "postgres";

REVOKE ALL ON TABLE "public"."localities" FROM "anon";
