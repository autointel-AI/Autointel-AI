# AutoIntel dealer website inventory feed

## Purpose
The dealer inventory workflow publishes a standardized, read-only inventory feed for a dealership's own website provider or web developer. Each feed token belongs to one organization and can be paused or rotated by an owner/admin.

## Dealer workflow
1. Select a vehicle in Vehicle Acquisition & Sales.
2. Set the public asking price and customer-facing description.
3. Approve the vehicle for website publishing.
4. Approve the individual photos in the vehicle gallery.
5. Create the dealership website feed and give the one-time URL to the website provider.
6. The provider imports the feed on its schedule and downloads the approved image files into its own media library.

Only vehicles approved in `vehicle_listing_profiles` are included. Sold, wholesale-sold, disposed and deleted inventory is excluded. The feed includes current inventory status so the receiving website can unpublish or mark a vehicle unavailable when inventory changes.

## Endpoint
`GET /functions/v1/vehicle-website-feed?token=<one-time-secret>`

The secret is 256-bit random data. AutoIntel stores only its SHA-256 digest. The raw URL is shown once at creation or rotation; if lost, rotate the token and replace it in the website provider. Never publish the feed URL in public source code, browser pages, or analytics.

## Response format
The JSON response uses schema `autointel.vehicle-inventory.v1` and contains:
- vehicle identity: VIN, stock number, year, make, model, trim
- listing details: asking price, public description
- inventory details: mileage, colors, body style, drivetrain, engine, transmission, current inventory status
- photos: signed URLs for approved photos only, plus their category

Photo URLs expire after 24 hours. Website providers should download and store images in their own CMS/media library during each feed import rather than hotlinking expiring URLs.

## Operational behavior
- Pausing the connection immediately disables the feed; resuming restores it.
- Rotating the token invalidates the previous URL.
- The endpoint is read-only and scoped to one dealer organization.
- No provider password or website CMS credential is stored in this feed connection.
- This is a standard pull-feed adapter. A direct push/API integration or one-click OAuth connection requires the dealer's specific website platform, API documentation and authorization.
- The feed's last-access timestamp is visible to the dealer. Website-provider import logs remain in that provider's system until a platform-specific adapter is added.
