# K10 Mail

K10 Mail is K-9 Mail with one extra feature: the side-rail account menu
("Use legacy account menu" in *Settings → General settings → Display*).

It installs under its own app ID, so Android and the Play Store treat it as a
separate app and no longer report a conflict with the official K-9 Mail.

Everything is built in Docker (or Podman). Nothing gets installed on the host.

## What lives where

| Path | Purpose |
| --- | --- |
| `k10/k10.env` | All settings: app ID, app name, upstream tag, signing folder, Docker names |
| `k10/Dockerfile` | Build image: JDK 21 + Android SDK (platform 37, build-tools 36/37) |
| `k10/build.sh` | Builds the signed APK in Docker, writes it to `k10/out/` |
| `k10/gradle.sh` | Runs any Gradle task in Docker, e.g. one module's tests |
| `k10/container-build.sh` | Runs inside the container (called by `build.sh`) |
| `k10/rebrand.sh` | Turns K-9 Mail into K10 Mail on a copy of the sources |
| `k10/create-keystore.sh` | Creates the signing key, once |
| `k10/update-upstream.sh` | Moves your changes onto a newer upstream release |
| `.signing/` | Signing key and passwords. Ignored by git. **Back it up.** |

## How the rename works (and why the diff stays small)

The git branch contains upstream K-9 Mail plus only two commits of your own:

1. `add siderail again` – the side-rail menu feature
2. `chore(k10): …` – this `k10/` folder
3. `fix(siderail): …` – adapting the side-rail module to upstream API changes
   (one such commit per upstream update that needs it)

The rename to K10 Mail is **not** committed. `k10/rebrand.sh` applies it during
each build, on a throw-away copy of the sources inside the container. It
changes:

- `applicationId` in `app-k9mail/build.gradle.kts` → `K10_APP_ID`
- the launcher name (`app_name`) in all ~65 language files → `K10_APP_NAME`
- the Gmail OAuth client ID → `K10_GMAIL_CLIENT_ID` (only if set, see "Gmail")

Java/Kotlin package names (`com.fsck.k9…`) stay as they are. Android does not
care about them; only the application ID decides whether two apps are "the
same app". This keeps `git diff K9MAIL_26_1` free of rename noise.

If upstream ever changes the lines the script edits, the script stops with an
error instead of quietly building an APK called `com.fsck.k9`.

## Build a signed APK

```bash
k10/build.sh
```

The first run takes a while (Docker image, Gradle, all dependencies). Later
runs reuse the Docker image and the Gradle volume `k10mail-gradle-home`.

Result: `k10/out/k10mail-<version>-<commit>.apk`. The script checks that the
APK has the K10 app ID and prints the signing certificate fingerprint.

The build copies the files git tracks, including uncommitted edits. New files
must be added with `git add` first, or they are left out.

Install on the phone: copy the APK over and open it, or
`adb install -r k10/out/k10mail-….apk` (adb is not part of this setup).

## The signing key

`k10/create-keystore.sh` created `.signing/` once:

- `k10-release.jks` – the key (RSA 4096, valid 100 years)
- `k9.release.signing.properties` – its random password, read by the upstream
  Gradle signing code (`build-plugin/src/main/kotlin/SigningExtensions.kt`)

Android installs an update only if it is signed with the same key as the
installed app. **If you lose this folder, you cannot update K10 Mail any
more**; you would have to uninstall it (losing local data) and install again.

- Back up `.signing/` somewhere safe (password manager, encrypted USB stick).
- Never commit it. The upstream `.gitignore` already excludes it.
- The repo sits in a Nextcloud folder, so `.signing/` is synced there too.
  That is a backup, but it also puts the key on the server. Move it out
  (set `K10_SIGNING_DIR` to an absolute path) if you do not want that.
- `create-keystore.sh` refuses to overwrite an existing key.

Fingerprint of the current key (SHA-256):
`91:30:47:84:E6:E2:8A:BB:95:A4:D5:95:B6:34:FC:DD:3C:51:7E:93:60:38:32:35:40:4F:22:54:90:A5:DF:26`

