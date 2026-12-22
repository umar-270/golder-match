# Golden Match (folder: pair_up)

Flutter frontend of a private, invitation-based matchmaking app, for iOS and Android. Sign-in, profiles
and discovery use the real server; invitations, chat and the rest still run on demo data that lives on the device.

## Run

    flutter pub get
    flutter run                                                   # server: https://riyameet.org
    flutter run --dart-define=API_BASE_URL=https://staging.example.com  # another server
    flutter test

The server contract is in [docs/API.md](docs/API.md). `backend/` belongs to the backend developer: read only.

## Demo data

- Accounts are real: registering sends a 4-digit code by email.
- The own profile and its photos are saved on the server. Settings and messages stay on the device, per user.
- A new profile gets a few sample invitations, one match and one message so the screens can be tried.
- Sample members and their photos are placeholders (`lib/core/mock/`).
- Nothing answers you: no replies, no accepted invitations, no approved verification, no payments.

## Structure

    lib/
      app/        app widget, routes, dependency choice (demo data or API)
      core/       theme, validation, storage, network, device services, mock data, shared widgets
      features/   one folder per feature: domain/ (models, repository contracts),
                  data/ (auth implementations), presentation/ (BLoCs/Cubits and screens)

Screens talk to BLoCs, BLoCs to repository contracts.

## Before release

- Move the remaining features from demo data to the server.
- Set up Android release signing (it uses the debug key now).
- Add push messaging and a payment or in-app purchase integration.
- Have a lawyer write the Terms and Privacy Policy.
- Replace the placeholder photos (stock images of real people) and check the name for trademarks.
