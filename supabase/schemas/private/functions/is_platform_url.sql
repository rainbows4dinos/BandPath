CREATE OR REPLACE FUNCTION private.is_platform_url (
  p_url text
)
  RETURNS boolean
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select lower(coalesce(p_url, '')) ~ ('^[a-z][a-z0-9+.-]*://([a-z0-9-]+\.)*('
    || 'instagram\.com|bandcamp\.com|facebook\.com|fb\.com|spotify\.com|soundcloud\.com|youtube\.com|youtu\.be'
    || '|subvert\.fm|tiktok\.com|twitter\.com|x\.com|linktr\.ee|bsky\.app|threads\.net|apple\.com|tidal\.com'
    || '|deezer\.com|discogs\.com|songkick\.com|bandsintown\.com|wikipedia\.org|beacons\.ai|linkin\.bio)(/|:|$)')
$function$;

GRANT EXECUTE ON FUNCTION "private"."is_platform_url"(text) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."is_platform_url"(text) FROM PUBLIC;
