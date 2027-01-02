# Private pilot inspection storage gate

Production project `zvdrlktlvxabbwjqxqoc` returned no storage buckets on 2026-12-15, despite tenant-scoped inspection policies. The reviewed configuration is in `supabase/production-bootstrap/current-storage-buckets.json`.

After production recovery is verified, use the Supabase Storage dashboard or supported Storage API to create `vehicle-inspection-media` as a private bucket, with a 12 MiB (12582912 bytes) limit and only image/jpeg, image/png, image/webp, image/heic. Do not enable public access, overwrite existing objects, or directly modify managed storage metadata in production. If a bucket already exists, inspect it before changing settings.

Verify metadata with a read-only query: `select id,name,public,file_size_limit,allowed_mime_types from storage.buckets where id='vehicle-inspection-media';`.

Use synthetic photos and authorized test identities to verify a member can upload to their own draft inspection and read it; reject anonymous access, another organization, a finalized inspection upload, an invalid path, disallowed MIME type and oversized upload. Clean up only test objects using the Storage API. Record evidence without tokens or customer images. A metadata check alone is not runtime acceptance. Database backup restoration does not establish storage object recovery; verify that separately before accepting customer uploads.

No production provisioning or runtime acceptance is asserted by this document.
