# Golden Match (folder: pair_up)

Flutter frontend of a private, invitation-based matchmaking app, for iOS and Android. The server is built
separately; until then the app runs on a mock that lives on the device.

## Run

    flutter pub get
    flutter run                                                     # mock data
    flutter run --dart-define=API_BASE_URL=https://api.example.com/v1  # real server
    flutter test

The server contract is in [docs/API.md](docs/API.md).

## Mock mode

- The one-time code is always `123456` (also printed to the console).
- Accounts, profile, settings, messages and photos are saved on the device and survive restarts.
- A new profile gets a few sample invitations, one match and one message so the screens can be tried.
- Sample members and their photos are placeholders (`lib/core/mock/`).
- Nothing answers you: no replies, no accepted invitations, no approved verification, no payments.

## Structure

    lib/
      app/        app widget, routes, dependency choice (mock or API)
      core/       theme, validation, storage, network, device services, mock data, shared widgets
      features/   one folder per feature: domain/ (models, repository contracts),
                  data/ (auth implementations), presentation/ (BLoCs/Cubits and screens)

Screens talk to BLoCs, BLoCs to repository contracts.

## Before release

- Set `API_BASE_URL`; a release build without it still runs on the mock.
- Set up Android release signing (it uses the debug key now).
- Add push messaging and a payment or in-app purchase integration.
- Have a lawyer write the Terms and Privacy Policy.
- Replace the placeholder photos (stock images of real people) and check the name for trademarks.
