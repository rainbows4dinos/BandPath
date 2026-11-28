CREATE POLICY "Members can add connection photos" ON "storage"."objects"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((bucket_id = 'connection-photos'::text) AND private.can_use_photo_path(name)));

CREATE POLICY "Members can remove connection photos" ON "storage"."objects"
  FOR DELETE
  TO "authenticated"
  USING (((bucket_id = 'connection-photos'::text) AND private.can_use_photo_path(name)));

CREATE POLICY "Members can replace connection photos" ON "storage"."objects"
  FOR UPDATE
  TO "authenticated"
  USING (((bucket_id = 'connection-photos'::text) AND private.can_use_photo_path(name)))
  WITH CHECK (((bucket_id = 'connection-photos'::text) AND private.can_use_photo_path(name)));

CREATE POLICY "Members can view connection photos" ON "storage"."objects"
  FOR SELECT
  TO "authenticated"
  USING (((bucket_id = 'connection-photos'::text) AND private.can_view_photo_path(name)));

CREATE POLICY "Testers add their own feedback screenshots" ON "storage"."objects"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((bucket_id = 'feedback-screenshots'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));

CREATE POLICY "Testers and app admins view feedback screenshots" ON "storage"."objects"
  FOR SELECT
  TO "authenticated"
  USING (((bucket_id = 'feedback-screenshots'::text) AND (((storage.foldername(name))[1] = (auth.uid())::text) OR public.is_app_admin())));
