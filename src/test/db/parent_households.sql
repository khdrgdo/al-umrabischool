-- Minimal, synthetic household data for the disposable parent-auth PostgreSQL suites.
-- Not a migration, and deliberately has no passwords, real phone numbers or PINs.
DO $$
DECLARE s uuid; a uuid; b uuid; sus uuid; a1 uuid; a2 uuid; b1 uuid;
BEGIN
  IF current_database() !~ '^t_[0-9a-f]{12}$' THEN
    RAISE EXCEPTION 'parent_households requires an isolated, disposable test database';
  END IF;
  SELECT id INTO STRICT s FROM public.schools;
  INSERT INTO public.students (school_id, student_number, full_name)
    VALUES (s,'OMR-990001','Synthetic student A1') RETURNING id INTO a1;
  INSERT INTO public.students (school_id, student_number, full_name)
    VALUES (s,'OMR-990002','Synthetic student A2') RETURNING id INTO a2;
  INSERT INTO public.students (school_id, student_number, full_name)
    VALUES (s,'OMR-990003','Synthetic student B1') RETURNING id INTO b1;
  INSERT INTO public.guardians (school_id, full_name, phone, account_code, status)
    VALUES (s,'Synthetic guardian A','0000000101','PAR-10101','active') RETURNING id INTO a;
  INSERT INTO public.guardians (school_id, full_name, phone, account_code, status)
    VALUES (s,'Synthetic guardian B','0000000202','PAR-20202','active') RETURNING id INTO b;
  INSERT INTO public.guardians (school_id, full_name, phone, account_code, status)
    VALUES (s,'Synthetic suspended guardian','0000000303','PAR-30303','suspended') RETURNING id INTO sus;
  INSERT INTO public.guardian_students (guardian_id, student_id) VALUES (a,a1),(a,a2),(b,b1),(sus,b1);
END $$;
