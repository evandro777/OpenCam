# Releasing

Releases are Git tags. On a `vX.Y.Z` tag, CI builds the AppImage, the Flatpak and the APK and attaches each to the GitHub release; VirusTotal then scans each and adds its report to the notes.

1. Pick the version (`1.0.0`). Update:
    - [pubspec.yaml](./pubspec.yaml) → `version: 1.0.0+1` (the number after `+` is the Android versionCode; always increase it)
    - [metainfo](./packaging/dev.opencam.opencam.metainfo.xml) → add a `<release version="1.0.0" date="YYYY-MM-DD">` entry (newest first). `flatpak.yml` fails the tag without it.
2. Run `dart format lib test && flutter analyze && flutter test`.
3. Commit, merge to `master`, wait for CI.
4. Tag and push (the tag must equal the version, or the workflows fail):

    ```sh
    git tag v1.0.0 -m "OpenCam 1.0.0"
    git push origin v1.0.0
    ```

5. Smoke-test the downloaded AppImage, Flatpak and APK.

## One-time setup

- Flatpak remote (gives users `flatpak update`; also needed for system-wide installs):
    1. Run `packaging/new-signing-key.sh`. It writes the public half to `packaging/signing-key.b64` (commit it) and the private half to `~/.local/share/opencam-flatpak-private-signing.asc`.
    2. Store the private half as the secret `FLATPAK_GPG_PRIVATE_KEY`: `gh secret set FLATPAK_GPG_PRIVATE_KEY < ~/.local/share/opencam-flatpak-private-signing.asc`. Back it up in a password manager, then delete the file. Losing it breaks every user's remote.
    3. Settings → Pages → Source: **GitHub Actions**.
    4. Settings → Environments → `github-pages` → add deployment tag rule `v*` (Pages creates it branch-only, so the first tag deploy is refused otherwise).
    Tags fail without steps 1–2. Never deploy Pages from `master`: every deploy replaces the whole site, including the Flatpak repo.
- AppImage updates: nothing to set up. The `.zsync` is built and attached to each release; `AppImageUpdate` reads the update info embedded in the file.
- VirusTotal (optional, or delete `virustotal.yml`): Settings → Secrets and variables → Actions → secret `VIRUSTOTAL_API_KEY`.

### Android

Tag builds require a release key. Branch and pull request builds without a release key use debug signing.

1. For your first signed release, create a keystore outside the repository and Dropbox. Run this with the JDK's `keytool` and enter a strong password when prompted.

    ```sh
    mkdir -p "$HOME/.local/share"
    keytool -genkeypair -storetype PKCS12 \
      -keystore "$HOME/.local/share/opencam-release.jks" \
      -alias opencam -keyalg RSA -keysize 4096 -validity 10000 \
      -dname "CN=OpenCam"
    ```

2. In GitHub, open **Settings → Secrets and variables → Actions → New repository secret** and add these three secrets.

    | Name                        | Value                                                                                                                        |
    |-----------------------------|------------------------------------------------------------------------------------------------------------------------------|
    | `ANDROID_KEYSTORE_B64`      | Copy the output of `base64 -w0 "$HOME/.local/share/opencam-release.jks"`. Omit any trailing shell prompt marker such as `%`. |
    | `ANDROID_KEYSTORE_PASSWORD` | The password you entered in `keytool`. OpenCam uses it for both the keystore and the key.                                    |
    | `ANDROID_KEY_ALIAS`         | `opencam`, or the alias in your existing keystore.                                                                           |

3. Back up the keystore file, password and alias in a password manager. Keep the keystore and its base64 contents out of Git.

If the tag build failed because the secrets were missing, rerun the failed Android workflow after adding them. To switch an existing debug install to a release-signed APK, uninstall the debug build first. Uninstalling removes saved cameras.

#### Publish to Google Play

1. Create OpenCam in [Google Play Console](https://play.google.com/console/). Its package name is `dev.opencam.opencam`. When setting up **Play App Signing**, choose **Change app signing key** and follow the prompts to provide the OpenCam release key. This keeps the signing key consistent across the GitHub APK and Google Play installs. For the one-keystore setup, use that same key to sign uploads. If you've already registered a separate Play upload key, use it for the bundle below. [Android signing guide](https://developer.android.com/studio/publish/app-signing#app-signing-google-play)
2. Check out the version you want to publish and make sure its Android version code (the number after `+` in `pubspec.yaml`) is higher than previous uploads. From the repo root, run the following in Bash. Adjust the path and alias if you're using an existing keystore. The password prompt hides input, and the subshell keeps the signing variables scoped to the build.

    ```bash
    (
      set -e
      export OPENCAM_KEYSTORE="$HOME/.local/share/opencam-release.jks"
      export OPENCAM_KEY_ALIAS=opencam
      read -rs -p "Keystore password: " OPENCAM_KEYSTORE_PASSWORD
      printf '\n'
      export OPENCAM_KEYSTORE_PASSWORD
      flutter build appbundle --release
    )
    ```

3. In Play Console, create an internal testing release and upload the generated `.aab` from `build/app/outputs/bundle/release/`. Test the Play install before promoting the release. [Flutter Android release guide](https://docs.flutter.dev/deployment/android#build-an-app-bundle)
