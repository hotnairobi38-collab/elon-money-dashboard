CREATE TABLE public.support_tickets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  subject text NOT NULL,
  status text NOT NULL DEFAULT 'open',
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT support_tickets_subject_length CHECK (char_length(btrim(subject)) BETWEEN 3 AND 120),
  CONSTRAINT support_tickets_status_valid CHECK (status IN ('open', 'answered', 'closed'))
);

CREATE INDEX support_tickets_user_created_idx ON public.support_tickets (user_id, created_at DESC);
CREATE INDEX support_tickets_status_created_idx ON public.support_tickets (status, created_at DESC);
GRANT SELECT, UPDATE ON public.support_tickets TO authenticated;
GRANT ALL ON public.support_tickets TO service_role;
ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Owners and admins can read support tickets" ON public.support_tickets
  FOR SELECT TO authenticated
  USING (user_id = (select auth.uid()) OR (select public.has_role((select auth.uid()), 'admin'::public.app_role)));
CREATE POLICY "Only admins can update support tickets" ON public.support_tickets
  FOR UPDATE TO authenticated
  USING ((select public.has_role((select auth.uid()), 'admin'::public.app_role)))
  WITH CHECK ((select public.has_role((select auth.uid()), 'admin'::public.app_role)));

CREATE TABLE public.support_ticket_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL,
  body text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT support_ticket_messages_body_length CHECK (char_length(btrim(body)) BETWEEN 1 AND 5000)
);

CREATE INDEX support_ticket_messages_ticket_created_idx ON public.support_ticket_messages (ticket_id, created_at ASC);
GRANT SELECT, INSERT ON public.support_ticket_messages TO authenticated;
GRANT ALL ON public.support_ticket_messages TO service_role;
ALTER TABLE public.support_ticket_messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Ticket owners and admins can read messages" ON public.support_ticket_messages
  FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.support_tickets t WHERE t.id = ticket_id));
CREATE POLICY "Owners and admins can send ticket messages" ON public.support_ticket_messages
  FOR INSERT TO authenticated
  WITH CHECK (
    sender_id = (select auth.uid())
    AND (
      EXISTS (
        SELECT 1 FROM public.support_tickets t
        WHERE t.id = ticket_id
          AND t.user_id = (select auth.uid())
          AND t.status <> 'closed'
      )
      OR (
        (select public.has_role((select auth.uid()), 'admin'::public.app_role))
        AND EXISTS (SELECT 1 FROM public.support_tickets t WHERE t.id = ticket_id)
      )
    )
  );

CREATE OR REPLACE FUNCTION public.create_support_ticket(_subject text, _message text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  ticket_id uuid;
  clean_subject text := btrim(_subject);
  clean_message text := btrim(_message);
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;
  IF clean_subject IS NULL OR char_length(clean_subject) NOT BETWEEN 3 AND 120 THEN
    RAISE EXCEPTION 'Subject must be between 3 and 120 characters';
  END IF;
  IF clean_message IS NULL OR char_length(clean_message) NOT BETWEEN 5 AND 5000 THEN
    RAISE EXCEPTION 'Message must be between 5 and 5000 characters';
  END IF;

  INSERT INTO public.support_tickets (user_id, subject)
  VALUES (auth.uid(), clean_subject)
  RETURNING id INTO ticket_id;

  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, body)
  VALUES (ticket_id, auth.uid(), clean_message);

  RETURN ticket_id;
END;
$$;
REVOKE ALL ON FUNCTION public.create_support_ticket(text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_support_ticket(text, text) TO authenticated, service_role;