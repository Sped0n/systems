"""Build, promote, and propose pinned Forgejo runner images."""

import argparse
import hashlib
import json
import os
import re
import subprocess
from pathlib import Path

CONTEXT = Path("modules/nixos/server/services/runner")
DOCKERFILE = CONTEXT / "Dockerfile"
MODULE = CONTEXT / "default.nix"
BUILD_INPUTS = (
    CONTEXT / ".dockerignore",
    Path(__file__).with_name("runner-image.yml"),
    Path(__file__),
)
DIGEST = r"sha256:[0-9a-f]{64}"
BASE_PIN = re.compile(rf"^FROM (\S+)@({DIGEST})$", re.MULTILINE)
RUNNER_PIN = re.compile(r'^  runnerImage = "([^"\n]+)";$', re.MULTILINE)
INPUTS_ANNOTATION = "io.github.sped0n.runner-image.inputs"
UPGRADE_BRANCH = "automation/forgejo-runner-image"
BOT_EMAIL = "41898282+github-actions[bot]@users.noreply.github.com"
BUILDX = ("docker", "buildx", "imagetools")


def command(*args: str) -> str:
    return subprocess.run(
        args, check=True, capture_output=True, text=True, timeout=120
    ).stdout.strip()


def output(**values: str) -> None:
    with Path(os.environ["GITHUB_OUTPUT"]).open("a", encoding="utf-8") as file:
        file.writelines(f"{name}={value}\n" for name, value in values.items())


def pin(pattern: re.Pattern[str], text: str) -> re.Match[str]:
    matches = list(pattern.finditer(text))
    if len(matches) != 1:
        raise ValueError(f"Expected exactly one match for {pattern.pattern}")
    return matches[0]


def require_digest(value: str) -> str:
    if not re.fullmatch(DIGEST, value):
        raise ValueError(f"Expected a SHA-256 image digest, got {value!r}")
    return value


def with_base_digest(dockerfile: str, digest: str) -> str:
    start, end = pin(BASE_PIN, dockerfile).span(2)
    return dockerfile[:start] + require_digest(digest) + dockerfile[end:]


def fingerprint(dockerfile: str) -> str:
    # The context copies nothing; the Dockerfile, ignore rules, and build recipe
    # are the inputs. The Nix pin must not affect the fingerprint of its own image.
    parts = [dockerfile.encode(), *(path.read_bytes() for path in BUILD_INPUTS)]
    return hashlib.sha256(
        b"".join(hashlib.sha256(part).digest() for part in parts)
    ).hexdigest()


def image_digest(reference: str) -> str:
    raw = command(*BUILDX, "inspect", "--format", "{{json .Manifest}}", reference)
    return require_digest(json.loads(raw)["digest"])


def is_matching_index(index: dict, inputs: str) -> bool:
    return index.get("annotations", {}).get(
        INPUTS_ANNOTATION
    ) == inputs and has_runner_platforms(index)


def has_runner_platforms(index: dict) -> bool:
    platforms = [
        manifest.get("platform", {}) for manifest in index.get("manifests", [])
    ]
    return sorted(
        platform.get("architecture", "")
        for platform in platforms
        if platform.get("os") == "linux"
    ) == [
        "amd64",
        "arm64",
    ]


def inspect_index(reference: str) -> dict:
    return json.loads(command(*BUILDX, "inspect", "--raw", reference))


def candidate_tag(image: str, inputs: str) -> str:
    return f"{image}:candidate-{inputs}"


def plan() -> None:
    dockerfile = DOCKERFILE.read_text(encoding="utf-8")
    event = os.environ["GITHUB_EVENT_NAME"]
    image = os.environ["IMAGE"]
    new_base = ""
    candidate = None
    if event == "schedule":
        base, current = pin(BASE_PIN, dockerfile).groups()
        new_base = image_digest(base)
        if new_base == current:
            print("Upstream base image is unchanged.")
            return
        dockerfile = with_base_digest(dockerfile, new_base)

    inputs = fingerprint(dockerfile)
    if new_base:
        tag = candidate_tag(image, inputs)
        try:
            candidate = image_digest(tag)
        except subprocess.CalledProcessError as error:
            if not error.stderr.strip().endswith(f"{tag}: not found"):
                raise
        if candidate and not is_matching_index(
            inspect_index(f"{image}@{candidate}"), inputs
        ):
            raise ValueError(
                "Existing candidate does not match the planned inputs and platforms"
            )
    elif event == "push":
        module = MODULE.read_text(encoding="utf-8")
        pin_value = pin(RUNNER_PIN, module)[1]
        if pin_value.startswith(f"{image}@"):
            digest = require_digest(pin_value.removeprefix(f"{image}@"))
            if is_matching_index(inspect_index(pin_value), inputs):
                candidate = digest

    output(
        build="false" if candidate else "true",
        inputs=inputs,
        base_digest=new_base,
        candidate=candidate or "",
    )


def prepare() -> None:
    dockerfile = DOCKERFILE.read_text(encoding="utf-8")
    base_digest = os.environ["NEW_BASE_DIGEST"]
    if base_digest:
        dockerfile = with_base_digest(dockerfile, base_digest)
    if fingerprint(dockerfile) != os.environ["IMAGE_INPUTS"]:
        raise ValueError("Build inputs do not match the plan")
    if base_digest:
        DOCKERFILE.write_text(dockerfile, encoding="utf-8")


