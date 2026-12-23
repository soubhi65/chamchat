# ChamChat

A private messenger for Android, Windows and Linux. No phone number, no email, no account: you connect to people with a link or a QR code, and your profile and contacts stay on your device. Website: [cham.chat](https://cham.chat)

ChamChat is based on [SimpleX Chat](https://github.com/simplex-chat/simplex-chat) and compatible with the SimpleX network. It is not made or endorsed by SimpleX Chat Ltd. See [NOTICE.md](NOTICE.md) and the [licence](LICENSE) (AGPLv3).

**Status: test builds.** The app uses ChamChat's own message, file and call servers.

## Get a build

Open [Actions, "Build apps"](../../actions/workflows/build-apps.yml), choose the latest run and download from its Artifacts:

| Artifact | For |
| --- | --- |
| `chamchat-android` | `chamchat.apk` for almost all phones, `chamchat-armv7a.apk` for old 32-bit ones |
| `chamchat-windows` | Windows 10 and 11 installer (`.msi`) |
| `chamchat-linux` | `.deb` for Ubuntu and Debian, `.AppImage` for other distributions |

## Change ChamChat's servers

The addresses are in [ChamChat.kt](apps/multiplatform/common/src/commonMain/kotlin/chat/simplex/common/ChamChat.kt). A change reaches new profiles only.

The call relay needs a password, which is not in this repository. Put its addresses in the repository secret `CHAMCHAT_TURN_SERVERS`, or in an environment variable of that name for a local build: `turn:<user>:<password>@turn.cham.chat:3478,turns:<user>:<password>@turn.cham.chat:5349`. A build without it uses SimpleX's call servers.

## Sign the Android app

Without a signing key, each build is signed with a throwaway key, and a new build can't be installed over an old one. Add these repository secrets to sign with a permanent key: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Keep a backup of the key: if it is lost, people can't update the app.

## Take a new SimpleX release

```sh
scripts/chamchat/make-upstream-snapshot.sh v7.1.11   # adds it to the upstream branch, without SimpleX's artwork
git merge upstream
python3 scripts/chamchat/rebrand-strings.py          # renames new texts
```

Then update the tag and hashes in `scripts/chamchat/fetch-core.sh`, and the version in `NOTICE.md`.

## Where things are

- `apps/multiplatform`: the app, in Kotlin
- `src`, `simplex-chat.cabal`: the chat core, in Haskell, unchanged from SimpleX
- `scripts/chamchat`: what is specific to ChamChat's builds and branding
- `docs`: SimpleX's documentation, which still describes SimpleX
