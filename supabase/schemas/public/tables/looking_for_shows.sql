-- Looking for Shows (#409, was Up for Local Bills #305): a band says it's
-- hunting for shows, and between which dates. Shared, so promoters and
-- touring bands can find it; only the band itself sets it
-- (set_looking_for_shows), so it has its own table. It stops counting once
-- the range ends, so it can't go stale.
CREATE TABLE "public"."looking_for_shows" (
  "connection_id" uuid                     NOT NULL,
  "workspace_id"  uuid                     NOT NULL,
  "open_from"     date                     NOT NULL DEFAULT CURRENT_DATE,
  "open_until"    date                     NOT NULL,
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "looking_for_shows_range" CHECK (((open_until >= open_from) AND (open_until <= (open_from + 366)))),
  CONSTRAINT "looking_for_shows_pkey" PRIMARY KEY (connection_id),
  CONSTRAINT "looking_for_shows_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "looking_for_shows_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."looking_for_shows"
  ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Signed in can view" ON "public"."looking_for_shows"
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."looking_for_shows" TO "service_role";

REVOKE ALL ON TABLE "public"."looking_for_shows" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."looking_for_shows" TO "postgres";

REVOKE ALL ON TABLE "public"."looking_for_shows" FROM "anon", "authenticated";

GRANT SELECT ON TABLE "public"."looking_for_shows" TO "authenticated";
