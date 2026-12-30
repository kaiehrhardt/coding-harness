# coding-harness

[kagent](https://kagent.dev)'s Claude harness image plus `gh`, `kubectl`, `curl`, `jq`, `make`, `go`, `node`, `npm`, `bun` and `python`.

## Image

`ghcr.io/kaiehrhardt/coding-harness` (`linux/amd64` and `linux/arm64`). Each release gets two tags on the same digest:

- `<version>-kagent<kagent version>`, e.g. `1.4.0-kagent1.0.2`: shows the kagent release the image is built on, which must match the running kagent release.
- `<version>`, e.g. `1.4.0`: the same image without the kagent part.

The kagent version is also in the image label `dev.kagent.harness.version` and in the release notes. The job summary of each build shows the reference with digest.

```yaml
apiVersion: api.kagent.dev/v1alpha3
kind: Harness
spec:
  claude: {}
  workload:
    image: ghcr.io/kaiehrhardt/coding-harness:<tag>@sha256:<digest>
```

## Versions

[semantic-release](https://semantic-release.gitbook.io) picks the version from the commits on `main` since the last release, then tags it, creates the GitHub release and the image is built. Commits that make no release build no image.

| Commit | Release |
|---|---|
| `feat(kagent): …` with `BREAKING CHANGE:` (new kagent major) | major |
| `feat(kagent): …` (new kagent minor or patch), other `feat` | minor |
| `chore(deps): …` (toolchains, gh, kubectl, npm), `fix` | patch |
| `docs`, `ci`, `chore(ci)` (release tooling, actions) | none |

Renovate (Mend Renovate app) waits 3 days before it proposes a new version, against supply chain attacks. New harness releases are the exception: ghcr.io gives no release dates, so Renovate pushes them, majors included, straight to `main`, and an image for each kagent release is built soon after it comes out. Renovate merges an update only once the `check` workflow has run `npm ci` and built the image for both platforms on its branch.

## Following releases with Renovate in another repo

Renovate reads everything after the first `-` of a tag as a fixed suffix and only proposes tags with the same suffix. Pinned to `1.4.0-kagent1.0.2`, it only follows releases on the same kagent version; pinned to `1.4.0`, it follows all releases. ghcr.io gives no release dates, so a `minimumReleaseAge` there would hold the image forever. Update it together with kagent, so harness and kagent release stay in step:

```json
{
  "packageRules": [
    {
      "matchPackageNames": ["ghcr.io/kaiehrhardt/coding-harness", "<kagent chart>"],
      "groupName": "kagent",
      "minimumReleaseAgeBehaviour": "timestamp-optional"
    }
  ]
}
```
