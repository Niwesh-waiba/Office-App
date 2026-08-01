# Microsoft Login + Outlook Calendar — Setup

The code for **Continue with Microsoft** and the **home-screen Outlook calendar**
is already written. Both rely on one Azure AD (Microsoft Entra) app registration
wired into Firebase Auth. Do the steps below once; until they're done, the
Microsoft button will error and the calendar will just show **Connect Outlook**.

How it works: signing in with Microsoft (or tapping **Connect Outlook**) runs
Firebase's Microsoft OAuth flow, requesting the `Calendars.Read` scope. Firebase
hands back a Microsoft Graph access token, which the app uses to read
`GET /me/calendarView`. The token lives in memory for the session; when it lapses
(~1 h) the app silently re-acquires one (usually with no prompt if the Microsoft
session cookie is still alive).

---

## 1. Register an app in Azure (Microsoft Entra)

1. Go to <https://portal.azure.com> → **Microsoft Entra ID** → **App registrations**
   → **New registration**.
2. **Name:** `Claros Team`.
3. **Supported account types:** choose one:
   - *Accounts in this organizational directory only* → locks sign-in to your
     company tenant (recommended for an internal app), **or**
   - *Accounts in any org directory and personal Microsoft accounts* → matches
     the app's default `tenant: 'common'`.
4. **Redirect URI:** platform **Web**, value:
   ```
   https://claros-team.firebaseapp.com/__/auth/handler
   ```
   (This is Firebase's OAuth handler — it's the redirect even for the Android/iOS
   apps, because Firebase brokers the flow.)
5. **Register**. Copy the **Application (client) ID** and **Directory (tenant) ID**.

## 2. Add a client secret

App registration → **Certificates & secrets** → **New client secret** → copy the
secret **Value** (not the Secret ID) immediately — it's shown only once.

## 3. Grant the Graph permissions

App registration → **API permissions** → **Add a permission** → **Microsoft Graph**
→ **Delegated permissions**, add:

- `openid`, `profile`, `email`, `offline_access`
- `User.Read`
- `Calendars.Read`

Then click **Grant admin consent for <tenant>** (needed so users aren't each
prompted, and required if your tenant restricts consent).

## 4. Enable Microsoft in Firebase

Firebase Console → **Authentication → Sign-in method → Add new provider →
Microsoft**:

- Paste the **Application (client) ID** and **client secret Value** from steps 1–2.
- Save.
- Under **Authentication → Settings → Authorized domains**, confirm
  `claros-team.firebaseapp.com`, `claros-team.web.app`, and `localhost` are listed
  (they are by default).

## 5. (Optional) Lock sign-in to your tenant

The app requests `tenant: 'common'` by default (see
`_microsoftProvider()` in `lib/features/auth/services/auth_service.dart`). To
restrict sign-in to your company only, change `'common'` to your **Directory
(tenant) ID** from step 1, and pick the single-tenant option in step 1.3.

## 6. Platform notes

- **Android:** no manifest changes. Firebase brokers the flow in a Chrome Custom
  Tab via the handler URL above. The debug/release **SHA-1/SHA-256** you already
  registered for Google is all that's needed.
- **iOS:** no extra URL scheme beyond the Google reversed-client-id already in
  `Info.plist` — Firebase uses an `ASWebAuthenticationSession` to the handler URL.
- **Web:** works through `signInWithPopup`; just keep the authorized domains from
  step 4.

## 7. Try it

1. `flutter run`.
2. On the login screen tap **Continue with Microsoft** → sign in → consent once to
   Calendar access.
3. On **Home**, the calendar card fills with your Outlook events; tap any day to
   see its agenda. If you signed in with Google instead, tap **Connect Outlook**
   on that card to link Microsoft and pull your events.

### Troubleshooting

- **Button errors immediately / `auth/operation-not-allowed`** → provider not
  enabled in Firebase (step 4).
- **`AADSTS650053` / consent errors** → the `Calendars.Read` permission or admin
  consent is missing (step 3).
- **Redirect / `AADSTS50011` mismatch** → the redirect URI in Azure doesn't
  exactly match `https://claros-team.firebaseapp.com/__/auth/handler` (step 1.4).
- **Calendar stuck on "Connect Outlook"** → sign-in succeeded but no Graph token;
  almost always missing `Calendars.Read` consent.
