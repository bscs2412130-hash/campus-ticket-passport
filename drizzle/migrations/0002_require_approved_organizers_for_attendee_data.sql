DROP POLICY IF EXISTS "Students read their own tickets and event staff read event tickets" ON public.tickets;
CREATE POLICY "Students read their own tickets and event staff read event tickets" ON public.tickets FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (
    SELECT 1
    FROM public.events e
    JOIN public.profiles organizer ON organizer.id = e.organizer_id
    WHERE e.id = tickets.event_id
      AND e.organizer_id = auth.uid()
      AND organizer.organizer_approved
      AND public.current_user_has_role('organizer'::public.app_role)
  )
  OR public.current_user_has_role('admin'::public.app_role)
  OR public.current_user_has_role('super_admin'::public.app_role)
);

DROP POLICY IF EXISTS "Students read their own transactions and event staff read event transactions" ON public.transactions;
CREATE POLICY "Students read their own transactions and event staff read event transactions" ON public.transactions FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (
    SELECT 1
    FROM public.events e
    JOIN public.profiles organizer ON organizer.id = e.organizer_id
    WHERE e.id = transactions.event_id
      AND e.organizer_id = auth.uid()
      AND organizer.organizer_approved
      AND public.current_user_has_role('organizer'::public.app_role)
  )
  OR public.current_user_has_role('admin'::public.app_role)
  OR public.current_user_has_role('super_admin'::public.app_role)
);

DROP POLICY IF EXISTS "Students read their own refunds and event staff read event refunds" ON public.refunds;
CREATE POLICY "Students read their own refunds and event staff read event refunds" ON public.refunds FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (
    SELECT 1
    FROM public.events e
    JOIN public.profiles organizer ON organizer.id = e.organizer_id
    WHERE e.id = refunds.event_id
      AND e.organizer_id = auth.uid()
      AND organizer.organizer_approved
      AND public.current_user_has_role('organizer'::public.app_role)
  )
  OR public.current_user_has_role('admin'::public.app_role)
  OR public.current_user_has_role('super_admin'::public.app_role)
);

DROP POLICY IF EXISTS "Students read their attendance and event staff read event attendance" ON public.attendance;
CREATE POLICY "Students read their attendance and event staff read event attendance" ON public.attendance FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (
    SELECT 1
    FROM public.events e
    JOIN public.profiles organizer ON organizer.id = e.organizer_id
    WHERE e.id = attendance.event_id
      AND e.organizer_id = auth.uid()
      AND organizer.organizer_approved
      AND public.current_user_has_role('organizer'::public.app_role)
  )
  OR public.current_user_has_role('admin'::public.app_role)
  OR public.current_user_has_role('super_admin'::public.app_role)
);

DROP POLICY IF EXISTS "Students and event staff can read feedback" ON public.event_feedback;
CREATE POLICY "Students and event staff can read feedback" ON public.event_feedback FOR SELECT TO authenticated USING (
  student_id = auth.uid()
  OR EXISTS (
    SELECT 1
    FROM public.events e
    JOIN public.profiles organizer ON organizer.id = e.organizer_id
    WHERE e.id = event_feedback.event_id
      AND e.organizer_id = auth.uid()
      AND organizer.organizer_approved
      AND public.current_user_has_role('organizer'::public.app_role)
  )
  OR public.current_user_has_role('admin'::public.app_role)
  OR public.current_user_has_role('super_admin'::public.app_role)
);