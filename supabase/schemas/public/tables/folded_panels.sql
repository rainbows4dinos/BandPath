CREATE TABLE "public"."folded_panels" (
  "user_id"    uuid                     NOT NULL,
  "panels"     text[]                   NOT NULL DEFAULT '{}'::text[],
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "folded_panels_panels_check" CHECK ((cardinality(panels) <= 100)),
  CONSTRAINT "folded_panels_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "folded_panels_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "public"."folded_panels"
  ENABLE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."folded_panels" TO "service_role";

REVOKE ALL ON TABLE "public"."folded_panels" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."folded_panels" TO "postgres";

REVOKE ALL ON TABLE "public"."folded_panels" FROM "anon", "authenticated";
