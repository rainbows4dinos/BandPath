CREATE TABLE "public"."imports" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"   uuid                     NOT NULL,
  "created_at"     timestamp with time zone NOT NULL DEFAULT now(),
  "connection_ids" uuid[]                   NOT NULL,
  CONSTRAINT "imports_connection_ids_check" CHECK ((cardinality(connection_ids) <= 1000)),
  CONSTRAINT "imports_pkey" PRIMARY KEY (id),
  CONSTRAINT "imports_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE,
  "created_by"     uuid                     DEFAULT auth.uid(),
  CONSTRAINT "imports_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL
);

ALTER TABLE "public"."imports"
  ENABLE ROW LEVEL SECURITY;

CREATE INDEX imports_workspace_idx ON public.imports USING btree (workspace_id, created_at DESC);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."imports" TO "anon", "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."imports" TO "service_role";

REVOKE ALL ON TABLE "public"."imports" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."imports" TO "postgres";
