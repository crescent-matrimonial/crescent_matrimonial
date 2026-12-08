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
- **Two Supabase projects exist**: the user's own project (correct URL/anon key already configured in app settings, all 3 tables populated — the canonical data source) and Bolt's built-in workspace database (was empty; tables were rebuilt there earlier during debugging). Bolt-side rebuilds do not affect the user's project.
- **Bolt-side schema** (from earlier rebuild): `people` (gender values `'Man'`/`'Woman'`, exact casing matters), `matches`, `dismissed_pairs`; all with RLS, admin-only/authenticated policies; security-lint warnings expected.
- **MIME `text/html` on module scripts = stale/mis-pathed deployment**: root cause identified as absolute `/assets/...` paths breaking when the app is served from a non-root address; server returns HTML error page for missing `/assets/index-*.js`. Fix applied in code: build now uses **relative paths** (`./assets/...`), verified in build output. Takeaway: prefer relative base paths for this project's deployments.
- Deployment propagation: Bolt preview picks up rebuilds on hard refresh; the published site requires an explicit **Publish → Update** — refreshing the old deployment never fixes it.
- Runtime crashes right after login can stem from backend state (e.g., missing tables queried by `DataProvider.refresh()` on mount), not just frontend code — check Supabase state when post-auth screens blank out. Note: user confirmed their real project has all tables with data, so on the user's project a post-login white screen points to deployment/asset issues, not missing tables.

## Open questions & assumptions

- Assumed single-admin usage; multi-user roles not supported by current RLS policies.
- The user's own Supabase project is canonical; no in-app backup exists for candidate/match data.
- Exact column mapping of the user's tables vs. app/sync expectations is unverified — if Sheets schema evolves, sync mapping may need updating.
- Whether the hosting layer could still cache an old `index.html` after Publish → Update is unconfirmed; if white screens recur post-update, check for stale HTML being served.