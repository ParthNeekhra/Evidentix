# Supabase backend

The backend uses Supabase Auth, PostgreSQL, private Storage, Row Level Security, and Edge Functions.

## Configure and deploy

1. Copy `.env.example` to `.env` and set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`.
2. Link this project to your Supabase project with the Supabase CLI: `supabase link --project-ref <project-ref>`.
3. Apply the database schema and security policies with `supabase db push`.
4. Deploy the shipment API with `supabase functions deploy create-shipment`.

The deployed Edge Function uses the caller's Supabase Auth token and the project-provided `SUPABASE_URL` and `SUPABASE_ANON_KEY`. Do not place service-role or third-party secret keys in frontend environment variables.

## Auth and API

Create accounts with `signUp` from `src/services/authService.js`, providing `email`, `password`, `fullName`, `companyName`, `phone`, `businessAddress`, and `role` (`supplier` or `shopkeeper`). A database trigger creates the matching profile. Configure email confirmation in Supabase Auth if account verification is required.

Use the functions in `src/services/backendApi.js` to list shipments, create shipment invitations, accept invitations, and create shipments. Shipment creation requires an approved supplier-shopkeeper connection. Evidence objects belong in the private `evidence` bucket under a folder named for the shipment UUID.
