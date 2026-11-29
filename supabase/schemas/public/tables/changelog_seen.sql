CREATE TABLE "public"."changelog_seen" (
  "user_id" uuid NOT NULL,
  "seen_on" date NOT NULL,
  CONSTRAINT "changelog_seen_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "changelog_seen_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "public"."changelog_seen"
  ENABLE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."changelog_seen" TO "anon", "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."changelog_seen" TO "service_role";

REVOKE ALL ON TABLE "public"."changelog_seen" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."changelog_seen" TO "postgres";
