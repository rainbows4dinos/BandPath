-- Foreign keys in a cross-table reference cycle are split out of their
-- table's file: each file loads atomically, so keeping them inline would
-- deadlock the loader (every file would need a table another pending file
-- creates). These statements apply once all referenced tables exist.

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_workspace_id_locality_id_fkey" FOREIGN KEY (workspace_id, locality_id) REFERENCES public.localities(workspace_id, id) ON DELETE SET NULL (locality_id);

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE;

ALTER TABLE "public"."connections"
  ADD CONSTRAINT "connections_workspace_id_created_by_fkey" FOREIGN KEY (workspace_id, created_by) REFERENCES public.workspace_members(workspace_id, user_id) ON DELETE
    SET NULL (created_by);
