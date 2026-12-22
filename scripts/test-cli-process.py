"""Check the native CLI's streams and exit codes from the project root."""

import json
import os
import subprocess
from pathlib import Path


def main():
    build = Path("_build/native/debug/build/cmd/main")
    cli = next((p for p in (build / "main.exe", build / "main")
                if p.is_file() and os.access(p, os.X_OK)), None)
    if cli is None:
        raise SystemExit(f"No executable in {build}. Run moon build --target native")
    cli = cli.resolve()
    clean_env = dict(os.environ)
    clean_env.pop("MOON_CC_MESSAGE", None)

    def run(*args, message=None, code=0):
        env = clean_env.copy()
        if message is not None:
            env["MOON_CC_MESSAGE"] = message
        result = subprocess.run(
            [str(cli), *args], env=env, capture_output=True, encoding="utf-8", check=False
        )
        print(f"{args!r} (exit {result.returncode})")
        print(f"  stdout={result.stdout!r}\n  stderr={result.stderr!r}")
        assert result.returncode == code, result
        if result.returncode == 0:
            assert not result.stderr, result
            return result.stdout
        assert not result.stdout, result
        return result.stderr

    broken = "feat(api: add endpoint"
    error = json.loads(run("parse", "--json", broken, code=1))
    assert set(error) == {"error"}
    diagnostic = error["error"]
    assert diagnostic["type"] == "UnclosedScope"
    assert all(type(diagnostic[key]) is int for key in ("line", "column", "offset"))
    assert (diagnostic["line"], diagnostic["column"], diagnostic["offset"]) == (1, 5, 4)
    assert diagnostic["expected"] == ")" and diagnostic["actual"] == "(api"
    assert diagnostic["hint"].strip()
    fixed = broken.replace(":", diagnostic["expected"] + ":", 1)
    assert json.loads(run("parse", fixed, "--json")) == {
        "kind": "feat", "scope": "api", "breaking": False,
        "description": "add endpoint", "body": None, "footers": [],
    }
    assert "line 1, column 5" in run("parse", broken, code=1)
    for prefix in ("", "  ", "\t", " \t "):
        message = prefix + "feat!(api): x"
        offset = message.index("!")
        error_json = json.loads(run("parse", "--json", message, code=1))["error"]
        assert error_json["type"] == "MissingColonSpace"
        assert (error_json["line"], error_json["column"], error_json["offset"]) == (1, offset + 1, offset)
        assert f"line 1, column {offset + 1}, offset {offset}" in run("parse", message, code=1)
    assert "missing message" in run("parse", "--json", code=2)
    for message, kind in [
        ("", "EmptyMessage"), (": msg", "MissingType"),
        ("feat:x", "MissingColonSpace"), ("feat:", "EmptyDescription"),
    ]:
        payload = json.loads(run("parse", "--json", message, code=1))["error"]
        assert payload["type"] == kind, payload
        if not message:
            assert payload["actual"] == ""
    assert "requires MOON_CC_MESSAGE" in run("parse", "--json", "--from-env", code=2)
    empty_env = run("parse", "--json", "--from-env", message="", code=1)
    assert json.loads(empty_env)["error"]["type"] == "EmptyMessage"
    assert json.loads(run("parse", "--json", "--from-env", fixed, message=broken, code=1)) == error
    assert json.loads(run("parse", "--from-env", "--json", message=fixed))["scope"] == "api"
    assert json.loads(run("parse", "--json", fixed, message=broken))["scope"] == "api"
    for command in ("lint", "format"):
        assert "only valid for parse" in run(command, "--json", fixed, code=2)
    assert "unknown option" in run("parse", "--bogus", fixed, code=2)
    assert run("lint", fixed).strip() == "OK"
    assert run("format", "feat:  add api").strip() == "feat: add api"
    assert "line 1, column 4" in run("lint", "fix:no space", code=1)

    paragraph = "fix: x\n\nBody\nBREAKING CHANGE: test"
    footer_block = "fix: x\n\nBody\n\nBREAKING CHANGE: test"
    body = json.loads(run("parse", "--json", paragraph))
    assert body["breaking"] is False and not body["footers"]
    assert body["body"] == "Body\nBREAKING CHANGE: test"
    footer = json.loads(run("parse", "--json", footer_block))
    assert footer["breaking"] is True and footer["body"] == "Body"
    assert footer["footers"] == [{"token": "BREAKING CHANGE", "separator": ": ", "value": "test"}]
    for message in ("feat!: x", "feat(api)!: x"):
        commit = json.loads(run("parse", "--json", message))
        assert commit["breaking"] is True and not commit["footers"]
    print("PASS: parse, lint, format and diagnostic -> repair")


if __name__ == "__main__":
    main()
