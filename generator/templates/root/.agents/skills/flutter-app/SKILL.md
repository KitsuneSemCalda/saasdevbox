---
name: flutter-app
description: "Flutter and Dart work for desktop and mobile clients: widgets, state, HTTP clients, tests, goldens. Use when the change is in a Flutter app. Not for web pages rendered by a server."
---

# Flutter app

- Use `flutter` and `dart` commands (`create`, `pub`, `test`, `analyze`, `format`, `fix`); follow the structure and state approach the app already has before adding a package.
- Prefer framework widgets and the app's theme over custom painting or hardcoded colors and sizes.
- Every asynchronous view has loading, empty, error and success states, and ignores results after `dispose` (`mounted`).
- Treat server data as untrusted: check status and shape; show a message that helps, not a stack trace.
- Nothing secret ships in the client. Authorization is the server's job.
- Test behavior with widget tests and a fake API checked against the contract; goldens for appearance.
- Platforms differ (input, window size, permissions, back navigation): say which ones were actually run.

For choosing Flutter checks, the [Flutter testing overview](https://docs.flutter.dev/testing/overview) describes the available test types; check the documentation for the project's SDK version.
