# Publishing LendLedger (web) — steps we followed

LendLedger is a single HTML file hosted free on **GitHub Pages**. Loans are saved per user in **Supabase** (sign-in with email/password or Google), so they follow the account across devices.

| Item | Value |
|---|---|
| Live page | https://varathana.github.io/LendLedger/ (repo name is case-sensitive) |
| GitHub repo | `varathana/LendLedger` (public) |
| Supabase project | `LendLedger`, URL `https://vgifppurhfjbpzzkgcou.supabase.co` |
| Page file | `lendledger.html` (uploaded to the repo as `index.html`) |
| Database script | `supabase.sql` |

> The Supabase **publishable/anon** key in the page is safe to publish because row-level security limits every user to their own rows. Never put the `service_role`/secret key or the Google client secret in the page.

---

## 1. Create the Supabase project
1. Sign in at https://supabase.com and click **New project**.
2. Name `lendledger`, set and save a database password, pick a nearby region (e.g. Mumbai), click **Create new project**, and wait about a minute.

## 2. Create the database table
1. **SQL Editor → New query**.
2. Paste all of `supabase.sql` and click **Run** ("Success. No rows returned").
3. **Table Editor** should now show a `loans` table.
   - The script creates the table, enables row-level security with an owner-only policy, adds an `updated_at` trigger, and grants table access to the `authenticated` role.
   - The grant matters: without `grant select, insert, update, delete on public.loans to authenticated;` newer Supabase projects reject saves with "permission denied". If you set this up from an older copy of the script, run that line on its own.

## 3. Put the project URL and key in the page
1. Project URL: **Project Settings → Data API** (use the base address, without `/rest/v1/`).
2. Key: **Project Settings → API Keys**, copy the **anon** or **publishable** key (`sb_publishable_...`). Do not use the secret/service_role key.
3. Edit the `CONFIG` block at the top of the script in `lendledger.html`:
   ```js
   const CONFIG = {
     SUPABASE_URL: 'https://<project-ref>.supabase.co',
     SUPABASE_ANON_KEY: 'sb_publishable_...'
   };
   ```
4. Quick check that the table is reachable (should print `[]`, HTTP 200):
   ```powershell
   curl.exe -s "https://<project-ref>.supabase.co/rest/v1/loans?select=id" -H "apikey: <your key>"
   ```

## 4. Publish the page on GitHub Pages
Use your **personal** GitHub account (a work/enterprise account may not allow public Pages).
1. https://github.com/new → repo `LendLedger`, **Public**, no README → **Create repository**.
2. Click **uploading an existing file**, add `lendledger.html`, but it must be named **`index.html`** in the repo (rename a copy first, or **Add file → Create new file**, name it `index.html`, paste the contents). Do not upload the `- Copy.html` file. `supabase.sql` isn't needed in the repo either. **Commit changes**.
3. Repo **Settings → Pages** → Source **Deploy from a branch**, branch **main**, folder **/ (root)** → **Save**.
4. After about a minute the site is live at `https://<user>.github.io/<RepoName>/`. The path is **case-sensitive**: `/LendLedger/` works, `/lendledger/` shows "Site not found".

## 5. Tell Supabase where the page lives
**Authentication → URL Configuration**:
- **Site URL**: `https://varathana.github.io/LendLedger/`
- **Redirect URLs**: add `https://varathana.github.io/LendLedger/` (and remove wrong-case entries).
- **Save**.

If this is skipped, Google sign-in and the password-reset email send you to `http://localhost:3000` instead of your page.

## 6. Email sign-in settings
**Authentication → Sign In / Providers → Email**: keep it enabled. Leave **Confirm email** on (recommended), or turn it off for quick testing. The built-in Supabase email sender is rate-limited, which is fine for personal use.

The page already has **Create account**, **Sign in** and **Forgot password?** (the reset link opens a "Set new password" screen).

## 7. Google sign-in (optional but enabled)
1. **Supabase → Authentication → Sign In / Providers → Google**: copy the **Callback URL**, `https://<project-ref>.supabase.co/auth/v1/callback`.
2. **Google Cloud Console** (https://console.cloud.google.com):
   - Create a new project named `LendLedger` (don't reuse the auto-created "Gemini API" project) and select it.
   - **Google Auth Platform / OAuth consent screen** → Get started: app name `LendLedger`, your support and contact email, Audience **External**, accept the policy, **Create**.
   - **Clients → Create client**: type **Web application**, name `LendLedger web`, leave JavaScript origins empty, add the Supabase **Callback URL** under **Authorized redirect URIs**, **Create**.
   - Copy the **Client ID** and **Client secret** and keep them private. Newer consoles show the secret only once.
3. **Supabase → Google provider**: enable it, paste Client ID and Client secret, **Save**.
4. **Google Auth Platform → Audience**: add your Gmail (and anyone else) under **Test users**, or click **Publish app**. While the app is in "Testing" only test users can sign in. An "unverified app" warning is normal: **Advanced → Go to LendLedger**.

## 8. Test
1. Open https://varathana.github.io/LendLedger/ → **Continue with Google** (or create an email account).
2. Add a test loan, refresh, and confirm it is still there.
3. **Supabase → Table Editor → loans**: a row with your `user_id` should appear.
4. Open the page on another device or a private window, sign in, and confirm the loan appears.
5. Delete the test loan.

## Updating the page later
Edit `lendledger.html`, then in the GitHub repo use **Add file → Upload files** (or open `index.html` → pencil icon), replace `index.html` with the new content, and commit. Pages redeploys in about a minute.

## Troubleshooting (things we hit)
| Symptom | Cause / fix |
|---|---|
| Google sign-in returns to `http://localhost:3000/#access_token=...` | Supabase **Site URL** / **Redirect URLs** not set to the GitHub Pages address (step 5). |
| `Site not found` on GitHub Pages | Wrong-case repo path, or Pages not enabled yet (step 4). |
| Signed in but no rows in the `loans` table | Missing table grant: run `grant select, insert, update, delete on public.loans to authenticated;` (step 2). Data stays in the browser and uploads automatically after the fix. |
| Google says access blocked / app not verified | Add yourself as a **Test user** or publish the app (step 7). |
| Page says it is running in local-only mode | `CONFIG` is empty, or the jsDelivr script for `supabase-js` could not load (needs internet access to `cdn.jsdelivr.net`). |
| Reset-password link goes to the wrong page | Redirect URL not on the allow-list (step 5). |

## Security notes
- Sign-in addresses that contain `#access_token=...` are live credentials. Don't paste or share them. Signing out ends the session at Supabase.
- Keep the Google client secret only inside Supabase.
- Data is protected per user by row-level security; the repo and page are public but contain no loan data.
