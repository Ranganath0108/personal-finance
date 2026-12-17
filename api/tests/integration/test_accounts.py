"""The real API against real Postgres and PostgREST: what the fake-database tests cannot show."""

from decimal import Decimal
from uuid import uuid4

import pytest

pytestmark = pytest.mark.integration


def new_account(client, headers, **fields):
    body = {"name": f"acct-{uuid4()}", "type": "bank"} | fields
    r = client.post("/accounts", json=body, headers=headers)
    assert r.status_code == 201, r.text
    return r.json()


def listed(client, headers, query=""):
    r = client.get(f"/accounts{query}", headers=headers)
    assert r.status_code == 200, r.text
    return {a["id"]: a for a in r.json()}


def test_a_user_cannot_see_or_change_another_users_account(client, alice, bob):
    mine = new_account(client, alice)
    assert mine["id"] in listed(client, alice)
    assert mine["id"] not in listed(client, bob)
    r = client.patch(f"/accounts/{mine['id']}", json={"name": "stolen"}, headers=bob)
    assert r.status_code == 404
    assert listed(client, alice)[mine["id"]]["name"] == mine["name"]


def test_balance_follows_income_expense_and_transfers(client, alice, rest):
    a = new_account(client, alice, opening_balance="1000")
    b = new_account(client, alice, opening_balance="50")
    (category,) = rest("GET", "/categories?kind=eq.expense&user_id=is.null&limit=1", alice)
    (income_cat,) = rest("GET", "/categories?kind=eq.income&user_id=is.null&limit=1", alice)
    when = "2026-12-01T10:00:00Z"

    def tx(**fields):
        (row,) = rest("POST", "/transactions", alice, json={"occurred_at": when} | fields)
        return row

    tx(kind="income", amount="200", account_id=a["id"], category_id=income_cat["id"])
    tx(kind="expense", amount="75.25", account_id=a["id"], category_id=category["id"])
    tx(kind="transfer", amount="100", account_id=a["id"], to_account_id=b["id"])
    deleted = tx(kind="expense", amount="999", account_id=a["id"], category_id=category["id"])
    # Soft delete is an update: deleted_at cannot be set on insert.
    rest("PATCH", f"/transactions?id=eq.{deleted['id']}", alice, json={"deleted_at": when})

    accounts = listed(client, alice)
    assert Decimal(accounts[a["id"]]["balance"]) == Decimal("1024.75")  # deleted one ignored
    assert Decimal(accounts[b["id"]]["balance"]) == Decimal("150.00")


def test_duplicate_active_name_is_409_but_an_archived_name_can_be_reused(client, alice):
    first = new_account(client, alice)
    dup = client.post("/accounts", json={"name": first["name"], "type": "cash"}, headers=alice)
    assert dup.status_code == 409
    client.patch(f"/accounts/{first['id']}", json={"archived": True}, headers=alice)
    assert (
        client.post(
            "/accounts", json={"name": first["name"], "type": "cash"}, headers=alice
        ).status_code
        == 201
    )


def test_archived_accounts_are_hidden_until_asked_for_and_can_be_restored(client, alice):
    acct = new_account(client, alice)
    client.patch(f"/accounts/{acct['id']}", json={"archived": True}, headers=alice)
    assert acct["id"] not in listed(client, alice)
    assert listed(client, alice, "?include_archived=true")[acct["id"]]["archived_at"]
    client.patch(f"/accounts/{acct['id']}", json={"archived": False}, headers=alice)
    assert acct["id"] in listed(client, alice)


def test_editing_persists(client, alice):
    acct = new_account(client, alice)
    r = client.patch(
        f"/accounts/{acct['id']}",
        json={"name": f"renamed-{uuid4()}", "opening_balance": "12.30"},
        headers=alice,
    )
    assert r.status_code == 200
    saved = listed(client, alice)[acct["id"]]
    assert saved["name"] == r.json()["name"]
    assert Decimal(saved["opening_balance"]) == Decimal("12.30")


@pytest.mark.parametrize("amount", ["999999999999.99", "-2000.05", "0.01"])
def test_money_survives_the_round_trip_exactly(client, alice, amount):
    acct = new_account(client, alice, opening_balance=amount)
    assert Decimal(acct["opening_balance"]) == Decimal(amount)
    assert Decimal(listed(client, alice)[acct["id"]]["balance"]) == Decimal(amount)
