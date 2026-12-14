# deeplink_x_android

The Android implementation of `deeplink_x`.

## Compatibility

Version 2.0.1 supports DeeplinkX 2.0 and requires Flutter 3.50.0 and Dart 3.14.0. Launch URLs and installed packages, check package availability, and access Android activities, choosers, intent URIs, broadcasts and services through `DeeplinkX().androidIntents`. Android requires API 24 or later.

## Usage

This package is **endorsed**, which means you can simply use `deeplink_x`
normally. This package will be automatically included in your app when you do,
so you do not need to add it to your `pubspec.yaml`.

However, if you `import` this package to use any of its APIs directly, you
should add it to your `pubspec.yaml` as usual.

Keep native HTTP and HTTPS launches inside the requested package. Distinguish missing applications and handlers from host errors.
