#!/usr/bin/env python3
"""App Store Connect API 로 DiskZ 의 상태를 보고, 올린 빌드를 심사에 제출한다.

    scripts/asc.py status            버전, 빌드, 심사 제출 상태를 보여 준다
    scripts/asc.py submit 2          빌드 2 의 처리가 끝나기를 기다렸다가 버전에 붙이고 심사에 제출한다
    scripts/asc.py notes             store/README.md 의 심사 메모를 App Store Connect 에 넣는다
    scripts/asc.py api GET /v1/...   API 를 직접 부른다 (본문이 있으면 JSON 을 셋째 인자로)

인증은 ~/git/.auth/testflight.env 의 ASC_KEY_PATH, ASC_KEY_ID, ASC_ISSUER_ID 를 읽는다(업로드와 같은 키).
PyJWT 와 cryptography 가 필요하다: pip3 install pyjwt cryptography
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

import jwt

BUNDLE_ID = "com.zowoo.app.disklens"
HOST = "https://api.appstoreconnect.apple.com"


def config():
    values = {}
    path = os.environ.get("TESTFLIGHT_CONFIG", os.path.expanduser("~/git/.auth/testflight.env"))
    for line in open(path):
        line = line.strip().removeprefix("export ")
        if "=" in line and not line.startswith("#"):
            key, value = line.split("=", 1)
            values[key.strip()] = os.path.expandvars(os.path.expanduser(value.strip().strip("\"'")))
    return values


def call(method, path, body=None):
    c = config()
    now = int(time.time())
    token = jwt.encode(
        {"iss": c["ASC_ISSUER_ID"], "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
        open(c["ASC_KEY_PATH"]).read(),
        algorithm="ES256",
        headers={"kid": c["ASC_KEY_ID"]},
    )
    request = urllib.request.Request(
        HOST + path,
        data=json.dumps(body).encode() if body is not None else None,
        method=method,
        headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request) as response:
            text = response.read().decode()
            return response.status, json.loads(text) if text else {}
    except urllib.error.HTTPError as error:
        text = error.read().decode()
        try:
            return error.code, json.loads(text)
        except ValueError:
            return error.code, {"raw": text}


def must(method, path, body=None):
    status, result = call(method, path, body)
    if status >= 300:
        sys.exit(f"{method} {path} → {status}\n{json.dumps(result, ensure_ascii=False, indent=1)}")
    return result


def app_id():
    return must("GET", f"/v1/apps?filter[bundleId]={BUNDLE_ID}")["data"][0]["id"]


def versions(app):
    return must("GET", f"/v1/apps/{app}/appStoreVersions?filter[platform]=MAC_OS&include=build&limit=5")


def submissions(app):
    return must("GET", f"/v1/reviewSubmissions?filter[app]={app}&filter[platform]=MAC_OS&include=items&limit=5")


def status():
    app = app_id()
    result = versions(app)
    builds = {i["id"]: i["attributes"]["version"] for i in result.get("included", [])}
    for version in result["data"]:
        attached = (version["relationships"]["build"].get("data") or {}).get("id")
        a = version["attributes"]
        print(f"버전 {a['versionString']}: {a['appVersionState']}, 붙은 빌드 {builds.get(attached, '없음')}")
    for build in must("GET", f"/v1/builds?filter[app]={app}&sort=-uploadedDate&limit=5")["data"]:
        a = build["attributes"]
        print(f"빌드 {a['version']}: {a['processingState']}, 올린 때 {a['uploadedDate']}")
    for submission in submissions(app)["data"]:
        a = submission["attributes"]
        print(f"심사 제출 {submission['id']}: {a['state']}, 제출한 때 {a.get('submittedDate')}")


def wait_for_build(app, number):
    while True:
        found = must("GET", f"/v1/builds?filter[app]={app}&filter[version]={number}")["data"]
        state = found[0]["attributes"]["processingState"] if found else "아직 안 보임"
        print(f"빌드 {number}: {state}", flush=True)
        if state == "VALID":
            return found[0]["id"]
        if state in ("FAILED", "INVALID"):
            sys.exit("Apple 이 빌드 처리에 실패했습니다. 메일을 확인하세요.")
        time.sleep(30)


def submit(number):
    app = app_id()
    build = wait_for_build(app, number)
    editable = ("PREPARE_FOR_SUBMISSION", "REJECTED", "METADATA_REJECTED", "DEVELOPER_REJECTED", "INVALID_BINARY")
    version = next(v for v in versions(app)["data"] if v["attributes"]["appVersionState"] in editable)
    must(
        "PATCH",
        f"/v1/appStoreVersions/{version['id']}/relationships/build",
        {"data": {"type": "builds", "id": build}},
    )
    print(f"버전 {version['attributes']['versionString']} 에 빌드 {number} 을 붙였습니다")
    # 거절된 제출이 남아 있으면 취소해야 새로 제출할 수 있다.
    for submission in submissions(app)["data"]:
        if submission["attributes"]["state"] in ("UNRESOLVED_ISSUES", "READY_FOR_REVIEW"):
            must(
                "PATCH",
                f"/v1/reviewSubmissions/{submission['id']}",
                {"data": {"type": "reviewSubmissions", "id": submission["id"], "attributes": {"canceled": True}}},
            )
            print(f"이전 제출 {submission['id']} 을 취소했습니다")
            while call("GET", f"/v1/reviewSubmissions/{submission['id']}")[1]["data"]["attributes"]["state"] == "CANCELING":
                time.sleep(5)
    created = must(
        "POST",
        "/v1/reviewSubmissions",
        {
            "data": {
                "type": "reviewSubmissions",
                "attributes": {"platform": "MAC_OS"},
                "relationships": {"app": {"data": {"type": "apps", "id": app}}},
            }
        },
    )["data"]["id"]
    must(
        "POST",
        "/v1/reviewSubmissionItems",
        {
            "data": {
                "type": "reviewSubmissionItems",
                "relationships": {
                    "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": created}},
                    "appStoreVersion": {"data": {"type": "appStoreVersions", "id": version["id"]}},
                },
            }
        },
    )
    must(
        "PATCH",
        f"/v1/reviewSubmissions/{created}",
        {"data": {"type": "reviewSubmissions", "id": created, "attributes": {"submitted": True}}},
    )
    print("심사에 제출했습니다")
    status()


def notes():
    readme = open(os.path.join(os.path.dirname(__file__), "../store/README.md"), encoding="utf-8").read()
    text = re.search(r"## 심사 메모.*?```\n(.*?)```", readme, re.S).group(1).strip()
    version = versions(app_id())["data"][0]["id"]
    detail = must("GET", f"/v1/appStoreVersions/{version}/appStoreReviewDetail")["data"]["id"]
    must(
        "PATCH",
        f"/v1/appStoreReviewDetails/{detail}",
        {"data": {"type": "appStoreReviewDetails", "id": detail, "attributes": {"notes": text}}},
    )
    print("심사 메모를 넣었습니다")


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else "status"
    if command == "status":
        status()
    elif command == "submit":
        submit(sys.argv[2])
    elif command == "notes":
        notes()
    elif command == "api":
        code, result = call(sys.argv[2], sys.argv[3], json.loads(sys.argv[4]) if len(sys.argv) > 4 else None)
        print(code)
        print(json.dumps(result, ensure_ascii=False, indent=1))
    else:
        sys.exit(__doc__)
