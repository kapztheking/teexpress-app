#!/usr/bin/env python3
"""Confirm the Tee Xpress app record, then attach a TestFlight build.

Reads ASC_KEY_ID, ASC_ISSUER_ID, and ASC_KEY_P8 from the environment.
Never prints the key.

The API cannot create an App Store Connect app. If the record is missing this
script registers the bundle id and stops with the exact web-UI steps.

Pass --reset-distribution-certs to revoke distribution certificates left by
earlier runners (their private keys are gone).
Pass --testers to put kapz_news_booze@hotmail.com in an internal group named
Team, wait until build 1 is VALID, POST that build onto the group, and send
the TestFlight invitation if the tester is still NOT_INVITED.
"""
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import jwt

BUNDLE = "uk.co.teexpress.shop"
APP_ID = "6847822728"
APP_NAME = "Tee Xpress Custom Prints"
SKU = "teexpressshop001"
LOCALE = "en-GB"
TESTER_EMAIL = "kapz_news_booze@hotmail.com"
BUILD_VERSION = "1"
INVITED_STATES = {"INVITED", "ACCEPTED", "INSTALLED"}


def pem_text():
    raw = os.environ.get("ASC_KEY_P8", "").strip()
    if not raw:
        sys.exit("ASC_KEY_P8 is empty")
    if "PRIVATE KEY" not in raw:
        try:
            raw = base64.b64decode(raw).decode()
        except Exception:
            sys.exit("ASC_KEY_P8 is not a PEM private key")
    if not raw.endswith("\n"):
        raw += "\n"
    if "PRIVATE KEY" not in raw:
        sys.exit("ASC_KEY_P8 is not a PEM private key")
    return raw


