CREATE TABLE "public"."feedback" (
  "id"           uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id"      uuid,
  "workspace_id" uuid,
  "sender_name"  text NOT NULL,
  "band_name"    text,
  CONSTRAINT "feedback_pkey" PRIMARY KEY (id),
  CONSTRAINT "feedback_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "feedback_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE SET NULL
);

ALTER TABLE "public"."feedback"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."feedback"
  ADD COLUMN "kind" public.feedback_kind NOT NULL;

ALTER TABLE "public"."feedback"
  ADD COLUMN "body" text NOT NULL;

ALTER TABLE "public"."feedback"
  ADD COLUMN "path" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "app_version" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "user_agent" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "screen" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "error_digest" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "screenshot_path" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "status" public.feedback_status NOT NULL DEFAULT 'new'::public.feedback_status;

ALTER TABLE "public"."feedback"
  ADD COLUMN "github_url" text;

ALTER TABLE "public"."feedback"
  ADD COLUMN "notified_at" timestamp WITH time zone;

ALTER TABLE "public"."feedback"
  ADD COLUMN "created_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."feedback"
  ADD COLUMN "updated_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_app_version_check" CHECK ((char_length(app_version) <= 64));

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_body_check" CHECK (((char_length(btrim(body)) >= 1) AND (char_length(btrim(body)) <= 4000)));

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_error_digest_check" CHECK ((char_length(error_digest) <= 100));

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_github_url_check" CHECK (((github_url IS NULL) OR (github_url ~ '^https://github\.com/[^\s]+$'::text)));

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_path_check" CHECK (((path IS NULL) OR ((path ~~ '/%'::text) AND (path !~~ '%?%'::text) AND (char_length(path) <= 300))));

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_screen_check" CHECK ((char_length(screen) <= 40));

ALTER TABLE "public"."feedback"
  ADD CONSTRAINT "feedback_user_agent_check" CHECK ((char_length(user_agent) <= 500));

CREATE INDEX feedback_created_idx ON public.feedback USING btree (created_at DESC);

CREATE INDEX feedback_user_idx ON public.feedback USING btree (user_id, created_at DESC);

CREATE POLICY "Testers read their own feedback; app admins read all" ON "public"."feedback"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = auth.uid()) OR public.is_app_admin()));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."feedback" TO "service_role";

REVOKE ALL ON TABLE "public"."feedback" FROM "authenticated";

GRANT SELECT ON TABLE "public"."feedback" TO "authenticated";

REVOKE ALL ON TABLE "public"."feedback" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."feedback" TO "postgres";

REVOKE ALL ON TABLE "public"."feedback" FROM "anon";
