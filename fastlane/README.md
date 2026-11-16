fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android validate

```sh
[bundle exec] fastlane android validate
```

Validate Android build environment, signing keys, Play Store API credentials and metadata

### android build

```sh
[bundle exec] fastlane android build
```

Build signed release Android App Bundle (.aab)

### android beta

```sh
[bundle exec] fastlane android beta
```

Build and upload signed AAB to Google Play Internal Testing track

### android production

```sh
[bundle exec] fastlane android production
```

Upload verified release AAB to Google Play Production track (Requires CONFIRM_PRODUCTION_RELEASE=true)

----


## iOS

### ios validate

```sh
[bundle exec] fastlane ios validate
```

Validate iOS build environment, Xcode, CocoaPods, certificates and App Store Connect credentials

### ios build

```sh
[bundle exec] fastlane ios build
```

Build signed iOS release Archive & IPA for App Store / TestFlight

### ios beta

```sh
[bundle exec] fastlane ios beta
```

Build signed IPA and upload to TestFlight via App Store Connect API

### ios production

```sh
[bundle exec] fastlane ios production
```

Upload IPA, 6-Language Metadata, and Screenshots for App Store Review (Requires CONFIRM_PRODUCTION_RELEASE=true)

### ios upload_screenshots

```sh
[bundle exec] fastlane ios upload_screenshots
```

Upload screenshots and localized metadata to App Store Connect without re-building IPA

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
