# tcord

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Previous repository README

# s7
ses7

## Supabase tool availability

Run [`supabase/app_control.sql`](supabase/app_control.sql) in the Supabase SQL
editor. The `app_control` row controls the whole app; each row in
`tool_control` controls one tool independently. Set its `status` to `open` or
`close`. The server hacking tool uses the `bot_servers` key.

Run [`supabase/user_profiles.sql`](supabase/user_profiles.sql) as well to
create a private profile for each authenticated account. It generates an
8-character account ID and stores the device model reported by the app. Users
can view their ID in Settings → About app; only the account owner can read
their profile through the app.

Maker Bots has its own `maker_bots` status row. Its encrypted bot records and
Railway setup are documented in [`backend/README.md`](backend/README.md).
