"""Builds the log files of content/training/cloud-log-exercises.md. Everything is synthetic and repeatable (fixed seed), then checked against the published answers.
Usage: python tools/make_cloud_exercises.py"""
import csv
import datetime as dt
import json
import random
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "site" / "exercises"
R = random.Random(20261229)
DAY = dt.datetime(2026, 12, 15, 7, 0)
Z = lambda t: t.strftime("%Y-%m-%dT%H:%M:%SZ")
ACC = "111122223333"   # account number used in the AWS documentation


def write(name, head, rows):
    with open(OUT / name, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(head)
        w.writerows(sorted(rows, key=lambda r: r[0]))


def aws():
    ev = []

    def add(t, name, src, who, ip, region="eu-central-2", err=None, kind="IAMUser", key="AKIAIOSFODNN7EXAMPLE", req=None):
        ev.append({"eventTime": Z(t), "eventSource": f"{src}.amazonaws.com", "eventName": name, "awsRegion": region, "sourceIPAddress": ip,
                   "userIdentity": {"type": kind, "userName": who, "accountId": ACC, "accessKeyId": key}, **({"errorCode": err} if err else {}), "requestParameters": req})

    for _ in range(220):   # ordinary day
        t = DAY + dt.timedelta(seconds=R.randrange(36000))
        who, ip, key = R.choice([("clx-app", "192.0.2.15", "AKIAIOSFODNN7EXAMPLE"), ("clx-backup", "192.0.2.16", "AKIAI44QH8DHBEXAMPLE"), ("anna.admin", "192.0.2.40", "ASIAIOSFODNN7EXAMPLE")])
        n, s = {"clx-app": [("DescribeInstances", "ec2"), ("GetSecretValue", "secretsmanager")], "clx-backup": [("CreateSnapshot", "ec2"), ("DescribeVolumes", "ec2")],
                "anna.admin": [("DescribeInstances", "ec2"), ("ListUsers", "iam"), ("DescribeTrails", "cloudtrail")]}[who][R.randrange(2)]
        add(t, n, s, who, ip, key=key)
    a, t = "203.0.113.77", DAY + dt.timedelta(hours=6, minutes=41)
    seq = [("GetCallerIdentity", "sts", None, None), ("ListUsers", "iam", "AccessDenied", None), ("ListBuckets", "s3", None, None), ("GetAccountAuthorizationDetails", "iam", "AccessDenied", None),
           ("CreateUser", "iam", None, {"userName": "support-sync"}), ("AttachUserPolicy", "iam", None, {"userName": "support-sync", "policyArn": "arn:aws:iam::aws:policy/AdministratorAccess"}),
           ("CreateAccessKey", "iam", None, {"userName": "support-sync"})]
    for i, (n, s, e, q) in enumerate(seq):
        add(t + dt.timedelta(seconds=35 * i), n, s, "clx-app", a, err=e, req=q)
    t += dt.timedelta(minutes=6)
    add(t, "StopLogging", "cloudtrail", "support-sync", a, key="AKIAEXAMPLE0SUPPORT1", req={"name": "clx-trail"})
    for i in range(12):
        add(t + dt.timedelta(minutes=2, seconds=20 * i), "RunInstances", "ec2", "support-sync", a, region="ap-southeast-1", key="AKIAEXAMPLE0SUPPORT1", req={"instanceType": "p4d.24xlarge"},
            err="Client.InstanceLimitExceeded" if i >= 4 else None)
    ev.sort(key=lambda e: e["eventTime"])
    (OUT / "cloud-1-cloudtrail.json").write_text(json.dumps({"Records": ev}, indent=1), encoding="utf-8")
    bad = [e for e in ev if e["sourceIPAddress"] == a]
    assert bad[0]["eventTime"] == "2026-12-15T13:41:00Z" and bad[0]["userIdentity"]["userName"] == "clx-app" and len(bad) == 20
    assert sum(e["eventName"] == "RunInstances" and "errorCode" not in e for e in bad) == 4


def entra():
    rows, users = [], [f"user{n:02}@cyberlabx.lab" for n in range(1, 26)]
    add = lambda t, cat, who, op, app, ip, cc, res, det="": rows.append([Z(t), cat, who, op, app, ip, cc, res, det])
    for _ in range(240):
        add(DAY + dt.timedelta(seconds=R.randrange(36000)), "SignIn", R.choice(users), "Sign-in", R.choice(["Outlook", "Teams", "SharePoint Online"]), "192.0.2.40", "CH", "Success", "MFA satisfied")
    v, a, t = "user09@cyberlabx.lab", "198.51.100.140", DAY + dt.timedelta(hours=2, minutes=18)
    add(t, "SignIn", v, "Sign-in", "Microsoft Authentication Broker", a, "NL", "Success", "Protocol: device code; MFA satisfied")
    add(t + dt.timedelta(minutes=3), "Audit", v, "Register device", "Device Registration Service", a, "NL", "Success", "Device: DESKTOP-8842")
    add(t + dt.timedelta(minutes=9), "Audit", v, "Consent to application", "Mail Backup Pro", a, "NL", "Success", "Permissions: Mail.Read offline_access")
    add(t + dt.timedelta(minutes=14), "Audit", v, "New-InboxRule", "Exchange Online", a, "NL", "Success", "Move messages containing 'invoice' to RSS Feeds")
    add(t + dt.timedelta(hours=1, minutes=30), "Audit", "helpdesk@cyberlabx.lab", "Reset user password", "Entra ID", "192.0.2.41", "CH", "Success", "Target: " + v)
    for n in range(6):
        add(t + dt.timedelta(hours=2, minutes=20 * n), "ServicePrincipalSignIn", "Mail Backup Pro", "Sign-in", "Microsoft Graph", a, "NL", "Success", "On behalf of " + v)
    write("cloud-2-entra.csv", ["time_utc", "category", "identity", "operation", "application", "ip", "country", "result", "detail"], rows)
    assert min(r[0] for r in rows if r[5] == a) == "2026-12-15T09:18:00Z" and sum(r[1] == "ServicePrincipalSignIn" and r[0] > "2026-12-15T10:48:00Z" for r in rows) == 6


def gcp():
    rows = []
    add = lambda t, who, m, res, ip, st="OK": rows.append([Z(t), who, m, res, ip, st])
    sa = "ci-build@clx-prod-01.iam.gserviceaccount.com"
    for _ in range(180):
        who, m, res = R.choice([(sa, "google.devtools.cloudbuild.v1.CloudBuild.CreateBuild", "projects/clx-prod-01/builds"), ("ops@cyberlabx.lab", "v1.compute.instances.list", "projects/clx-prod-01/zones/europe-west6-a"),
                                ("backup@clx-prod-01.iam.gserviceaccount.com", "storage.objects.create", "projects/_/buckets/clx-backup")])
        add(DAY + dt.timedelta(seconds=R.randrange(36000)), who, m, res, "192.0.2.60" if who != "ops@cyberlabx.lab" else "192.0.2.40")
    a, t = "198.51.100.201", DAY + dt.timedelta(hours=4, minutes=52)
    add(t, sa, "google.iam.admin.v1.ListServiceAccounts", "projects/clx-prod-01", a)
    add(t + dt.timedelta(minutes=1), sa, "google.iam.admin.v1.CreateServiceAccountKey", "projects/-/serviceAccounts/backup@clx-prod-01.iam.gserviceaccount.com", a)
    add(t + dt.timedelta(minutes=4), "backup@clx-prod-01.iam.gserviceaccount.com", "storage.buckets.list", "projects/clx-prod-01", a)
    add(t + dt.timedelta(minutes=5), "backup@clx-prod-01.iam.gserviceaccount.com", "storage.setIamPermissions", "projects/_/buckets/clx-hr-archive", a, "PERMISSION_DENIED")
    for n in range(37):
        add(t + dt.timedelta(minutes=7, seconds=4 * n), "backup@clx-prod-01.iam.gserviceaccount.com", "storage.objects.get", f"projects/_/buckets/clx-backup/objects/db-{n + 1:02}.dump", a)
    write("cloud-3-gcp-audit.csv", ["time_utc", "principal", "method", "resource", "caller_ip", "status"], rows)
    assert sum(r[2] == "storage.objects.get" for r in rows) == 37 and min(r[0] for r in rows if r[4] == a) == "2026-12-15T11:52:00Z"


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    aws(); entra(); gcp()
    print("3 files written, answers checked")
