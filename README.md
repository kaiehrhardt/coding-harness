# coding-harness

[kagent](https://kagent.dev)'s Claude harness image plus `gh`, `curl`, `jq`, `make`, Go, Node.js, npm, Bun and Python.

Image: `ghcr.io/kaiehrhardt/coding-harness:<kagent version>-<build>` (`linux/arm64` only). Every change to the `Dockerfile` on `main` triggers a build; its job summary shows the reference with digest. The kagent version in the tag must match the running kagent release.

```yaml
apiVersion: api.kagent.dev/v1alpha3
kind: Harness
spec:
  claude: {}
  workload:
    image: ghcr.io/kaiehrhardt/coding-harness:<tag>@sha256:<digest>
```
