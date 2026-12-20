#!/usr/bin/env python3
"""App Store Connect API helper (no SDK): JWT (ES256) + get / post / patch / delete.

    python3 scripts/asc.py get  'builds?filter[app]=APP_ID&limit=1'
    python3 scripts/asc.py patch 'betaBuildLocalizations/ID' body.json
    python3 scripts/asc.py post 'profiles' body.json

Key: AuthKey_<KEY_ID>.p8 under ~/.appstoreconnect/private_keys/ (or $ASC_KEY_PATH).
Credentials come from env (ASC_KEY_ID, ASC_ISSUER_ID) or the defaults below.
"""
import json, os, sys, time, pathlib, urllib.request, urllib.error

import jwt

KEY_ID = os.environ.get("ASC_KEY_ID", "D4F2934TPM")
ISSUER_ID = os.environ.get("ASC_ISSUER_ID", "ec4f1324-c287-4625-b391-5ed8cd34ce65")
HOST = "https://api.appstoreconnect.apple.com"
KEY_PATH = os.environ.get("ASC_KEY_PATH") or str(
    pathlib.Path.home() / ".appstoreconnect" / "private_keys" / f"AuthKey_{KEY_ID}.p8"
)


def token() -> str:
    now = int(time.time())
    with open(KEY_PATH, "rb") as f:
        key = f.read()
    return jwt.encode(
        {"iss": ISSUER_ID, "iat": now, "exp": now + 15 * 60, "aud": "appstoreconnect-v1"},
        key, algorithm="ES256", headers={"kid": KEY_ID},
    )


def call(method: str, path: str, body=None, raw: bool = False):
    url = path if path.startswith("http") else f"{HOST}/v1/{path}"
    data = None
    headers = {"Authorization": f"Bearer {token()}"}
    if body is not None:
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            payload = r.read()
            return r.status, (payload if raw else json.loads(payload or b"null"))
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors="replace")


def main(argv):
    if len(argv) < 2:
        print(__doc__); return 2
    method, path = argv[0].upper(), argv[1]
    body = None
    if len(argv) > 2:
        body = open(argv[2], "rb").read()
    status, out = call(method, path, body)
    if isinstance(out, (dict, list)):
        print(status, json.dumps(out, indent=1)[:20000])
    else:
        print(status, out)
    return 0 if status < 300 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
