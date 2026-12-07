CREATE OR REPLACE FUNCTION public.current_user_has_role(_role public.app_role)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles r
    WHERE r.user_id = auth.uid() AND r.role = _role
  );
$$;
REVOKE ALL ON FUNCTION public.current_user_has_role(public.app_role) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_user_has_role(public.app_role) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.can_view_attendee(_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT public.current_user_has_role('organizer')
    AND EXISTS (
      SELECT 1
      FROM public.profiles organizer
      JOIN public.events e ON e.organizer_id = organizer.id
      JOIN public.tickets t ON t.event_id = e.id
      WHERE organizer.id = auth.uid()
        AND organizer.organizer_approved
        AND t.student_id = _student_id
    );
$$;
REVOKE ALL ON FUNCTION public.can_view_attendee(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_view_attendee(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role public.app_role;
  v_university_id uuid;
  v_domains text[];
  v_full_name text;
  v_student_id text;
  v_society_name text;
  v_contact_name text;
BEGIN
  v_role := CASE WHEN lower(coalesce(NEW.raw_user_meta_data->>'signup_role', '')) = 'organizer'
    THEN 'organizer'::public.app_role ELSE 'student'::public.app_role END;
  v_full_name := trim(coalesce(NEW.raw_user_meta_data->>'full_name', ''));
  v_student_id := trim(coalesce(NEW.raw_user_meta_data->>'student_id', ''));
  v_society_name := trim(coalesce(NEW.raw_user_meta_data->>'society_name', ''));
  v_contact_name := trim(coalesce(NEW.raw_user_meta_data->>'contact_name', ''));

  SELECT u.id, u.email_domains INTO v_university_id, v_domains
  FROM public.universities u
  WHERE u.id::text = NEW.raw_user_meta_data->>'university_id' AND u.is_active;
  IF v_university_id IS NULL THEN
    RAISE EXCEPTION 'Choose an active university.';
  END IF;
  IF char_length(v_full_name) < 2 OR char_length(v_full_name) > 100 THEN
    RAISE EXCEPTION 'Enter a valid full name.';
  END IF;
  IF v_role = 'student' THEN
    IF char_length(v_student_id) < 2 OR char_length(v_student_id) > 60 THEN
      RAISE EXCEPTION 'Enter a valid student ID.';
    END IF;
    IF lower(split_part(coalesce(NEW.email, ''), '@', 2)) <> ALL(v_domains) THEN
      RAISE EXCEPTION 'Use an email domain listed for the selected university.';
    END IF;
  ELSE
    IF char_length(v_society_name) < 2 OR char_length(v_society_name) > 120 OR char_length(v_contact_name) < 2 THEN
      RAISE EXCEPTION 'Enter the society and contact name.';
    END IF;
    v_full_name := v_contact_name;
  END IF;

  INSERT INTO public.profiles (id, email, full_name, student_id, university_id, society_name, contact_name)
  VALUES (
    NEW.id,
    lower(NEW.email),
    v_full_name,
    CASE WHEN v_role = 'student' THEN v_student_id ELSE NULL END,
    v_university_id,
    CASE WHEN v_role = 'organizer' THEN v_society_name ELSE NULL END,
    CASE WHEN v_role = 'organizer' THEN v_contact_name ELSE NULL END
  );
  INSERT INTO public.user_roles (user_id, role) VALUES (NEW.id, v_role);
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.handle_new_auth_user() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER unipass_handle_auth_user
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

CREATE OR REPLACE FUNCTION public.book_event_ticket(p_event_id uuid, p_method text DEFAULT NULL)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_event public.events%ROWTYPE;
  v_ticket_id uuid;
  v_reference text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('student') THEN
    RAISE EXCEPTION 'A signed-in student account is required.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid() AND p.profile_photo_path IS NOT NULL AND p.student_id_card_path IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Upload your profile photo and student ID card before booking.';
  END IF;

  SELECT * INTO v_event FROM public.events WHERE id = p_event_id FOR UPDATE;
  IF NOT FOUND OR v_event.status <> 'published' THEN
    RAISE EXCEPTION 'This event is not available for booking.';
  END IF;
  IF now() >= v_event.sales_cutoff_at OR now() >= v_event.starts_at THEN
    RAISE EXCEPTION 'Ticket sales have closed.';
  END IF;
  IF v_event.seats_sold >= v_event.capacity THEN
    RAISE EXCEPTION 'This event is sold out.';
  END IF;
  IF v_event.price_pkr > 0 AND coalesce(p_method, '') NOT IN ('jazzcash', 'easypaisa', 'card') THEN
    RAISE EXCEPTION 'Choose a supported sandbox payment method.';
  END IF;

  UPDATE public.events SET seats_sold = seats_sold + 1, updated_at = now() WHERE id = p_event_id;
  INSERT INTO public.tickets (event_id, student_id, ticket_type, status)
  VALUES (p_event_id, auth.uid(), 'paid', 'active')
  RETURNING id INTO v_ticket_id;

  IF v_event.price_pkr > 0 THEN
    v_reference := 'UP-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
    INSERT INTO public.transactions (event_id, ticket_id, student_id, transaction_type, payment_method, provider, amount_pkr, status, reference, completed_at)
    VALUES (p_event_id, v_ticket_id, auth.uid(), 'payment', p_method, 'sandbox', v_event.price_pkr, 'succeeded', v_reference, now());
  END IF;
  RETURN v_ticket_id;
END;
$$;
REVOKE ALL ON FUNCTION public.book_event_ticket(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.book_event_ticket(uuid, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.record_mock_payment_failure(p_event_id uuid, p_method text, p_detail text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_event public.events%ROWTYPE;
  v_transaction_id uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('student') THEN
    RAISE EXCEPTION 'A signed-in student account is required.';
  END IF;
  IF coalesce(p_method, '') NOT IN ('jazzcash', 'easypaisa', 'card') OR char_length(coalesce(p_detail, '')) > 240 THEN
    RAISE EXCEPTION 'Invalid sandbox payment attempt.';
  END IF;
  SELECT * INTO v_event FROM public.events WHERE id = p_event_id AND status = 'published';
  IF NOT FOUND THEN RAISE EXCEPTION 'This event is not available.'; END IF;
  INSERT INTO public.transactions (event_id, student_id, transaction_type, payment_method, provider, amount_pkr, status, reference, detail)
  VALUES (p_event_id, auth.uid(), 'payment', p_method, 'sandbox', v_event.price_pkr, 'failed', 'UP-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12)), p_detail)
  RETURNING id INTO v_transaction_id;
  RETURN v_transaction_id;
END;
$$;
REVOKE ALL ON FUNCTION public.record_mock_payment_failure(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_mock_payment_failure(uuid, text, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.issue_complimentary_ticket(p_event_id uuid, p_student_email text, p_reason text, p_note text DEFAULT '')
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_event public.events%ROWTYPE;
  v_student public.profiles%ROWTYPE;
  v_ticket_id uuid;
  v_reason text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('organizer') OR NOT EXISTS (
    SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.organizer_approved
  ) THEN
    RAISE EXCEPTION 'An approved organizer account is required.';
  END IF;
  SELECT * INTO v_event FROM public.events WHERE id = p_event_id AND organizer_id = auth.uid() FOR UPDATE;
  IF NOT FOUND OR v_event.status <> 'published' THEN RAISE EXCEPTION 'You cannot issue a ticket for this event.'; END IF;
  IF now() >= v_event.sales_cutoff_at OR v_event.seats_sold >= v_event.capacity THEN
    RAISE EXCEPTION 'Complimentary tickets are unavailable after sales close or sellout.';
  END IF;
  IF coalesce(p_reason, '') NOT IN ('faculty', 'vip', 'sponsor', 'other') OR char_length(coalesce(p_note, '')) > 150 THEN
    RAISE EXCEPTION 'Choose a valid complimentary ticket reason.';
  END IF;
  SELECT * INTO v_student FROM public.profiles p
  WHERE lower(p.email) = lower(trim(p_student_email)) AND p.university_id = v_event.university_id
    AND EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = p.id AND r.role = 'student');
  IF NOT FOUND THEN RAISE EXCEPTION 'No student account was found at this university for that email.'; END IF;

  v_reason := CASE WHEN coalesce(trim(p_note), '') = '' THEN p_reason ELSE p_reason || ': ' || trim(p_note) END;
  UPDATE public.events SET seats_sold = seats_sold + 1, updated_at = now() WHERE id = p_event_id;
  INSERT INTO public.tickets (event_id, student_id, ticket_type, status, complimentary_reason, issued_by)
  VALUES (p_event_id, v_student.id, 'complimentary', 'active', v_reason, auth.uid())
  RETURNING id INTO v_ticket_id;
  RETURN v_ticket_id;
END;
$$;
REVOKE ALL ON FUNCTION public.issue_complimentary_ticket(uuid, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.issue_complimentary_ticket(uuid, text, text, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.cancel_ticket(p_ticket_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_ticket public.tickets%ROWTYPE;
  v_event public.events%ROWTYPE;
  v_amount numeric(10,2) := 0;
  v_method text;
  v_refund_id uuid;
  v_reference text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('student') THEN RAISE EXCEPTION 'A signed-in student account is required.'; END IF;
  SELECT * INTO v_ticket FROM public.tickets WHERE id = p_ticket_id AND student_id = auth.uid() FOR UPDATE;
  IF NOT FOUND OR v_ticket.status <> 'active' OR v_ticket.ticket_type <> 'paid' THEN RAISE EXCEPTION 'This ticket cannot be cancelled.'; END IF;
  SELECT * INTO v_event FROM public.events WHERE id = v_ticket.event_id FOR UPDATE;
  IF now() > v_event.cancellation_cutoff_at THEN RAISE EXCEPTION 'The cancellation cutoff has passed.'; END IF;

  SELECT coalesce(t.amount_pkr, 0), t.payment_method INTO v_amount, v_method
  FROM public.transactions t
  WHERE t.ticket_id = p_ticket_id AND t.transaction_type = 'payment' AND t.status = 'succeeded'
  ORDER BY t.created_at DESC LIMIT 1;
  UPDATE public.events SET seats_sold = greatest(seats_sold - 1, 0), updated_at = now() WHERE id = v_event.id;

  IF v_amount > 0 THEN
    UPDATE public.tickets SET status = 'refunded' WHERE id = p_ticket_id;
    v_reference := 'RF-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
    INSERT INTO public.refunds (event_id, ticket_id, student_id, amount_pkr, status, reference)
    VALUES (v_event.id, p_ticket_id, auth.uid(), v_amount, 'pending', v_reference)
    RETURNING id INTO v_refund_id;
    INSERT INTO public.transactions (event_id, ticket_id, student_id, transaction_type, payment_method, provider, amount_pkr, status, reference)
    VALUES (v_event.id, p_ticket_id, auth.uid(), 'refund', v_method, 'sandbox', v_amount, 'pending', v_reference);
    RETURN jsonb_build_object('ticket_id', p_ticket_id, 'refund_id', v_refund_id, 'status', 'refund_pending');
  END IF;

  UPDATE public.tickets SET status = 'cancelled' WHERE id = p_ticket_id;
  RETURN jsonb_build_object('ticket_id', p_ticket_id, 'status', 'cancelled');
END;
$$;
REVOKE ALL ON FUNCTION public.cancel_ticket(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_ticket(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.settle_mock_refund(p_refund_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_refund public.refunds%ROWTYPE;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Sign in to continue.'; END IF;
  SELECT * INTO v_refund FROM public.refunds WHERE id = p_refund_id AND student_id = auth.uid() FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Refund not found.'; END IF;
  IF v_refund.status = 'completed' THEN RETURN true; END IF;
  IF v_refund.status <> 'pending' THEN RAISE EXCEPTION 'Refund is not pending.'; END IF;
  UPDATE public.refunds SET status = 'completed', completed_at = now() WHERE id = p_refund_id;
  UPDATE public.transactions SET status = 'succeeded', completed_at = now()
  WHERE event_id = v_refund.event_id AND ticket_id = v_refund.ticket_id AND transaction_type = 'refund' AND status = 'pending';
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.settle_mock_refund(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.settle_mock_refund(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.list_event_scan_tickets(p_event_id uuid)
RETURNS TABLE(ticket_id uuid, ticket_status text, student_name text, student_number text, profile_photo_path text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('organizer') OR NOT EXISTS (
    SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.organizer_approved
  ) OR NOT EXISTS (
    SELECT 1 FROM public.events e WHERE e.id = p_event_id AND e.organizer_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'You cannot scan tickets for this event.';
  END IF;
  RETURN QUERY
  SELECT t.id, t.status, p.full_name, p.student_id, p.profile_photo_path
  FROM public.tickets t JOIN public.profiles p ON p.id = t.student_id
  WHERE t.event_id = p_event_id;
END;
$$;
REVOKE ALL ON FUNCTION public.list_event_scan_tickets(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_event_scan_tickets(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.check_in_ticket(p_ticket_id uuid, p_event_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_ticket public.tickets%ROWTYPE;
  v_name text;
  v_student_number text;
  v_photo_path text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('organizer') OR NOT EXISTS (
    SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.organizer_approved
  ) OR NOT EXISTS (
    SELECT 1 FROM public.events e WHERE e.id = p_event_id AND e.organizer_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'You cannot scan tickets for this event.';
  END IF;

  SELECT * INTO v_ticket FROM public.tickets WHERE id = p_ticket_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('status', 'invalid'); END IF;
  IF v_ticket.event_id <> p_event_id THEN RETURN jsonb_build_object('status', 'wrong_event'); END IF;
  SELECT p.full_name, p.student_id, p.profile_photo_path INTO v_name, v_student_number, v_photo_path
  FROM public.profiles p WHERE p.id = v_ticket.student_id;

  IF v_ticket.status IN ('refunded', 'cancelled') THEN
    RETURN jsonb_build_object('status', v_ticket.status, 'student_name', v_name, 'student_number', v_student_number, 'profile_photo_path', v_photo_path);
  END IF;
  IF v_ticket.status = 'checked_in' THEN
    RETURN jsonb_build_object('status', 'duplicate', 'student_name', v_name, 'student_number', v_student_number, 'profile_photo_path', v_photo_path);
  END IF;

  UPDATE public.tickets SET status = 'checked_in', checked_in_at = now() WHERE id = p_ticket_id;
  INSERT INTO public.attendance (event_id, ticket_id, student_id, scanned_by)
  VALUES (p_event_id, p_ticket_id, v_ticket.student_id, auth.uid());
  RETURN jsonb_build_object('status', 'checked_in', 'student_name', v_name, 'student_number', v_student_number, 'profile_photo_path', v_photo_path);
END;
$$;
REVOKE ALL ON FUNCTION public.check_in_ticket(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_in_ticket(uuid, uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.submit_event_feedback(p_ticket_id uuid, p_vibe_rating integer, p_ambience_rating integer, p_improvements text DEFAULT '')
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_event_id uuid;
  v_feedback_id uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT public.current_user_has_role('student') THEN RAISE EXCEPTION 'A signed-in student account is required.'; END IF;
  IF p_vibe_rating NOT BETWEEN 1 AND 5 OR p_ambience_rating NOT BETWEEN 1 AND 5 OR char_length(coalesce(p_improvements, '')) > 1000 THEN
    RAISE EXCEPTION 'Enter valid feedback ratings and a comment of at most 1,000 characters.';
  END IF;
  SELECT t.event_id INTO v_event_id
  FROM public.tickets t JOIN public.events e ON e.id = t.event_id
  JOIN public.attendance a ON a.ticket_id = t.id
  WHERE t.id = p_ticket_id AND t.student_id = auth.uid() AND t.status = 'checked_in' AND e.ends_at < now();
  IF v_event_id IS NULL THEN RAISE EXCEPTION 'Feedback is available only after an event you attended.'; END IF;
  INSERT INTO public.event_feedback (event_id, ticket_id, student_id, vibe_rating, ambience_rating, improvements)
  VALUES (v_event_id, p_ticket_id, auth.uid(), p_vibe_rating, p_ambience_rating, trim(coalesce(p_improvements, '')))
  RETURNING id INTO v_feedback_id;
  RETURN v_feedback_id;
END;
$$;
REVOKE ALL ON FUNCTION public.submit_event_feedback(uuid, integer, integer, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_event_feedback(uuid, integer, integer, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.set_organizer_approval(p_user_id uuid, p_approved boolean)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT (public.current_user_has_role('admin') OR public.current_user_has_role('super_admin')) THEN
    RAISE EXCEPTION 'Administrator access is required.';
  END IF;
  UPDATE public.profiles p SET organizer_approved = p_approved, updated_at = now()
  WHERE p.id = p_user_id AND EXISTS (
    SELECT 1 FROM public.user_roles r WHERE r.user_id = p_user_id AND r.role = 'organizer'
  );
  IF NOT FOUND THEN RAISE EXCEPTION 'Organizer account not found.'; END IF;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.set_organizer_approval(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_organizer_approval(uuid, boolean) TO authenticated;

CREATE POLICY "Visitors can view active universities" ON public.universities FOR SELECT TO anon USING (is_active);
CREATE POLICY "Signed-in members can view active universities" ON public.universities FOR SELECT TO authenticated USING (is_active);
CREATE POLICY "Super admins manage universities" ON public.universities FOR ALL TO authenticated USING (public.current_user_has_role('super_admin')) WITH CHECK (public.current_user_has_role('super_admin'));

CREATE POLICY "Members can read their own profile and authorized staff can read attendees" ON public.profiles FOR SELECT TO authenticated USING (
  id = auth.uid()
  OR public.current_user_has_role('admin')
  OR public.current_user_has_role('super_admin')
  OR public.can_view_attendee(id)
);
CREATE POLICY "Members update their own profile" ON public.profiles FOR UPDATE TO authenticated USING (id = auth.uid()) WITH CHECK (id = auth.uid());
REVOKE UPDATE (university_id) ON public.profiles FROM authenticated;
CREATE POLICY "Members can read their own roles and admins can review roles" ON public.user_roles FOR SELECT TO authenticated USING (
  user_id = auth.uid() OR public.current_user_has_role('admin') OR public.current_user_has_role('super_admin')
);

CREATE POLICY "Visitors can browse published events" ON public.events FOR SELECT TO anon USING (status = 'published');
CREATE POLICY "Members can browse published and owned events" ON public.events FOR SELECT TO authenticated USING (status = 'published' OR organizer_id = auth.uid() OR public.current_user_has_role('admin') OR public.current_user_has_role('super_admin'));
CREATE POLICY "Approved organizers create their own university events" ON public.events FOR INSERT TO authenticated WITH CHECK (
  organizer_id = auth.uid()
  AND public.current_user_has_role('organizer')
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.organizer_approved AND p.university_id = university_id)
);
CREATE POLICY "Approved organizers update their own events" ON public.events FOR UPDATE TO authenticated USING (
  organizer_id = auth.uid()
  AND public.current_user_has_role('organizer')
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.organizer_approved)
) WITH CHECK (
  organizer_id = auth.uid()
  AND public.current_user_has_role('organizer')
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.organizer_approved)
);
CREATE POLICY "Administrators update events" ON public.events FOR UPDATE TO authenticated USING (public.current_user_has_role('admin') OR public.current_user_has_role('super_admin')) WITH CHECK (public.current_user_has_role('admin') OR public.current_user_has_role('super_admin'));

CREATE POLICY "Students read their own tickets and event staff read event tickets" ON public.tickets FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (SELECT 1 FROM public.events e WHERE e.id = event_id AND e.organizer_id = auth.uid())
  OR public.current_user_has_role('admin')
  OR public.current_user_has_role('super_admin')
);
CREATE POLICY "Students read their own transactions and event staff read event transactions" ON public.transactions FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (SELECT 1 FROM public.events e WHERE e.id = event_id AND e.organizer_id = auth.uid())
  OR public.current_user_has_role('admin')
  OR public.current_user_has_role('super_admin')
);
CREATE POLICY "Students read their own refunds and event staff read event refunds" ON public.refunds FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (SELECT 1 FROM public.events e WHERE e.id = event_id AND e.organizer_id = auth.uid())
  OR public.current_user_has_role('admin')
  OR public.current_user_has_role('super_admin')
);
CREATE POLICY "Students read their attendance and event staff read event attendance" ON public.attendance FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (SELECT 1 FROM public.events e WHERE e.id = event_id AND e.organizer_id = auth.uid())
  OR public.current_user_has_role('admin')
  OR public.current_user_has_role('super_admin')
);
CREATE POLICY "Students and event staff can read feedback" ON public.event_feedback FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (SELECT 1 FROM public.events e WHERE e.id = event_id AND e.organizer_id = auth.uid())
  OR public.current_user_has_role('admin')
  OR public.current_user_has_role('super_admin')
);

CREATE POLICY "Students upload their own verification images" ON storage.objects FOR INSERT TO authenticated WITH CHECK (
  bucket_id = 'unipass-verification' AND (storage.foldername(name))[1] = auth.uid()::text
);
CREATE POLICY "Students and their event staff can read verification images" ON storage.objects FOR SELECT TO authenticated USING (
  bucket_id = 'unipass-verification'
  AND (
    (storage.foldername(name))[1] = auth.uid()::text
    OR public.current_user_has_role('admin')
    OR public.current_user_has_role('super_admin')
    OR EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id::text = (storage.foldername(name))[1] AND public.can_view_attendee(p.id)
    )
  )
);
CREATE POLICY "Students replace their own verification images" ON storage.objects FOR UPDATE TO authenticated USING (
  bucket_id = 'unipass-verification' AND (storage.foldername(name))[1] = auth.uid()::text
) WITH CHECK (
  bucket_id = 'unipass-verification' AND (storage.foldername(name))[1] = auth.uid()::text
);
CREATE POLICY "Students delete their own verification images" ON storage.objects FOR DELETE TO authenticated USING (
  bucket_id = 'unipass-verification' AND ((storage.foldername(name))[1] = auth.uid()::text OR public.current_user_has_role('admin'))
);