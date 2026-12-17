ALTER TABLE public.deposits ADD COLUMN credited_amount numeric(12,2);
ALTER TABLE public.deposits ADD CONSTRAINT deposits_credited_amount_positive CHECK (credited_amount IS NULL OR credited_amount > 0);
UPDATE public.deposits SET credited_amount = amount WHERE status = 'approved';

CREATE OR REPLACE FUNCTION public.review_deposit(_id uuid, _approve boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE d public.deposits;
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin') THEN RAISE EXCEPTION 'Forbidden'; END IF;
  SELECT * INTO d FROM public.deposits WHERE id = _id AND status = 'pending' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Deposit not pending'; END IF;
  UPDATE public.deposits
    SET status = CASE WHEN _approve THEN 'approved' ELSE 'rejected' END,
        credited_amount = CASE WHEN _approve THEN d.amount ELSE NULL END
    WHERE id = _id;
  IF _approve THEN
    UPDATE public.profiles SET balance = balance + d.amount WHERE id = d.user_id;
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.review_deposit_with_credit(_id uuid, _approve boolean, _credit_amount numeric)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE d public.deposits;
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_role(auth.uid(), 'admin') THEN RAISE EXCEPTION 'Forbidden'; END IF;
  IF _approve THEN
    IF _credit_amount IS NULL OR _credit_amount <= 0 OR _credit_amount > 9999999999.99 OR _credit_amount <> round(_credit_amount, 2) THEN
      RAISE EXCEPTION 'Credit amount must be positive and have at most two decimal places';
    END IF;
  ELSIF _credit_amount IS NOT NULL THEN
    RAISE EXCEPTION 'Credit amount must be empty when rejecting';
  END IF;
  SELECT * INTO d FROM public.deposits WHERE id = _id AND status = 'pending' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Deposit not pending'; END IF;
  UPDATE public.deposits
    SET status = CASE WHEN _approve THEN 'approved' ELSE 'rejected' END,
        credited_amount = CASE WHEN _approve THEN _credit_amount::numeric(12,2) ELSE NULL END
    WHERE id = _id;
  IF _approve THEN
    UPDATE public.profiles SET balance = balance + _credit_amount WHERE id = d.user_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Customer profile not found'; END IF;
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.review_deposit_with_credit(uuid, boolean, numeric) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_deposit_with_credit(uuid, boolean, numeric) TO authenticated;