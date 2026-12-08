# Project memory

## Product intent & audience

- **Crescent Matrimonial**: an admin-only matchmaking dashboard. A single admin signs in (Google account via Supabase auth) to manage candidate profiles ("people"), review suggested matches ("matches"), and dismiss unsuitable pairings ("dismissed_pairs").
- Candidate data originates in the user's own Google Sheets-backed Supabase project and is pulled in via a "Sync Data" action; sample data can be loaded for testing.
- Auth gates the app: login screen works, everything else lives behind the dashboard.

## Brand personality & voice

- Internal tool for a matrimonial/matchmaking operation — practical, data-focused, admin-oriented.
- Copy should be helpful about data state (e.g., empty directory until sync) and honest about destructive consequences.

## Visual design & UX direction

- Single-page dashboard layout with top actions, including a prominent **Sync Data** button and a **Load Sample Data** option for testing.
- Directory/table view of candidates with an empty state prompting sync; match review and dismiss flows operate on pairs.
- Built with Vite + React, Tailwind classes, `lucide-react` icons; modules imported via `@/` alias (per `.bolt/prompt`).

## Decisions, constraints & rationale

- **Stack**: `vite-react`; no additional UI/theme/icon packages (project convention).
- **Two Supabase projects exist**: the user's own project (canonical data source, correct URL/anon key configured, all 3 tables populated) and Bolt's built-in workspace database (rebuilt during debugging). Bolt-side rebuilds do not affect the user's project.
- **Bolt-side schema** (from earlier rebuild): `people` (gender values `'Man'`/`'Woman'`, exact casing matters), `matches`, `dismissed_pairs`; all with RLS, admin-only/authenticated policies; security-lint warnings expected.
- **Deployment/asset debugging history (white screen / MIME error)**: earlier, absolute `/assets/...` paths broke non-root serving, fixed by building with **relative paths** (`./assets/...`), verified in build output. Prefer relative base paths for deployments.
- **Hosted-site MIME bug (latest investigation)**: live site (`matchmaking-admin-da-bbb1.bolt.host`) serves HTML fine but returns **all assets (JS and CSS) with status 200 but `Content-Type: text/html`** — file contents are correct JS; browsers refuse module scripts labeled as HTML, causing the blank page/console error. Confirmed hosting-infrastructure issue, not code, build, or database. Relayed advice: republish (Publish → Update) + hard refresh; if unresolved, escalate to Bolt support (help icon) describing the header mislabeling; in-editor preview may still work via different pipeline. Reported as a hosting bug to Bolt's team.
- Deployment propagation: Bolt preview picks up rebuilds on hard refresh; the published site requires an explicit **Publish → Update** — refreshing the old deployment never fixes it.
- Runtime crashes right after login can stem from backend state (e.g., missing tables queried by `DataProvider.refresh()` on mount), not just frontend code — check Supabase state when post-auth screens blank out. On the user's real project (tables populated), a post-login white screen points to deployment/asset issues, not missing tables.

## Open questions & assumptions

- Assumed single-admin usage; multi-user roles not supported by current RLS policies.
- The user's own Supabase project is canonical; no in-app backup exists for candidate/match data.
- Exact column mapping of the user's tables vs. app/sync expectations is unverified — if Sheets schema evolves, sync mapping may need updating.
- **Unresolved**: whether the MIME `text/html` asset mislabeling on the hosted deployment is fixed after republish; if white screens persist post-Publish → Update, treat as Bolt hosting infrastructure and direct user to Bolt support rather than re-debugging the app.