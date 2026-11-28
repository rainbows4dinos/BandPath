CREATE TABLE "public"."home_layouts" (
  "workspace_id" uuid                     NOT NULL,
  "user_id"      uuid                     NOT NULL,
  "shown"        text[]                   NOT NULL,
  "hidden"       text[]                   NOT NULL DEFAULT '{}'::text[],
  "updated_at"   timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "home_layouts_check" CHECK (((cardinality(shown) <= 20) AND (cardinality(hidden) <= 20))),
  CONSTRAINT "home_layouts_pkey" PRIMARY KEY (workspace_id, user_id),
  CONSTRAINT "home_layouts_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT "home_layouts_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."home_layouts"
  ENABLE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."home_layouts" TO "service_role";

REVOKE ALL ON TABLE "public"."home_layouts" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."home_layouts" TO "postgres";

REVOKE ALL ON TABLE "public"."home_layouts" FROM "anon", "authenticated";
