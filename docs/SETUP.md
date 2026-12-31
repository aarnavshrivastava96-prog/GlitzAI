# GlitzAI Views dashboard setup

The dashboard page is in `docs/index.html`; its chart is `docs/views.svg`.
Daily snapshots are saved in `analytics/traffic.json` by
`.github/workflows/update-traffic.yml`.

## One-time setup

1. Create a fine-grained personal access token for this repository with **Repository permissions → Administration: Read-only**. GitHub's repository traffic endpoint requires repository administration read access.
2. In the repository, open **Settings → Secrets and variables → Actions → New repository secret**.
3. Name the secret `TRAFFIC_TOKEN` and paste the token as its value. Do not commit the token into a file.
4. Open **Settings → Pages**. Set the build source to **Deploy from a branch**, choose branch **main** and folder **/docs**, then save.
5. Open **Actions → Update GlitzAI traffic chart → Run workflow** once to test the setup.

The workflow also runs daily. The first run stores the most recent 14 days returned by GitHub; subsequent runs preserve those snapshots and append new daily data.

## Notes

- GitHub's traffic API exposes only the most recent 14 days, so the workflow must run regularly to build a longer history.
- Views and unique visitors are separate metrics. The chart plots daily views; the SVG footer reports the sum of daily unique-visitor counts, not deduplicated people across the whole period.
- The public Pages URL will be `https://aarnavshrivastava96-prog.github.io/GlitzAI/` after Pages is enabled.
