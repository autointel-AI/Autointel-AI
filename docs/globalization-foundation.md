# AutoIntel AI — Globalization Foundation

## Product rule

AutoIntel is a multi-country platform. A user's interface language is an individual preference; an organization's country, legal entity, currency, tax profile, and regional integrations are organization-level settings.

## Initial interface locales

- English (`en`) — default
- Spanish (`es`)
- Arabic (`ar`) — full right-to-left layout
- French (`fr`)
- German (`de`)
- Portuguese (`pt`)

The locale foundation in `src/i18n/locale.mjs` normalizes language tags, selects a saved user locale before the browser locale, exposes text direction, caches a per-user preference locally, updates the document language/direction, and formats money using a supplied organization currency. The authenticated workspace language selector now reads and writes the user's cloud preference.

## Preference and configuration boundaries

### Per-user preferences
- Interface language
- Date and number display preferences
- Optional time-zone preference

### Organization settings
- Country and supported operating region
- Base currency and accounting currency
- Tax configuration
- Address and phone formats
- Enabled business modules and regional provider integrations

A user's language selection must never change the organization's currency, tax settings, or legal configuration.

## Account and device behavior

The user's locale preference is stored in `public.user_preferences`, keyed only by the authenticated `auth.users.id`. Browser storage is a fast local cache. On sign-in, the cloud preference is authoritative and synchronizes across devices. For a user without a saved preference, the supported browser language is used and saved to the cloud.

## Security and rollout

- Keep organization and branch data isolation unchanged.
- Do not infer country or tax jurisdiction solely from IP address.
- Enable a country only after its legal, payment, tax, privacy, and vehicle-data requirements are reviewed.
- Do not label a vendor integration as connected until provider approval and a successful technical verification are complete.
- Translate customer-facing UI, validation, notifications, emails, and accessibility labels—not only navigation labels.
- Keep original business records and user-entered content unchanged unless a deliberate translation feature is introduced.

## Implementation status

The visible language selector, cloud preference read/write flow, and localized workspace navigation labels are committed on `feature/globalization-foundation`. The `user_preferences` table and own-row RLS policies have been provisioned and verified on the isolated Supabase preview project (`nucesjqlrtejvotqyhch`) only. Production Supabase was not changed. The table grants Data API access only to `authenticated`; `anon` and `public` privileges are revoked. Policies restrict SELECT, INSERT, UPDATE, and DELETE to `(select auth.uid()) = user_id`, with UPDATE also enforcing the same condition in `WITH CHECK`.

Before production rollout, create and review a formal Supabase migration using the Supabase CLI, apply it to the intended environment, and verify the policy behavior with authenticated test accounts. This work has not been applied to production. A GitHub Actions workflow now runs the automated locale tests and production build on pushes to this branch and pull requests targeting the feature base. The GitHub Actions test and build job passed on an earlier commit before the latest navigation translation changes. A fresh run for the newest commits has not yet been returned, so current-head test/build success is not claimed. The selector changes document language and direction, but most app copy is still English; full translation is a separate milestone.
