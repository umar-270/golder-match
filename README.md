# Golden Match (folder: pair_up)

Frontend-only Flutter demo of a private, invitation-based matchmaking app. Dummy data and local state; no backend.

## Run

    flutter pub get
    flutter run
    flutter test

Photos load from images.unsplash.com, so the device needs a connection. Offline, a branded placeholder is shown.

## Flow

Splash, two welcome slides (tap to move on), then eight sign-up steps: gender, name and birthday, face check, photos, Telegram, about you,
tell us more, permissions. The back arrow on the first step opens sign in.
Tabs: Discover, Invitations (sent, received, accepted; chats from the icon at the top), About Me
(height, lifestyle, goals), Profile (summary, membership and the full settings list).

## Demo notes

- Any valid email/phone with a 6+ character password signs in.
- Switch between **Man**, **Woman** and **LGBTQ+** on the Profile tab to try each side.
- A woman sees only men whose invitation to her is open (48 hours) or accepted.
- Delete My Profile resets the demo.
- "Demo: accept" on a sent invitation stands in for the reply.
- The camera, face check, gallery, system permission prompts, location, Telegram link, web login,
  support chat, chat replies and payments are all simulated. Nothing is stored after the app closes.

## Structure

    lib/
      app/        app widget (BLoC providers) and routes
      core/       theme, constants, shared widgets and animations
      features/   one folder per feature: domain/ (entities, repository contracts),
                  data/ (dummy repositories), presentation/ (BLoCs and screens)

## Before release

Replace the sample photos (they show real people from a stock library and are placeholders only),
and check the name "Golden Match" for trademark conflicts.
