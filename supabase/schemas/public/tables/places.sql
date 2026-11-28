CREATE TABLE "public"."places" (
  "id"           integer          NOT NULL,
  "name"         text             NOT NULL,
  "ascii_name"   text             NOT NULL,
  "region_code"  text,
  "region_name"  text,
  "country_code" text             NOT NULL,
  "country_name" text             NOT NULL,
  "latitude"     double precision NOT NULL,
  "longitude"    double precision NOT NULL,
  "population"   integer          NOT NULL DEFAULT 0,
  CONSTRAINT "places_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."places"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX places_ascii_prefix_idx ON public.places USING btree (lower(ascii_name) text_pattern_ops);

CREATE INDEX places_name_prefix_idx ON public.places USING btree (lower(name) text_pattern_ops);

CREATE POLICY "Signed-in users can read places" ON "public"."places"
  FOR SELECT
  TO "authenticated"
  USING (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."places" TO "service_role";

REVOKE ALL ON TABLE "public"."places" FROM "authenticated";

GRANT SELECT ON TABLE "public"."places" TO "authenticated";

REVOKE ALL ON TABLE "public"."places" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."places" TO "postgres";

REVOKE ALL ON TABLE "public"."places" FROM "anon";
