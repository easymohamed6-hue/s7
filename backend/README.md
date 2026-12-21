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
4. Build the Flutter app with both service settings:

   ```powershell
   flutter build web --release `
     --dart-define=TCORD_API_BASE_URL=https://<railway-domain> `
     --dart-define=SUPABASE_ANON_KEY=<supabase-anon-key>
   ```

   Use the same `--dart-define` values with `flutter build apk` for Android.
   The project URL is already configured in the app.

## Supabase status switch

Run [`../supabase/app_control.sql`](../supabase/app_control.sql) once in the
Supabase SQL Editor. It creates a one-row `app_control` table with `id = 1`
and `status = 'open'`. The anonymous role can only read that row. In Supabase's
Table Editor, change `status` to `close` to show the support screen, or back to
`open` to show the normal loading screen.

Set `SUPABASE_ANON_KEY` to the project's anon/publishable key when building the
Flutter app. Do not use a `service_role` or secret key in the app. Keep Row
Level Security enabled.

## Discord actions

- List the bot's servers, channels, and roles
- Create text channels and roles
- Send one message to a selected text channel
- Delete one selected channel or role after confirmation
- Ban one member by ID after confirmation, without deleting their messages

Discord checks the bot's permissions. Invite it only to servers you administer
and grant only the permissions the app needs.
