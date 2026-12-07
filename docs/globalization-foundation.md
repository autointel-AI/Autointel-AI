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

The locale foundation in `src/i18n/locale.mjs` normalizes language tags, selects a saved user locale before the browser locale, exposes text direction, persists a per-user preference, updates the document language/direction, and formats money using a supplied organization currency.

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

The user's locale preference must be stored against the authenticated user profile in the database. Browser storage may be used as a fast local cache only. On sign-in, the profile preference is authoritative and should synchronize across devices. For a user without a saved preference, use the browser language when supported, otherwise English.

## Security and rollout

- Keep organization and branch data isolation unchanged.
- Do not infer country or tax jurisdiction solely from IP address.
- Enable a country only after its legal, payment, tax, privacy, and vehicle-data requirements are reviewed.
- Do not label a vendor integration as connected until provider approval and a successful technical verification are complete.
- Translate customer-facing UI, validation, notifications, emails, and accessibility labels—not only navigation labels.
- Keep original business records and user-entered content unchanged unless a deliberate translation feature is introduced.

## Implementation status

This commit adds a tested locale utility foundation and this product specification. It does not yet translate the application UI, add the profile database field, or provide a visible language selector. Those require integration work and database review before release.
