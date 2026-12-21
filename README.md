# masg

Mac App Secrets Generator. Run `masg` inside any GitHub repo to set the
Actions secrets a Developer ID signed and notarized macOS release needs:

| Secret | Source |
|---|---|
| `DEVELOPER_ID_APPLICATION_CERTIFICATE` | your Developer ID identity, exported as a base64 `.p12` |
| `DEVELOPER_ID_APPLICATION_PASSWORD` | generated password for that `.p12` |
| `KEYCHAIN_PASSWORD` | generated, for the CI runner's temporary keychain |
| `APPLE_TEAM_ID` | read from the certificate |
| `APPLE_ID` | `APPLE_ID` in the environment or `.env`; asked once if neither has it |
| `APPLE_APP_SPECIFIC_PASSWORD` | asked once, checked with Apple, kept in your login keychain |

## Requirements

- macOS with Xcode (`notarytool` checks the app-specific password)
- A paid Apple Developer account, with a Developer ID Application certificate
  and its private key in your keychain
- The [GitHub CLI](https://cli.github.com) (`gh`), logged in to an account that
  can manage the repo's secrets
- [XcodeGen](https://github.com/yonaskolb/XcodeGen), only for `--profile`

## Install

Clone this repo somewhere permanent, since the installed command links to it.
Then, inside the clone:

```sh
./install.sh   # builds the export helper and links masg into ~/.local/bin
```

## Use

```sh
cd your-mac-app
masg -n   # show the plan, change nothing
masg      # set the secrets
```

Missing secrets are set. For each one that already exists, masg asks whether
to replace it. The certificate and its password are always replaced together.
macOS asks for your password once to allow exporting the private key.

| Option | Effect |
|---|---|
| `-R`, `--repo OWNER/REPO` | use another repo than the current directory's |
| `-i`, `--identity TEXT` | choose the Developer ID identity by SHA-1 or part of its name |
| `-y`, `--yes` | replace existing secrets without asking |
| `-s`, `--skip-existing` | never replace existing secrets |
| `-n`, `--dry-run` | show the plan only |
| `--forget` | remove the stored app-specific password |

You create the app-specific password at
[account.apple.com](https://account.apple.com/account/manage) → Sign-In and
Security → App-Specific Passwords. Pressing Enter at the prompt opens that page.

### Provisioning profiles

Apps that use restricted entitlements also need a Developer ID provisioning
profile. This sets `DEVELOPER_ID_PROVISIONING_PROFILE`, and only that secret:

```sh
masg --profile com.example.app --entitlement com.apple.developer.accessory-access.usb
```

masg uses a matching profile already on your Mac. If there is none, Xcode makes
one, which registers the bundle identifier with Apple, so Xcode must be signed
in to the team's account. Repeat `--entitlement` for more capabilities.
`--profile-secret NAME` changes the name of the secret.

## Where your secrets are kept

- **`.env`** in the masg folder holds only your Apple ID. Git ignores it. See
  [.env.example](.env.example).
- **Your login keychain** holds the app-specific password.
- **The exported `.p12`** exists only in a private temporary folder, deleted
  when masg exits.
- **GitHub** gets the values through `gh secret set`, which encrypts them
  before upload.
