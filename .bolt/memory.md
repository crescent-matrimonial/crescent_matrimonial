# Project memory

## Product intent & audience

- **Crescent Matrimonial**: an admin-only matchmaking dashboard. A single admin signs in (Google account via Supabase auth) to manage candidate profiles ("people"), review suggested matches ("matches" pairs), and dismiss unsuitable pairings ("dismissed_pairs").
- Candidate data originates in Google Sheets and is pulled into the app via a "Sync Data" action on the dashboard; sample data can be loaded for testing.
- Auth gates the app: login screen works, then everything else is behind the dashboard.

## Brand personality & voice

- Internal tool for a matrimonial/matchmaking operation — practical, data-focused, admin-oriented.
- User-facing copy should be helpful about data state (e.g., empty directory until sync) and honest about destructive consequences (dropped data was unrecoverable outside Sheets).

## Visual design & UX direction

- Single-page dashboard layout with top actions, including a prominent **Sync Data** button and a **Load Sample Data** option for testing.
- Directory/table view of candidates with an empty state prompting sync; match review and dismiss flows operate on pairs.
- Built with Vite + React, Tailwind classes, `lucide-react` icons; modules imported via `@/` alias (per `.bolt/prompt`).

## Decisions, constraints & rationale

- **Stack**: `vite-react` framework; no additional UI/theme/icon packages (project convention).
- **Supabase schema (recreated after a `drop_all_bolt_tables` migration wiped it)**:
  - `people` — candidate profiles; gender constrained to values the app writes, notably `'Man'` / `'Woman'` (exact enum casing matters).
  - `matches` — matchmaking pair suggestions.
  - `dismissed_pairs` — dismissed match suggestions.
  - All tables use Row-Level Security with admin-only/shared-authenticated access policies, matching the app's single-admin design; security-lint warnings are expected and intentional.
- **Pre-drop data is gone**; the Google Sheets source is the source of truth for restoring candidates via sync.
- **MIME `text/html` on module scripts = stale deployment**: served HTML referenced hashed assets that no longer exist. Fix is a fresh `npm run build`/redeploy, not code changes. Build output uses absolute `/assets/...` paths with hashes (correct as configured).
- Runtime crashes right after login can stem from backend state (e.g., missing tables queried by `DataProvider.refresh()` on dashboard mount), not just frontend code — check Supabase state when post-auth screens blank out.

## Open questions & assumptions

- Assumed single-admin usage; multi-user roles are not supported by current RLS policies.
- Assumed Google Sheets remains the canonical data source; no in-app backup exists for candidate/match data.
- Exact columns of the recreated tables were matched to app expectations at rebuild time; if the Sheets schema evolves, sync mapping may need updating.
- Whether the deployed environment redeploys automatically on build (or needs a manual redeploy) is unconfirmed — MIME issues could recur if the host serves a cached `index.html`.