# A.S.Saleh Concept
A responsive Nigerian marketplace starter built with React, Vite and Supabase. Currency is Nigerian Naira (₦).

## Features
- Responsive storefront with category filters and search
- Email magic-link authentication (no password or phone login)
- Buyer and seller role profiles
- Seller listing creation and management
- Buyer order requests and seller sales tracking
- Owner dashboard access controlled by the database role
- Supabase Row Level Security policies and Netlify configuration

## Run locally
1. Install Node.js 20+.
2. Run `npm install`.
3. Copy `.env.example` to `.env` and fill in your Supabase project URL and anon key.
4. Run `npm run dev`; production build: `npm run build`.

## Supabase setup
1. Create a Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. In Authentication > URL Configuration, add your local URL and your Netlify site URL to Site URL / Redirect URLs.
4. Enable Email provider. Supabase email confirmation/magic links must be configured in Authentication settings.
5. Set the first owner's role to admin after that email has signed in once:
   `update public.profiles set role = 'admin' where email = 'YOUR_EMAIL';`
   Run this statement only as the project owner in the Supabase SQL editor.

## Netlify deployment
1. Import this GitHub repository into Netlify.
2. Build command: `npm run build`; publish directory: `dist`.
3. Add `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, and `VITE_OWNER_EMAIL` in Site configuration > Environment variables.
4. Deploy, then add the Netlify URL to Supabase Auth redirect URLs.

## Important
This is the initial marketplace foundation. Configure Supabase and its email provider before real users sign in. Never expose the Supabase service-role key in frontend environment variables. Admin permissions are enforced by database policies, not by hiding a button in the UI. Review business, privacy, payment, moderation and consumer-protection requirements before accepting live transactions. No payment gateway or escrow is enabled in this starter.