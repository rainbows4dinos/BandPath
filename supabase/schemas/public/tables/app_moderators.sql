CREATE TABLE "public"."app_moderators" (
  "user_id"     uuid                     NOT NULL,
  "granted_by"  uuid,
  "granted_at"  timestamp with time zone NOT NULL DEFAULT now(),
  "welcomed_at" timestamp with time zone,
  CONSTRAINT "app_moderators_granted_by_fkey" FOREIGN KEY (granted_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "app_moderators_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "app_moderators_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "public"."app_moderators"
  ENABLE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."app_moderators" TO "service_role";

REVOKE ALL ON TABLE "public"."app_moderators" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."app_moderators" TO "postgres";

REVOKE ALL ON TABLE "public"."app_moderators" FROM "anon", "authenticated";
