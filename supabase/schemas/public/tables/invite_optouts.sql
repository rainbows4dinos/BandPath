CREATE TABLE "public"."invite_optouts" (
  "email"      text                     NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "invite_optouts_email_check" CHECK ((email = lower(btrim(email)))),
  CONSTRAINT "invite_optouts_pkey" PRIMARY KEY (email)
);

ALTER TABLE "public"."invite_optouts"
  ENABLE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."invite_optouts" TO "service_role";

REVOKE ALL ON TABLE "public"."invite_optouts" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."invite_optouts" TO "postgres";

REVOKE ALL ON TABLE "public"."invite_optouts" FROM "anon", "authenticated";
