from decimal import Decimal

import pytest
from postgrest.exceptions import APIError

ROW = {
    "id": "6f1c1d2e-7c53-4d5b-9d0c-2f3a4b5c6d7e",
    "name": "HDFC Savings",
    "type": "bank",
    "opening_balance": 1000.5,
    "balance": 1024.75,
    "archived_at": None,
    "created_at": "2026-12-16T10:00:00+00:00",
}
ID = ROW["id"]
DUPLICATE = APIError({"code": "23505", "message": "duplicate key value"})


def calls(db, name):
    return [args for n, args in db.calls if n == name]


@pytest.mark.parametrize(
    ("method", "path"),
    [("get", "/accounts"), ("post", "/accounts"), ("patch", f"/accounts/{ID}")],
)
def test_accounts_require_a_token(client, method, path):
    assert client.request(method, path, json={}).status_code == 401


def test_list_hides_archived_by_default(client, use_db, auth_headers):
    db = use_db([ROW])
    r = client.get("/accounts", headers=auth_headers)
    assert r.status_code == 200
    assert r.json()[0]["name"] == "HDFC Savings"
    assert Decimal(r.json()[0]["opening_balance"]) == Decimal("1000.50")
    assert calls(db, "is_") == [("archived_at", "null")]


def test_list_reads_balances_from_the_view(client, use_db, auth_headers):
    db = use_db([ROW])
    r = client.get("/accounts", headers=auth_headers)
    assert calls(db, "table") == [("account_balances",)]
    assert Decimal(r.json()[0]["balance"]) == Decimal("1024.75")


def test_list_can_include_archived(client, use_db, auth_headers):
    db = use_db([ROW])
    client.get("/accounts?include_archived=true", headers=auth_headers)
    assert calls(db, "is_") == []


def test_create_sends_only_account_fields(client, use_db, auth_headers):
    db = use_db([ROW])
    body = {"name": "  HDFC Savings ", "type": "bank", "opening_balance": "1000.50"}
    r = client.post("/accounts", json=body, headers=auth_headers)
    assert r.status_code == 201
    # The name is trimmed, money goes as a string, and user_id is left to the database.
    assert calls(db, "insert") == [
        ({"name": "HDFC Savings", "type": "bank", "opening_balance": "1000.50"},)
    ]


def test_writes_return_the_balance_from_the_view(client, use_db, auth_headers):
    db = use_db([ROW])
    r = client.post("/accounts", json={"name": "HDFC", "type": "bank"}, headers=auth_headers)
    assert Decimal(r.json()["balance"]) == Decimal("1024.75")
    # Written to the table, then re-read from the view.
    assert [a[0] for a in calls(db, "table")] == ["accounts", "account_balances"]
    db = use_db([ROW])
    r = client.patch(f"/accounts/{ID}", json={"name": "X"}, headers=auth_headers)
    assert Decimal(r.json()["balance"]) == Decimal("1024.75")
    assert [a[0] for a in calls(db, "table")] == ["accounts", "account_balances"]


def test_create_defaults_opening_balance_to_zero(client, use_db, auth_headers):
    db = use_db([ROW])
    client.post("/accounts", json={"name": "Cash", "type": "cash"}, headers=auth_headers)
    assert calls(db, "insert")[0][0]["opening_balance"] == "0"


@pytest.mark.parametrize(
    "body",
    [
        {"name": "   ", "type": "bank"},
        {"name": "x" * 101, "type": "bank"},
        {"name": "Loan", "type": "loan"},
        {"name": "A", "type": "bank", "opening_balance": "1.234"},
        {"name": "A", "type": "bank", "opening_balance": "123456789012345"},
        {"type": "bank"},
    ],
)
def test_create_rejects_bad_input(client, use_db, auth_headers, body):
    use_db([ROW])
    assert client.post("/accounts", json=body, headers=auth_headers).status_code == 422


def test_create_duplicate_name_is_409(client, use_db, auth_headers):
    use_db(error=DUPLICATE)
    r = client.post("/accounts", json={"name": "HDFC", "type": "bank"}, headers=auth_headers)
    assert r.status_code == 409


def test_archive_sets_a_timestamp(client, use_db, auth_headers):
    db = use_db([ROW])
    r = client.patch(f"/accounts/{ID}", json={"archived": True}, headers=auth_headers)
    assert r.status_code == 200
    (changes,) = calls(db, "update")[0]
    assert set(changes) == {"archived_at"} and changes["archived_at"]
    # Once for the update, once for the re-read from the balances view.
    assert calls(db, "eq") == [("id", ID), ("id", ID)]


def test_restore_clears_the_timestamp(client, use_db, auth_headers):
    db = use_db([ROW])
    client.patch(f"/accounts/{ID}", json={"archived": False}, headers=auth_headers)
    assert calls(db, "update") == [({"archived_at": None},)]


def test_edit_changes_only_the_fields_sent(client, use_db, auth_headers):
    db = use_db([ROW])
    client.patch(f"/accounts/{ID}", json={"name": "Salary account"}, headers=auth_headers)
    assert calls(db, "update") == [({"name": "Salary account"},)]


def test_edit_unknown_or_foreign_account_is_404(client, use_db, auth_headers):
    use_db([])  # RLS returns no rows for someone else's account
    r = client.patch(f"/accounts/{ID}", json={"name": "X"}, headers=auth_headers)
    assert r.status_code == 404


def test_edit_with_nothing_to_change_is_422(client, use_db, auth_headers):
    use_db([ROW])
    assert client.patch(f"/accounts/{ID}", json={}, headers=auth_headers).status_code == 422


def test_edit_duplicate_name_is_409(client, use_db, auth_headers):
    use_db(error=DUPLICATE)
    r = client.patch(f"/accounts/{ID}", json={"name": "HDFC"}, headers=auth_headers)
    assert r.status_code == 409


def test_edit_rejects_a_malformed_id(client, use_db, auth_headers):
    use_db([ROW])
    r = client.patch("/accounts/not-a-uuid", json={"name": "X"}, headers=auth_headers)
    assert r.status_code == 422
