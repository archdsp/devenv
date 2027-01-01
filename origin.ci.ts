import { origin } from "@origin/ci";

origin({
  on: { push: { branches: ["main"] } },
  concurrency: { group: "GITHUB_MIRROR", cancelInProgress: false },
  jobs: {
    mirror: {
      image: "node:22-bookworm",
      secrets: ["GITHUB_MIRROR"],
      egress: { allow: ["github.com"] },
      steps: [
        `set -eu
test -n "$GITHUB_MIRROR"
export GIT_TERMINAL_PROMPT=0
git -c safe.directory=/workspace -c credential.helper= \\
    -c 'credential.helper=!f() { if [ "$1" = get ]; then printf "username=x-access-token\\npassword=%s\\n" "$GITHUB_MIRROR"; fi; }; f' \\
    -c http.followRedirects=false push --no-follow-tags \\
    https://github.com/archdsp/devenv.git HEAD:refs/heads/main`,
      ],
    },
  },
});