## Gmail (OAuth with your own Google client)

K-9's Google client ID is registered for `com.fsck.k9` and K-9's key, so
Google rejects it for K10. Register your own client once and put its ID into
`K10_GMAIL_CLIENT_ID` in `k10/k10.env`. `rebrand.sh` swaps it in at build
time (the redirect URI already follows the app ID, nothing else changes).

This also works for a company Google Workspace account where the admin will
not change anything, as long as K-9 Mail worked there before.

In the Google Cloud Console (console.cloud.google.com), with a **private**
Google account:

1. Create a project, e.g. "K10 Mail".
2. Set up the OAuth consent screen (Google Auth Platform):
   - Audience / user type: **External**
   - Data access / scopes: add `https://mail.google.com/`
   - Publishing status: **In production**. Do not leave it in "Testing":
     in Testing mode Google expires the login after 7 days.
   - Do not submit it for verification. It stays "unverified".
3. Create credentials → OAuth client ID → type **Android**:
   - Package name: `io.github.libnewton.k10mail` (= `K10_APP_ID`)
   - SHA-1: `56:64:73:CA:43:09:B1:7E:DD:21:A4:DF:2E:04:CE:9C:76:57:84:1C`
     (the K10 signing key in `.signing/`)
   - Advanced settings: turn on **Custom URI scheme**. Google disables it
     by default for new Android clients. Changes can take a few minutes to a
     few hours to take effect.
4. Copy the client ID (`….apps.googleusercontent.com`) into
   `K10_GMAIL_CLIENT_ID` in `k10/k10.env`, commit, run `k10/build.sh`.
5. Install the APK, add the Gmail account, choose sign in with Google.
   Google shows "Google hasn't verified this app": tap **Advanced → Go to
   K10 Mail**. You see this once per sign-in, not every day.

Why this works without an admin and without weekly logins:

- In "In production" status, logins stay valid until revoked or unused for
  about 6 months, even if the app is unverified. The 7-day limit only
  applies to "Testing".
- Google restricts unverified apps that read Gmail only once they have more
  than 100 users. You are the only user.
- Your admin allowed K-9 without approving it explicitly, so other
  unapproved apps are most likely allowed too.

What can still go wrong:

- "Access blocked by your administrator": the admin only allows apps they
  approved one by one (and approved K-9 specifically). No app-side fix.
- "invalid_request" / "Custom scheme URIs are not allowed": the custom URI
  scheme setting is off or not active yet. Wait and retry.
- Google may switch off custom URI schemes for Android clients in the future.
  That would break Gmail sign-in in K-9 as well.
- If you ever create a new signing key, add its SHA-1 to the client
  (or create a new client).

## Update to a new upstream release

```bash
k10/update-upstream.sh            # newest stable K9MAIL_* tag
k10/update-upstream.sh K9MAIL_26_0  # or a specific one
k10/build.sh
```

`update-upstream.sh` fetches tags from `origin`
(github.com/thunderbird/thunderbird-android), makes a branch `k10-v<version>`
from the tag and cherry-picks your commits onto it. If a commit does not apply
cleanly it stops and prints what to do next.

What to expect on conflicts: the side-rail commit touches a few upstream files
(`MessageHomeActivity.kt`, `GeneralSettingsDataStore.kt`, settings strings and
XML, `settings.gradle.kts`, display settings in `core/preference`). Those are
the usual conflict spots. The new module `feature/navigation/drawer/siderail`
never conflicts, but it can stop compiling if upstream changes APIs it uses;
`k10/build.sh` will show that. Check it quickly with:

```bash
k10/gradle.sh :feature:navigation:drawer:siderail:compileDebugKotlin
k10/gradle.sh :feature:navigation:drawer:siderail:testDebugUnitTest
```

Tip: the side-rail module started as a copy of the upstream drop-down drawer
(`feature/navigation/drawer/dropdown`). When it breaks, see how upstream
changed the drop-down drawer between the two tags; the same fix usually
applies:

