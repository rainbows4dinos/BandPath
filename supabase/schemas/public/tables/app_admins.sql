CREATE TABLE "public"."app_admins" (
  "user_id"    uuid                     NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "app_admins_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "app_admins_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "public"."app_admins"
  ENABLE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."app_admins" TO "service_role";

REVOKE ALL ON TABLE "public"."app_admins" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."app_admins" TO "postgres";

REVOKE ALL ON TABLE "public"."app_admins" FROM "anon", "authenticated";