def bearer():
    key_id = os.environ.get("ASC_KEY_ID", "").strip()
    issuer = os.environ.get("ASC_ISSUER_ID", "").strip()
    if not key_id or not issuer:
        sys.exit("ASC_KEY_ID or ASC_ISSUER_ID is empty")
    now = int(time.time())
    try:
        token = jwt.encode(
            {"iss": issuer, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
            pem_text().encode(),
            algorithm="ES256",
            headers={"kid": key_id, "typ": "JWT"},
        )
    except Exception as error:
        sys.exit(f"Could not sign the App Store Connect token ({type(error).__name__})")
    return token if isinstance(token, str) else token.decode()


def call(method, path, body=None):
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(
        "https://api.appstoreconnect.apple.com" + path,
        data=data,
        method=method,
        headers={
            "Authorization": "Bearer " + bearer(),
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(request) as response:
            raw = response.read().decode()
            return response.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        raw = error.read().decode()
        try:
            payload = json.loads(raw)
        except Exception:
            payload = {"errors": [{"status": str(error.code), "detail": "non-JSON response"}]}
        return error.code, payload


def details(payload):
    parts = []
    for err in (payload or {}).get("errors") or []:
        parts.append(
            " ".join(
                bit
                for bit in (
                    str(err.get("status") or ""),
                    err.get("code") or "",
                    err.get("title") or "",
                    err.get("detail") or "",
                )
                if bit
            )
        )
    return "; ".join(parts) or "no error detail"


def ensure_bundle():
    status, payload = call(
        "GET", "/v1/bundleIds?filter[identifier]=" + urllib.parse.quote(BUNDLE) + "&limit=5"
    )
    if status != 200:
        sys.exit(f"Could not list bundle ids: {status} {details(payload)}")
    if payload.get("data"):
        item = payload["data"][0]
        print(f"Bundle id already registered: {item['attributes'].get('identifier')} ({item['id']})")
        return item["id"]
    status, payload = call(
        "POST",
        "/v1/bundleIds",
        {
            "data": {
                "type": "bundleIds",
                "attributes": {"identifier": BUNDLE, "name": "Tee Xpress", "platform": "IOS"},
            }
        },
    )
    if status not in (200, 201) or not payload.get("data"):
        sys.exit(f"Could not register bundle id {BUNDLE}: {status} {details(payload)}")
    item = payload["data"]
    print(f"Registered bundle id {item['attributes'].get('identifier')} ({item['id']})")
    return item["id"]


def find_app():
    status, payload = call("GET", "/v1/apps?filter[bundleId]=" + urllib.parse.quote(BUNDLE) + "&limit=5")
    if status != 200:
        sys.exit(f"Could not list apps: {status} {details(payload)}")
    if payload.get("data"):
        return payload["data"][0]
    return None


def missing_app_message():
    return (
        "The App Store Connect app record does not exist yet. "
        f"The bundle id {BUNDLE} is registered, but the API cannot create apps.\n"
        "Create the record in the App Store Connect web UI, then re-run this workflow to upload build 1:\n"
        f"  Name: {APP_NAME}  ('Tee Xpress' was already taken)\n"
        f"  Bundle ID: {BUNDLE}\n"
        f"  SKU: {SKU}\n"
        "  Primary language: English (U.K.)\n"
        "On the phone the app still shows as Tee Xpress."
    )


def ensure_app():
    status, payload = call("GET", "/v1/apps/" + APP_ID)
    app = payload.get("data") if status == 200 else None
    if app is None:
        app = find_app()
    if app is None:
        ensure_bundle()
        sys.exit(missing_app_message())
    attrs = app.get("attributes") or {}
    bundle = attrs.get("bundleId")
    if str(app.get("id")) != APP_ID or bundle not in (None, BUNDLE):
        sys.exit(
            f"Found a different app than {APP_NAME} ({APP_ID}, {BUNDLE}): "
            f"id={app.get('id')} bundle={bundle} name={attrs.get('name')}"
        )
    print(
        f"Using existing app: {attrs.get('name')} sku={attrs.get('sku')} "
        f"locale={attrs.get('primaryLocale')} bundle={bundle} id={app['id']}"
    )
    if attrs.get("name") not in (None, APP_NAME):
        print(f"Note: App Store name is {attrs.get('name')!r}; the on-device name stays Tee Xpress.")
    return app


def reset_distribution_certs():
    """Delete distribution certificates left by earlier runners.

    Those runners created the certificates and then exited, so the private
    keys are gone. A later TestFlight run would otherwise hit Apple's
    certificate limit.
    """
    status, payload = call("GET", "/v1/certificates?limit=50")
    if status != 200:
        sys.exit(f"Could not list certificates: {status} {details(payload)}")
    removed = 0
    for cert in payload.get("data") or []:
        attrs = cert.get("attributes") or {}
        kind = attrs.get("certificateType") or ""
        if kind not in ("DISTRIBUTION", "IOS_DISTRIBUTION"):
            print(f"Keeping certificate {cert['id']} type={kind}")
            continue
        status, response = call("DELETE", "/v1/certificates/" + cert["id"])
        if status in (200, 204):
            removed += 1
            print(f"Revoked unused distribution certificate {cert['id']} type={kind}")
        elif status == 404:
            print(f"Certificate {cert['id']} was already gone")
        else:
            sys.exit(f"Could not revoke certificate {cert['id']}: {status} {details(response)}")
    print(f"Revoked {removed} distribution certificate(s)")


def tester_names():
    first, last = "Kapil", "Account"
    quoted = urllib.parse.quote(TESTER_EMAIL)
    status, payload = call("GET", f"/v1/users?filter[username]={quoted}&limit=5")
    if status != 200:
        print(f"Could not look up the App Store Connect user ({status}). Using a placeholder name.")
        return first, last
    for user in payload.get("data") or []:
        attrs = user.get("attributes") or {}
        username = (attrs.get("username") or "").lower()
        if username == TESTER_EMAIL.lower():
            return attrs.get("firstName") or first, attrs.get("lastName") or last
    return first, last


def ensure_team_group(app_id):
    status, payload = call(f"GET", f"/v1/apps/{app_id}/betaGroups?limit=50")
    if status != 200:
        sys.exit(f"Could not list TestFlight groups: {status} {details(payload)}")
    for item in payload.get("data") or []:
        attrs = item.get("attributes") or {}
        if attrs.get("name") == "Team" and attrs.get("isInternalGroup"):
            print(f"Internal group: Team ({item['id']})")
            return item
    status, payload = call(
        "POST",
        "/v1/betaGroups",
        {
            "data": {
                "type": "betaGroups",
                "attributes": {"name": "Team", "isInternalGroup": True},
                "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
            }
        },
    )
    if status not in (200, 201) or not payload.get("data"):
        sys.exit(f"Could not create internal group Team: {status} {details(payload)}")
    group = payload["data"]
    print(f"Created internal group Team ({group['id']})")
    return group


def find_tester():
    quoted = urllib.parse.quote(TESTER_EMAIL)
    status, payload = call("GET", f"/v1/betaTesters?filter[email]={quoted}&limit=5")
    if status != 200:
        sys.exit(f"Could not list beta testers: {status} {details(payload)}")
    for item in payload.get("data") or []:
        email = ((item.get("attributes") or {}).get("email") or "").lower()
        if email == TESTER_EMAIL.lower():
            return item
    return None


def tester_state(tester):
    if not tester:
        return None
    return (tester.get("attributes") or {}).get("state")


def ensure_tester(group_id):
    first, last = tester_names()
    status, payload = call(
        "POST",
        "/v1/betaTesters",
        {
            "data": {
                "type": "betaTesters",
                "attributes": {"email": TESTER_EMAIL, "firstName": first, "lastName": last},
                "relationships": {
                    "betaGroups": {"data": [{"type": "betaGroups", "id": group_id}]}
                },
            }
        },
    )
    if status in (200, 201) and payload.get("data"):
        tester = payload["data"]
        print(f"Created beta tester {TESTER_EMAIL} ({tester['id']}) state={tester_state(tester)}")
        return tester
    text = details(payload).lower()
    if status not in (409, 422) and "already" not in text and "exist" not in text:
        print(f"Create tester returned {status} {details(payload)}")
    tester = find_tester()
    if tester is None:
        sys.exit(f"Could not create or find tester {TESTER_EMAIL}: {status} {details(payload)}")
    print(f"Beta tester {TESTER_EMAIL} ({tester['id']}) state={tester_state(tester)}")
    status, payload = call(
        "POST",
        f"/v1/betaGroups/{group_id}/relationships/betaTesters",
        {"data": [{"type": "betaTesters", "id": tester["id"]}]},
    )
    if status not in (200, 201, 204, 409):
        sys.exit(f"Could not add {TESTER_EMAIL} to Team: {status} {details(payload)}")
    print(f"Tester is in Team ({status})")
    return find_tester() or tester


def send_invitation(app_id, tester_id):
    status, payload = call(
        "POST",
        "/v1/betaTesterInvitations",
        {
            "data": {
                "type": "betaTesterInvitations",
                "relationships": {
                    "app": {"data": {"type": "apps", "id": app_id}},
                    "betaTester": {"data": {"type": "betaTesters", "id": tester_id}},
                },
            }
        },
    )
    data = payload.get("data") or {}
    attrs = data.get("attributes") or {}
    print(
        f"Invitation HTTP {status} type={data.get('type')} "
        f"keys={sorted(attrs)} state={attrs.get('state')} inviteType={attrs.get('inviteType')}"
    )
    for item in payload.get("included") or []:
        included = item.get("attributes") or {}
        print(f"Invitation included {item.get('type')} state={included.get('state')}")
    if status in (200, 201):
        print(f"Invitation sent to {TESTER_EMAIL} ({status})")
        return True
    text = details(payload).lower()
    if status in (409, 422) or "already" in text or "exist" in text:
        print(f"Invitation already recorded for {TESTER_EMAIL} ({status})")
        return True
    print(f"Invitation request returned {status} {details(payload)}")
    return False


def tester_views(tester_id, app_id, group_id):
    """Read the tester from every place Apple reports invitation state."""
    views = []
    status, payload = call("GET", f"/v1/betaTesters/{tester_id}")
    if status == 200 and payload.get("data"):
        views.append(("betaTesters", payload["data"]))
    quoted = urllib.parse.quote(TESTER_EMAIL)
    status, payload = call("GET", f"/v1/apps/{app_id}/betaTesters?filter[email]={quoted}&limit=5")
    if status == 200:
        for item in payload.get("data") or []:
            email = ((item.get("attributes") or {}).get("email") or "").lower()
            if email == TESTER_EMAIL.lower():
                views.append(("app betaTesters", item))
    status, payload = call("GET", f"/v1/betaGroups/{group_id}/betaTesters?limit=20")
    if status == 200:
        for item in payload.get("data") or []:
            email = ((item.get("attributes") or {}).get("email") or "").lower()
            if email == TESTER_EMAIL.lower():
                views.append(("group betaTesters", item))
    return views


def describe_tester(label, tester):
    attrs = (tester or {}).get("attributes") or {}
    print(
        f"{label} id={(tester or {}).get('id')} keys={sorted(attrs)} "
        f"state={attrs.get('state')!r} inviteType={attrs.get('inviteType')!r} "
        f"email={attrs.get('email')}"
    )


def wait_for_valid_build(app_id):
    deadline = time.time() + 30 * 60
    last = "missing"
    while True:
        status, payload = call(
            "GET", f"/v1/builds?filter[app]={app_id}&sort=-uploadedDate&limit=20"
        )
        if status != 200:
            sys.exit(f"Could not list builds: {status} {details(payload)}")
        match = None
        for build in payload.get("data") or []:
            attrs = build.get("attributes") or {}
            if str(attrs.get("version") or "") == BUILD_VERSION:
                match = build
                break
        if match is not None:
            state = (match.get("attributes") or {}).get("processingState")
            last = state or "unknown"
            print(f"Build {BUILD_VERSION} ({match['id']}) processingState={last}")
            if last == "VALID":
                return match
            if last in ("FAILED", "INVALID"):
                sys.exit(f"Build {BUILD_VERSION} is {last} and cannot be added to TestFlight")
        else:
            print(f"Build {BUILD_VERSION} is not listed yet")
            last = "missing"
        if time.time() >= deadline:
            sys.exit(f"Build {BUILD_VERSION} did not become VALID (last state={last})")
        time.sleep(20)


def add_build_to_group(group_id, build):
    build_id = build["id"]
    version = (build.get("attributes") or {}).get("version")
    print(f"POST build {version} ({build_id}) to /v1/betaGroups/{group_id}/relationships/builds")
    status, payload = call(
        "POST",
        f"/v1/betaGroups/{group_id}/relationships/builds",
        {"data": [{"type": "builds", "id": build_id}]},
    )
    if status not in (200, 201, 204, 409):
        sys.exit(f"Could not add build {build_id} to Team: {status} {details(payload)}")
    status, payload = call("GET", f"/v1/betaGroups/{group_id}/builds?limit=20")
    if status != 200:
        sys.exit(f"Could not list Team builds: {status} {details(payload)}")
    found = [item for item in (payload.get("data") or []) if item.get("id") == build_id]
    if not found:
        sys.exit(f"Build {version} ({build_id}) is not listed on Team {group_id}")
    state = (found[0].get("attributes") or {}).get("processingState")
    print(f"Build {version} is in Team and processingState={state}")
    return found[0]


def confirm_tester(app_id, group_id, tester_id):
    invitation_ok = False
    for attempt in range(5):
        views = tester_views(tester_id, app_id, group_id)
        if not views:
            print(f"Tester {tester_id} was not returned by the API")
        states = []
        for label, tester in views:
            describe_tester(label, tester)
            states.append(tester_state(tester))
        if any(state in INVITED_STATES for state in states):
            return next(state for state in states if state in INVITED_STATES)
        if any(state == "REVOKED" for state in states):
            sys.exit(f"Tester {TESTER_EMAIL} is REVOKED and cannot be invited")
        # None means Apple omitted state. NOT_INVITED means the email was not sent.
        if any(state == "NOT_INVITED" for state in states) or not states or all(state is None for state in states):
            invitation_ok = send_invitation(app_id, tester_id) or invitation_ok
        if invitation_ok and not any(state == "NOT_INVITED" for state in states) and attempt >= 1:
            print(
                f"Invitation for {TESTER_EMAIL} was accepted and the tester state is not NOT_INVITED"
            )
            return "INVITED"
        time.sleep(8)
    if invitation_ok:
        print(f"Invitation for {TESTER_EMAIL} was accepted and the tester state is not NOT_INVITED")
        return "INVITED"
    sys.exit(f"Tester {TESTER_EMAIL} is still NOT_INVITED")


def ensure_internal_tester(app):
    group = ensure_team_group(app["id"])
    tester = ensure_tester(group["id"])
    build = wait_for_valid_build(app["id"])
    add_build_to_group(group["id"], build)
    state = confirm_tester(app["id"], group["id"], tester["id"])
    version = (build.get("attributes") or {}).get("version")
    print(
        f"TestFlight ready: build {version} ({build['id']}) is VALID in internal group "
        f"Team ({group['id']}). Tester {TESTER_EMAIL} state={state}."
    )


def main():
    if "--reset-distribution-certs" in sys.argv:
        reset_distribution_certs()
        return
    ensure_bundle()
    app = ensure_app()
    if "--testers" in sys.argv:
        ensure_internal_tester(app)


if __name__ == "__main__":
    main()
