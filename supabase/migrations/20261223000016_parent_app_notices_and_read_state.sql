-- 0016: Flutter parent app integration (additive, idempotent).
-- REVIEW BEFORE APPLYING: announcement_targets, announcement_reads, parent_reports and the RPC
-- parent_mark_announcements_read already appear in the generated types of the live database but had no migration
-- file in this repo. This file records them (IF NOT EXISTS / CREATE OR REPLACE) and adds parent_get_notices().
-- It does NOT replace parent_get_dashboard_data(). Compare with the live definitions before applying.

CREATE TABLE IF NOT EXISTS public.announcement_targets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL REFERENCES public.announcements(id) ON DELETE CASCADE,
  grade_id uuid REFERENCES public.grades(id) ON DELETE CASCADE,
  section_id uuid REFERENCES public.sections(id) ON DELETE CASCADE,
  student_id uuid REFERENCES public.students(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (num_nonnulls(grade_id, section_id, student_id) = 1)
);
CREATE INDEX IF NOT EXISTS announcement_targets_announcement_idx ON public.announcement_targets (announcement_id);

CREATE TABLE IF NOT EXISTS public.announcement_reads (
  announcement_id uuid NOT NULL REFERENCES public.announcements(id) ON DELETE CASCADE,
  guardian_id uuid NOT NULL REFERENCES public.guardians(id) ON DELETE CASCADE,
  read_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (announcement_id, guardian_id)
);

CREATE TABLE IF NOT EXISTS public.parent_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  guardian_id uuid NOT NULL REFERENCES public.guardians(id) ON DELETE CASCADE,
  student_id uuid REFERENCES public.students(id) ON DELETE SET NULL,
  category text NOT NULL,
  body text NOT NULL,
  device text,
  app_version text,
  status text NOT NULL DEFAULT 'new',
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.announcement_targets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcement_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_reports ENABLE ROW LEVEL SECURITY;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.announcement_targets TO authenticated;
GRANT SELECT ON public.announcement_reads, public.parent_reports TO authenticated;
GRANT ALL ON public.announcement_targets, public.announcement_reads, public.parent_reports TO service_role;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='announcement_targets' AND policyname='staff read announcement_targets') THEN
    CREATE POLICY "staff read announcement_targets" ON public.announcement_targets FOR SELECT TO authenticated USING (public.is_staff(auth.uid()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='announcement_targets' AND policyname='managers write announcement_targets') THEN
    CREATE POLICY "managers write announcement_targets" ON public.announcement_targets FOR ALL TO authenticated
      USING (public.can_manage(auth.uid())) WITH CHECK (public.can_manage(auth.uid()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='announcement_reads' AND policyname='staff read announcement_reads') THEN
    CREATE POLICY "staff read announcement_reads" ON public.announcement_reads FOR SELECT TO authenticated USING (public.is_staff(auth.uid()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='parent_reports' AND policyname='staff read parent_reports') THEN
    CREATE POLICY "staff read parent_reports" ON public.parent_reports FOR SELECT TO authenticated USING (public.is_staff(auth.uid()));
  END IF;
END $$;

-- Guardians never read these tables directly; they go through the SECURITY DEFINER RPCs below (auth.uid() scoped).

CREATE OR REPLACE FUNCTION public.parent_mark_announcements_read(p_ids uuid[])
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_guardian_id uuid;
  v_count integer;
BEGIN
  SELECT id INTO v_guardian_id FROM public.guardians WHERE user_id = auth.uid() AND status = 'active' LIMIT 1;
  IF v_guardian_id IS NULL THEN RETURN 0; END IF;
  INSERT INTO public.announcement_reads (announcement_id, guardian_id)
  SELECT a.id, v_guardian_id
  FROM public.announcements a
  WHERE a.id = ANY (p_ids[1:100])
    AND a.is_published AND a.target_audience IN ('all', 'parents')
    AND (a.expires_at IS NULL OR a.expires_at >= CURRENT_DATE)
    AND (
      NOT EXISTS (SELECT 1 FROM public.announcement_targets t WHERE t.announcement_id = a.id)
      OR EXISTS (SELECT 1 FROM public.announcement_targets t WHERE t.announcement_id = a.id AND public.parent_notice_matches(v_guardian_id, t.grade_id, t.section_id, t.student_id))
    )
  ON CONFLICT DO NOTHING;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$function$;

-- True when one of the guardian's linked students (with notifications on) matches the target row.
CREATE OR REPLACE FUNCTION public.parent_notice_matches(p_guardian uuid, p_grade uuid, p_section uuid, p_student uuid)
 RETURNS boolean
 LANGUAGE sql STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.guardian_students gs
    LEFT JOIN public.enrollments e ON e.student_id = gs.student_id AND e.status = 'active'
    LEFT JOIN public.sections sec ON sec.id = e.section_id
    WHERE gs.guardian_id = p_guardian AND gs.receives_notifications
      AND ((p_student IS NOT NULL AND gs.student_id = p_student)
        OR (p_section IS NOT NULL AND e.section_id = p_section)
        OR (p_grade IS NOT NULL AND sec.grade_id = p_grade))
  );
$function$;
REVOKE ALL ON FUNCTION public.parent_notice_matches(uuid, uuid, uuid, uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.parent_get_notices()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_g RECORD;
  v_out jsonb;
BEGIN
  SELECT * INTO v_g FROM public.guardians WHERE user_id = auth.uid() AND status = 'active' LIMIT 1;
  IF NOT FOUND THEN RETURN '[]'::jsonb; END IF;
  SELECT COALESCE(jsonb_agg(n ORDER BY (n->>'published_at') DESC), '[]'::jsonb) INTO v_out FROM (
    SELECT jsonb_build_object(
      'id', a.id, 'title', a.title, 'body', a.body, 'priority', a.priority, 'published_at', a.published_at,
      'targeted', (m.student_id IS NOT NULL), 'student_id', m.student_id, 'read_at', r.read_at) AS n
    FROM public.announcements a
    LEFT JOIN public.announcement_reads r ON r.announcement_id = a.id AND r.guardian_id = v_g.id
    LEFT JOIN LATERAL (
      SELECT gs.student_id
      FROM public.announcement_targets t
      JOIN public.guardian_students gs ON gs.guardian_id = v_g.id AND gs.receives_notifications
      LEFT JOIN public.enrollments e ON e.student_id = gs.student_id AND e.status = 'active'
      LEFT JOIN public.sections sec ON sec.id = e.section_id
      WHERE t.announcement_id = a.id
        AND (gs.student_id = t.student_id OR e.section_id = t.section_id OR sec.grade_id = t.grade_id)
      ORDER BY gs.student_id LIMIT 1
    ) m ON true
    WHERE a.is_published AND a.target_audience IN ('all', 'parents')
      AND (a.expires_at IS NULL OR a.expires_at >= CURRENT_DATE)
      AND (NOT EXISTS (SELECT 1 FROM public.announcement_targets t2 WHERE t2.announcement_id = a.id) OR m.student_id IS NOT NULL)
  ) q;
  RETURN v_out;
END;
$function$;

REVOKE ALL ON FUNCTION public.parent_mark_announcements_read(uuid[]) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.parent_get_notices() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.parent_mark_announcements_read(uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.parent_get_notices() TO authenticated;

-- Public contact fields for the app (served by /api/public/school-contact via the server key; no new anon grants).
