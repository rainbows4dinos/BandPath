CREATE TABLE "public"."place_aliases" (
  "alias"      text                     NOT NULL,
  "place_id"   integer                  NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "place_aliases_alias_check" CHECK (((char_length(btrim(alias)) >= 2) AND (char_length(btrim(alias)) <= 40))),
  CONSTRAINT "place_aliases_pkey" PRIMARY KEY (alias),
  CONSTRAINT "place_aliases_place_id_fkey" FOREIGN KEY (place_id) REFERENCES public.places(id) ON DELETE CASCADE,
  "created_by" uuid                     DEFAULT auth.uid(),
  CONSTRAINT "place_aliases_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL
);

ALTER TABLE "public"."place_aliases"
  ENABLE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX place_aliases_lower_idx ON public.place_aliases USING btree (lower(alias));

CREATE INDEX place_aliases_place_idx ON public.place_aliases USING btree (place_id);

CREATE POLICY "place_aliases_read" ON "public"."place_aliases"
  FOR SELECT
  TO "authenticated"
  USING (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."place_aliases" TO "anon", "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."place_aliases" TO "service_role";

REVOKE ALL ON TABLE "public"."place_aliases" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."place_aliases" TO "postgres";
