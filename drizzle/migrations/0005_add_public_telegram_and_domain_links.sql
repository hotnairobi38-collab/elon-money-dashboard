ALTER TABLE public.site_settings ADD COLUMN IF NOT EXISTS telegram_url text NOT NULL DEFAULT '';
ALTER TABLE public.site_settings ADD COLUMN IF NOT EXISTS telegram_channel_url text NOT NULL DEFAULT '';
ALTER TABLE public.site_settings ADD COLUMN IF NOT EXISTS additional_domains text[] NOT NULL DEFAULT ARRAY[]::text[];