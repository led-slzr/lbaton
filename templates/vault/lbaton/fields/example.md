---
workspace: ~/work/acme
repos: api, web
notes: acme/preferences.md, acme/tech stack.md
default_autonomy: auto
gate: make +release
gate_allow: psql .*localhost
---
Acme is the day job. `api` is the backend (Node, Postgres), `web` is the customer site and talks
only to `api`. Both deploy on merge to `main` through CI; nothing is deployed by hand.

Branches are `fix/…`, `feat/…` or `chore/…` and are never renamed. Database changes come as a
preview query plus an execute query; the preview is reviewed first. See [[preferences]] and
[[tech stack]] for the details.