```bash
git diff K9MAIL_25_0 K9MAIL_26_1 -- feature/navigation/drawer/dropdown
```

Upstream raises `versionCode` with every release, so the new APK installs as an
update over the old one.

## How the 26.1 port was done (Dec 2026)

1. `k10/update-upstream.sh K9MAIL_26_1` (branch `k10-v26.1`).
2. One conflict in `MessageHomeActivity.kt`: upstream moved "Manage folders"
   from the drawer to the account settings and removed `openManageFolders`
   and `launchManageFoldersScreen()`. The drop-down drawer call now matches
   upstream; the side rail keeps its "Manage folders" entry, so
   `launchManageFoldersScreen()` was added back (it now passes `account.id`).
3. Side-rail module adapted the same way upstream changed the drop-down
   drawer:
   - account IDs are `AccountId` instead of `String`
     (`UnifiedDisplayAccount.UNIFIED_ACCOUNT_ID` → `UnifiedAccountId`)
   - `LegacyAccountDto`/`LegacyAccountDtoManager` → `LegacyAccount`/`LegacyAccountManager`
     (`observeAll()`, `account.profile.name/color/avatar`)
   - `SyncAccount` no longer needs the account manager; `checkMail(accountId = …)`
   - `Avatar.Monogram`/`Avatar.Icon` need an `accountId`
   - unified inbox search uses `UnifiedAccountId` and `LocalMessageSearchType.Unified`
   - `core:logging:testing` no longer exists; unused logging deps removed,
     `disableReleaseUnitTests()` added like in the drop-down drawer

## How the 25.0 port was done (Nov 2026)

1. `git fetch origin --tags`; newest stable tag was `K9MAIL_25_0`
   (same commit as `origin/release`).
2. `git switch -c k10-v25.0 K9MAIL_25_0`
3. `git cherry-pick 4808b36f8e` (the siderail commit from `legacy-account-menu-v18.0`).
   Two conflicts:
   - `settings.gradle.kts`: kept both the new upstream `:feature:changelog:api`
     and `:feature:navigation:drawer:siderail`.
   - `DefaultDisplayVisualSettingsPreferenceManager.kt`: upstream replaced
     the `KEY_*` constants with the `DisplayVisualSettingKey` enum. Added
     `LegacyAccountMenuEnabled("legacy_account_menu")` to that enum and used
     it for reading and writing. Same stored key as before, so the setting
     survives.
4. Added the `k10/` folder and created the key.
5. First build failed: upstream moved packages between 18.0 and 25.0. Fixed
   the side-rail module the same way upstream fixed the drop-down drawer:
   - design system `…core.ui.compose.designsystem` → `net.thunderbird.components.ui.bolt`
     (now added by the build plugin, so the explicit dependency was removed)
   - `MainTheme` → `BoltTheme`, `theme2.*` → `bolt.theme.*`
   - `feature.mail.folder.api.FolderType` → `feature.mail.folder.FolderType`
   - `org.koin.androidx.compose.koinViewModel` → `org.koin.compose.viewmodel.koinViewModel`
   - `MainDispatcherHelper` → `net.thunderbird.components.ui.testing.coroutines`
   - `testTagAsResourceId` (removed upstream) → `testTag`
   - dependencies aligned with the drop-down drawer's `build.gradle.kts`
6. `k10/build.sh` → signed APK in `k10/out/`.

## Known limits

- OAuth sign-in only works for Gmail, and only with your own Google client
  (see "Gmail" above). Outlook/Microsoft, Yahoo, AOL and Fastmail use K-9's
  registrations, which are tied to `com.fsck.k9`, so they will not work.
  Accounts with a normal password work as usual.
- To move accounts from the official K-9 Mail: export settings there
  (*Settings → Export settings*) and import the file in K10 Mail.
- Only the `foss` flavour is built (no Google Play billing code). Change
  `K10_GRADLE_TASK` for `assembleFullRelease`.