def default_head() -> str:
    return command(
        "gh",
        "api",
        "--method",
        "GET",
        f"repos/{os.environ['GITHUB_REPOSITORY']}/commits",
        "-f",
        "per_page=1",
        "--jq",
        ".[0].sha",
    )


def publish() -> None:
    image = os.environ["IMAGE"]
    revision = os.environ["GITHUB_SHA"]
    inputs = os.environ["IMAGE_INPUTS"]
    candidate = os.environ["CANDIDATE_DIGEST"]
    refresh = bool(os.environ["NEW_BASE_DIGEST"])
    tag = candidate_tag(image, inputs) if refresh else f"{image}:{revision}"

    if candidate:
        digest = require_digest(candidate)
        if not refresh:
            command(*BUILDX, "create", "--tag", tag, f"{image}@{digest}")
    else:
        sources = [
            f"{image}@{require_digest(os.environ[key])}"
            for key in ("AMD64_DIGEST", "ARM64_DIGEST")
        ]
        annotation = (
            ["--annotation", f"index:{INPUTS_ANNOTATION}={inputs}"] if refresh else []
        )
        index = json.loads(
            command(*BUILDX, "create", "--dry-run", *annotation, *sources)
        )
        if not has_runner_platforms(index) or (
            refresh and not is_matching_index(index, inputs)
        ):
            raise ValueError("Invalid amd64/arm64 image index")
        command(*BUILDX, "create", "--tag", tag, *annotation, *sources)
        digest = image_digest(tag)

    reference = f"{image}@{digest}"
    with Path(os.environ["GITHUB_STEP_SUMMARY"]).open("a", encoding="utf-8") as summary:
        summary.write(f"Runner image index: `{reference}`\n")
    if refresh:
        output(reference=reference)
    elif revision == default_head():
        command(*BUILDX, "create", "--tag", f"{image}:latest", reference)
    else:
        print("Skipped latest: this commit is no longer the default-branch head.")


def propose_upgrade() -> None:
    if os.environ["GITHUB_SHA"] != default_head():
        print(
            "Skipped opening an upgrade PR: the default branch advanced during the build."
        )
        return

    dockerfile = with_base_digest(
        DOCKERFILE.read_text(encoding="utf-8"), os.environ["NEW_BASE_DIGEST"]
    )
    if fingerprint(dockerfile) != os.environ["IMAGE_INPUTS"]:
        raise ValueError("Upgrade PR inputs do not match the candidate image")
    module = MODULE.read_text(encoding="utf-8")
    start, end = pin(RUNNER_PIN, module).span(1)
    reference = os.environ["CANDIDATE_REFERENCE"]
    repo, separator, digest = reference.partition("@")
    if not separator or repo != os.environ["IMAGE"]:
        raise ValueError("Candidate must reference the runner image by digest")
    require_digest(digest)
    DOCKERFILE.write_text(dockerfile, encoding="utf-8")
    MODULE.write_text(module[:start] + reference + module[end:], encoding="utf-8")

    # Only this job has write access to the repository. Use a lease so a concurrent
    # update cannot overwrite the automation branch between reading and pushing it.
    git = (
        "git",
        "-c",
        "credential.helper=",
        "-c",
        "credential.helper=!gh auth git-credential",
    )
    ref = f"refs/heads/{UPGRADE_BRANCH}"
    old_tip = command(*git, "ls-remote", "--refs", "origin", ref).partition("\t")[0]
    if old_tip:
        command(*git, "fetch", "--depth=1", "origin", old_tip)
        if command("git", "show", "--no-patch", "--format=%ae", old_tip) != BOT_EMAIL:
            raise ValueError(
                f"Refusing to replace {ref}: its tip was not authored by GitHub Actions"
            )
    if not old_tip or command(
        "git", "diff", "--name-only", old_tip, "--", str(DOCKERFILE), str(MODULE)
    ):
        title = "Update Forgejo runner image"
        command("git", "add", "--", str(DOCKERFILE), str(MODULE))
        command(
            "git",
            "-c",
            "user.name=github-actions[bot]",
            "-c",
            f"user.email={BOT_EMAIL}",
            "commit",
            "-m",
            title,
        )
        command(
            *git, "push", f"--force-with-lease={ref}:{old_tip}", "origin", f"HEAD:{ref}"
        )

    branch = os.environ["GITHUB_REF_NAME"]
    url = command(
        "gh",
        "api",
        "--method",
        "GET",
        f"repos/{os.environ['GITHUB_REPOSITORY']}/pulls",
        "-f",
        f"head={os.environ['GITHUB_REPOSITORY_OWNER']}:{UPGRADE_BRANCH}",
        "-f",
        f"base={branch}",
        "-f",
        "state=open",
        "--jq",
        ".[].html_url",
    )
    if not url:
        url = command(
            "gh",
            "pr",
            "create",
            "--head",
            UPGRADE_BRANCH,
            "--base",
            branch,
            "--title",
            "Update Forgejo runner image",
            "--body",
            "Updates the pinned upstream base and the published amd64/arm64 runner image together. This branch is managed by the Runner Image workflow.",
        )
    print(url)


if __name__ == "__main__":
    commands = {
        "plan": plan,
        "prepare": prepare,
        "publish": publish,
        "propose-upgrade": propose_upgrade,
    }
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=commands)
    try:
        commands[parser.parse_args().command]()
    except subprocess.CalledProcessError as error:
        raise SystemExit(
            f"{' '.join(error.cmd[:2])} failed: {error.stderr.strip() or error.stdout.strip()}"
        ) from error
