CREATE OR REPLACE FUNCTION public.role_instruments (
  p_role text
)
  RETURNS text[]
  LANGUAGE sql
  IMMUTABLE
  PARALLEL SAFE
  SET search_path TO ''
  AS $function$
  select coalesce(array_agg(distinct a.instrument), '{}')
  from regexp_split_to_table(lower(coalesce(p_role, '')), '\s*(?:/|,|&|\+|;|\mand\M)\s*') as part
  join (values
-- instrument aliases: begin
    ('vocals', 'vocals'),
    ('guitar', 'guitar'),
    ('bass', 'bass'),
    ('drums', 'drums'),
    ('keyboards', 'keyboards'),
    ('piano', 'piano'),
    ('organ', 'organ'),
    ('synth', 'synth'),
    ('electronics', 'electronics'),
    ('turntables', 'turntables'),
    ('percussion', 'percussion'),
    ('saxophone', 'saxophone'),
    ('trumpet', 'trumpet'),
    ('trombone', 'trombone'),
    ('clarinet', 'clarinet'),
    ('flute', 'flute'),
    ('violin', 'violin'),
    ('viola', 'viola'),
    ('cello', 'cello'),
    ('banjo', 'banjo'),
    ('mandolin', 'mandolin'),
    ('ukulele', 'ukulele'),
    ('pedal_steel', 'pedal_steel'),
    ('harmonica', 'harmonica'),
    ('accordion', 'accordion'),
    ('theremin', 'theremin'),
    ('vox', 'vocals'),
    ('vocal', 'vocals'),
    ('voice', 'vocals'),
    ('singer', 'vocals'),
    ('singing', 'vocals'),
    ('lead vocals', 'vocals'),
    ('backing vocals', 'vocals'),
    ('bvs', 'vocals'),
    ('gtr', 'guitar'),
    ('gtrs', 'guitar'),
    ('guitars', 'guitar'),
    ('lead guitar', 'guitar'),
    ('rhythm guitar', 'guitar'),
    ('acoustic guitar', 'guitar'),
    ('bass guitar', 'bass'),
    ('electric bass', 'bass'),
    ('double bass', 'bass'),
    ('upright bass', 'bass'),
    ('drum', 'drums'),
    ('kit', 'drums'),
    ('keys', 'keyboards'),
    ('key', 'keyboards'),
    ('keyboard', 'keyboards'),
    ('synths', 'synth'),
    ('synthesizer', 'synth'),
    ('synthesizers', 'synth'),
    ('electronic', 'electronics'),
    ('programming', 'electronics'),
    ('samples', 'electronics'),
    ('laptop', 'electronics'),
    ('decks', 'turntables'),
    ('perc', 'percussion'),
    ('sax', 'saxophone'),
    ('tenor sax', 'saxophone'),
    ('alto sax', 'saxophone'),
    ('baritone sax', 'saxophone'),
    ('fiddle', 'violin'),
    ('uke', 'ukulele'),
    ('steel guitar', 'pedal_steel'),
    ('lap steel', 'pedal_steel'),
    ('pedal steel', 'pedal_steel')
-- instrument aliases: end
  ) as a(alias, instrument)
    on a.alias = regexp_replace(btrim(regexp_replace(part, '[.\s]+$', '')), '\s+', ' ', 'g')
$function$;

GRANT EXECUTE ON FUNCTION "public"."role_instruments"(text) TO PUBLIC, "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."role_instruments"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."role_instruments"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."role_instruments"(text) TO "postgres";
