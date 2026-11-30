-- Up for Local Bills (#305): a band says it's up for opening slots or
-- anchoring a local bill for touring bands. Shared, so promoters and touring
-- bands can find it; only the band itself sets it (set_local_bills), so it
-- has its own table, not a column other bands could change. The date is
-- when they said so, so readers can tell how fresh it is.
CREATE TABLE "public"."local_bills" (
  "connection_id" uuid                     NOT NULL,
  "workspace_id"  uuid                     NOT NULL,
  "since"         date                     NOT NULL DEFAULT CURRENT_DATE,
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "local_bills_pkey" PRIMARY KEY (connection_id),
  CONSTRAINT "local_bills_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "local_bills_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."local_bills"
  ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Signed in can view" ON "public"."local_bills"
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."local_bills" TO "service_role";

REVOKE ALL ON TABLE "public"."local_bills" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."local_bills" TO "postgres";

REVOKE ALL ON TABLE "public"."local_bills" FROM "anon", "authenticated";

GRANT SELECT ON TABLE "public"."local_bills" TO "authenticated";
