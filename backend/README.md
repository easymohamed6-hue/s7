# TCord API (Python)

The Railway service uses FastAPI and forwards one Discord action at a time.
Bot tokens are sent in request bodies, used in memory, and never written to
files or logged. The service does not keep a bot connected between actions.

## Deploy to Railway

1. Deploy the repository from GitHub and set the service root directory to
   `backend`.
2. Railway installs `requirements.txt` and starts the app with `Procfile`.
3. Generate an HTTPS domain and confirm `https://<domain>/health` returns
   `{"status":"ok"}`.
4. In Railway Variables, set `SUPABASE_URL` and `SUPABASE_ANON_KEY` to the
   Supabase project URL and anon/publishable key. Set
   `TCORD_ALLOWED_ORIGINS` to the exact HTTPS origin(s) hosting the web app,
   comma-separated. Leave it empty if only native apps will call the API.
5. Build the Flutter app with its service settings:

   ```powershell
   flutter build web --release `
     --dart-define=TCORD_API_BASE_URL=https://<railway-domain> `
     --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co `
     --dart-define=SUPABASE_ANON_KEY=<supabase-anon-key>
   ```

   Use the same `--dart-define` values with `flutter build apk` for Android.
   Never use a Supabase `service_role` or secret key in Railway's client-facing
   build variables or in the app.

## Supabase authentication and status switches

1. In Supabase Authentication settings, enable the Discord provider. Create an
   OAuth application in Discord Developer Portal and configure its client ID
   and client secret in Supabase. Discord's OAuth redirect URI is
   `https://<project-ref>.supabase.co/auth/v1/callback`.
2. Add `io.supabase.tcord://login-callback/` to Supabase's allowed redirect
   URLs. For web, add each exact app origin as well.
3. Run [`../supabase/app_control.sql`](../supabase/app_control.sql) and
   [`../supabase/user_profiles.sql`](../supabase/user_profiles.sql) in the
   Supabase SQL Editor. The API verifies Supabase sessions and checks both
   `app_control` and the `bot_servers` row in `tool_control` before every
   Discord action. The anonymous role can only read these status rows. The
   profile table generates each user's 8-character ID and stores the device
   type reported by the app; Row Level Security limits profile reads to their
   owner.
4. Change each row's `status` to `close` or `open` in Supabase's Table Editor
   to control app and tool availability. The API rejects actions when either
   the app or tool is closed.
5. Authenticated API requests are limited to 60 per user per minute. This
   limiter is in memory; use a shared rate-limit store before running multiple
   Railway instances.

Set `SUPABASE_ANON_KEY` to the project's anon/publishable key when building the
Flutter app and on Railway. The anon key is public; do not use a
`service_role` or secret key in the app. Keep Row Level Security enabled.

## Discord actions

- List the bot's servers, channels, and roles
- Create text channels and roles
- Send one message to a selected text channel
- Delete one selected channel or role after confirmation
- Ban one member by ID after confirmation, without deleting their messages

Discord checks the bot's permissions. Invite it only to servers you administer
and grant only the permissions the app needs.
