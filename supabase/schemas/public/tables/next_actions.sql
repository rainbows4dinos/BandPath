CREATE TABLE "public"."next_actions" (
  "id"            uuid NOT NULL DEFAULT gen_random_uuid(),
  "workspace_id"  uuid NOT NULL,
  "connection_id" uuid NOT NULL,
  "description"   text NOT NULL,
  "due_on"        date,
  "assignee_id"   uuid,
  CONSTRAINT "next_actions_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "next_actions_description_check" CHECK (((char_length(description) >= 1) AND (char_length(description) <= 1000))),
  CONSTRAINT "next_actions_pkey" PRIMARY KEY (id),
  CONSTRAINT "next_actions_workspace_id_assignee_id_fkey" FOREIGN KEY (workspace_id, assignee_id) REFERENCES public.workspace_members(workspace_id, user_id) ON DELETE
    SET NULL (assignee_id)
);

ALTER TABLE "public"."next_actions"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."next_actions"
  ADD COLUMN "status" public.action_status NOT NULL DEFAULT 'open'::public.action_status;

ALTER TABLE "public"."next_actions"
  ADD COLUMN "created_at" timestamp WITH time zone NOT NULL DEFAULT now();

ALTER TABLE "public"."next_actions"
  ADD COLUMN "closed_at" timestamp WITH time zone;

ALTER TABLE "public"."next_actions"
  ADD COLUMN "closed_by" uuid;

ALTER TABLE "public"."next_actions"
  ADD CONSTRAINT "next_actions_check" CHECK (((status = 'open'::public.action_status) = (closed_at IS NULL)));

CREATE INDEX next_actions_assignee_idx ON public.next_actions USING btree (assignee_id)
  WHERE (status = 'open'::public.action_status);

CREATE INDEX next_actions_connection_idx ON public.next_actions USING btree (connection_id);

CREATE INDEX next_actions_due_idx ON public.next_actions USING btree (workspace_id, due_on)
  WHERE (status = 'open'::public.action_status);

CREATE UNIQUE INDEX next_actions_one_open_idx ON public.next_actions USING btree (workspace_id, connection_id)
  WHERE (status = 'open'::public.action_status);

CREATE TRIGGER next_actions_guard
  BEFORE UPDATE ON public.next_actions
  FOR EACH ROW
  EXECUTE FUNCTION private.guard_next_action();

CREATE POLICY "Members can add" ON "public"."next_actions"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND private.can_see_connection(connection_id)));

CREATE POLICY "Members can edit" ON "public"."next_actions"
  FOR UPDATE
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)))
  WITH CHECK (((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)) AND private.can_see_connection(connection_id)));

CREATE POLICY "Members can view" ON "public"."next_actions"
  FOR SELECT
  TO "authenticated"
  USING ((workspace_id IN ( SELECT private.my_workspace_ids() AS my_workspace_ids)));

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."next_actions" TO "service_role";

ALTER TABLE "public"."next_actions"
  ADD COLUMN "created_by" uuid DEFAULT auth.uid();

ALTER TABLE "public"."next_actions"
  ADD CONSTRAINT "next_actions_workspace_id_created_by_fkey" FOREIGN KEY (workspace_id, created_by) REFERENCES public.workspace_members(workspace_id, user_id) ON DELETE
    SET NULL (created_by);

CREATE TRIGGER next_actions_stamp_created_by
  BEFORE INSERT OR UPDATE OF created_by ON public.next_actions
  FOR EACH ROW
  EXECUTE FUNCTION private.stamp_created_by();

REVOKE ALL ON TABLE "public"."next_actions" FROM "authenticated";

GRANT INSERT, SELECT, UPDATE ON TABLE "public"."next_actions" TO "authenticated";

REVOKE ALL ON TABLE "public"."next_actions" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."next_actions" TO "postgres";

REVOKE ALL ON TABLE "public"."next_actions" FROM "anon";
