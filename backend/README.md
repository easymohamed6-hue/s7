# TCord API (Python)

The Railway service uses FastAPI. Existing Discord actions forward one request
at a time; Maker Bots uses a background worker to keep each enabled bot
connected.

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
3. Run [`../supabase/app_control.sql`](../supabase/app_control.sql),
   [`../supabase/user_profiles.sql`](../supabase/user_profiles.sql), and
   [`../supabase/maker_bots.sql`](../supabase/maker_bots.sql) in the Supabase
   SQL Editor. Re-run `app_control.sql` if it was already applied so the
   independent `maker_bots` tool switch is added. The anonymous role can read
   only the app/tool status rows; the bot table denies access to `anon` and
   `authenticated` and is accessed by the server's service role only.
4. Change each row's `status` to `close` or `open` in Supabase's Table Editor
   to control app and tool availability. The API rejects actions when either
   the app or tool is closed.
5. Authenticated API requests are limited to 60 per user per minute. This
   limiter is in memory; use a shared rate-limit store before running multiple
   Railway instances.

Set `SUPABASE_ANON_KEY` to the project's anon/publishable key when building the
Flutter app and on Railway. The anon key is public; do not use a
`service_role` or secret key in the app. Keep Row Level Security enabled.

## Maker Bots

Add these server-only variables in Railway:

- `SUPABASE_SERVICE_ROLE_KEY`: the Supabase `service_role` key. Never add it
  to Flutter build variables or share it in chat.
- `MAKER_BOT_ENCRYPTION_KEY`: generate a Fernet key locally with
  `python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"`
  and save it as a Railway secret. Keep this key stable and backed up; losing it
  makes previously saved bot tokens unreadable.

Enter only a Discord **Bot Token** in the app, never a personal Discord account
token. The app does not save the token on the phone.

Run exactly one Railway replica for this service: the worker and API run in the
same process, and multiple replicas would attempt to connect each bot more than
once. Maker Bots tokens are checked against Discord, encrypted before storage,
and never returned to the mobile app. The bot must already be invited to the
selected server with the `bot` and `applications.commands` scopes. Grant only
`View Channel` and `Connect` for the selected voice channel; slash commands do
not require the Message Content intent.

Each bot can enable `/help`, `/ping`, and/or voice presence. The server checks
the app switch and the independent `maker_bots` switch every 15 seconds. Closing
either switch stops active bots; reopening it restarts bots that their owners
left enabled. Closing the mobile app does not stop them. An individual bot can
be stopped from its switch in the app or removed with Delete.

## Discord actions

- List the bot's servers, channels, and roles
- Create text channels and roles
- Send one message to a selected text channel
- Delete one selected channel or role after confirmation
- Ban one member by ID after confirmation, without deleting their messages

Discord checks the bot's permissions. Invite it only to servers you administer
and grant only the permissions the app needs.
