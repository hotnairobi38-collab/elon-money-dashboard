# DeepShop visual refresh and Admin contact settings

## Goal
Give DeepShop a cohesive, polished proxy-shop interface and let Admin manage the public Telegram and domain links shown to customers.

## Build
- Refine the dark visual system and navigation across sign-in, the customer area, dashboard, proxy catalog, and Admin, retaining the existing blue glow, red safety note, account workflows, and checkout behavior.
- Improve the dashboard hierarchy and customer-facing links; keep the current sample catalog and label it as sample inventory rather than implying a provider is connected.
- Extend the existing public `site_settings` record with a primary Telegram URL, Telegram channel URL, and a list of additional official domains.
- Add an Admin editor for those settings using existing admin-only database access rules, and show configured links/domains on customer-facing pages. Leave Telegram/domain values blank until the owner enters them.
- Keep the existing official domain editor, payment flow, balance rules, manual deposit approval, and order delivery unchanged.

## Technical details
- Add the three settings as additive columns on `public.site_settings`; preserve the current public read and admin-only update policies.
- Expand the existing read-only public settings server function and its query to return only customer-safe settings; write settings through the current authenticated browser client so database policies enforce admin access.
- Regenerate database types after the migration, add focused validation/behavior coverage where appropriate, and verify in the preview at desktop and mobile widths.

## Not included
- Connecting a proxy API, claiming sample listings are live provider inventory, or changing the proxy/checkout business rules.
