"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { formatInr } from "@/lib/format";
import {
  apiFetch,
  errorMessage,
  type Account,
  type AccountType,
} from "@/lib/api";

const TYPE_LABEL: Record<AccountType, string> = {
  bank: "Bank",
  cash: "Cash",
  credit_card: "Credit card",
  wallet: "Wallet",
};

const input = "w-full rounded border border-border px-3 py-2";
const link = "underline";

export function AccountsList() {
  const [showArchived, setShowArchived] = useState(false);
  const { data, isPending, isError } = useQuery({
    queryKey: ["accounts", showArchived],
    queryFn: () =>
      apiFetch<Account[]>(
        `/accounts${showArchived ? "?include_archived=true" : ""}`,
      ),
  });

  let body;
  if (isPending) body = <p>Loading…</p>;
  else if (isError)
    body = (
      <p role="alert" className="text-danger">
        Could not load your accounts. Try again in a moment.
      </p>
    );
  else if (data.length === 0)
    body = <p>No accounts yet. Add your first account to start tracking.</p>;
  else
    body = (
      <ul className="divide-y divide-border rounded border border-border">
        {data.map((a) => (
          <AccountRow key={a.id} account={a} />
        ))}
      </ul>
    );

  return (
    <div className="flex flex-col gap-3">
      <label className="flex items-center gap-2 text-sm">
        <input
          type="checkbox"
          checked={showArchived}
          onChange={(e) => setShowArchived(e.target.checked)}
        />
        Show archived
      </label>
      {body}
    </div>
  );
}

function AccountRow({ account }: { account: Account }) {
  const queryClient = useQueryClient();
  const [editing, setEditing] = useState(false);

  const update = useMutation({
    mutationFn: (changes: object) =>
      apiFetch<Account>(`/accounts/${account.id}`, {
        method: "PATCH",
        body: changes,
      }),
    onSuccess: () => {
      setEditing(false);
      return queryClient.invalidateQueries({ queryKey: ["accounts"] });
    },
  });
  const error = errorMessage(update.error);
  const archived = account.archived_at !== null;

  function onSave(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = new FormData(e.currentTarget);
    update.mutate({
      name: form.get("name"),
      type: form.get("type"),
      // Sent as typed (a string), so money never goes through a float.
      opening_balance: String(form.get("opening_balance")).trim() || "0",
    });
  }

  function onArchive() {
    // ponytail: the browser's own confirm dialog; swap for an in-page dialog if it feels rough.
    if (confirm(`Archive "${account.name}"? You can restore it later.`))
      update.mutate({ archived: true });
  }

  if (editing)
    return (
      <li className="px-4 py-3">
        <form
          onSubmit={onSave}
          className="flex flex-col gap-3 sm:flex-row sm:items-end"
        >
          <label className="flex flex-1 flex-col gap-1">
            Name
            <input
              name="name"
              required
              maxLength={100}
              defaultValue={account.name}
              className={input}
            />
          </label>
          <label className="flex flex-col gap-1">
            Type
            <select name="type" defaultValue={account.type} className={input}>
              {Object.entries(TYPE_LABEL).map(([value, label]) => (
                <option key={value} value={value}>
                  {label}
                </option>
              ))}
            </select>
          </label>
          <label className="flex flex-col gap-1">
            Opening balance
            <input
              name="opening_balance"
              type="number"
              step="0.01"
              defaultValue={account.opening_balance}
              className={input}
            />
          </label>
          <button
            type="submit"
            disabled={update.isPending}
            className="rounded bg-foreground px-3 py-2 text-background disabled:opacity-50"
          >
            {update.isPending ? "Saving…" : "Save"}
          </button>
          <button
            type="button"
            onClick={() => setEditing(false)}
            className={link}
          >
            Cancel
          </button>
        </form>
        {error && (
          <p role="alert" className="mt-2 text-danger">
            {error}
          </p>
        )}
      </li>
    );

  return (
    <li className="flex flex-wrap items-center justify-between gap-2 px-4 py-3">
      <span>
        <span className="font-medium">{account.name}</span>
        {archived && <span className="ml-2 text-sm">(archived)</span>}
      </span>
      <span className="flex items-center gap-4 text-sm">
        <span>{TYPE_LABEL[account.type]}</span>
        <span className="font-medium tabular-nums">
          {formatInr(account.balance)}
        </span>
        {archived ? (
          <button
            onClick={() => update.mutate({ archived: false })}
            disabled={update.isPending}
            className={link}
          >
            Restore
          </button>
        ) : (
          <>
            <button onClick={() => setEditing(true)} className={link}>
              Edit
            </button>
            <button
              onClick={onArchive}
              disabled={update.isPending}
              className={link}
            >
              Archive
            </button>
          </>
        )}
      </span>
      {error && (
        <p role="alert" className="basis-full text-danger">
          {error}
        </p>
      )}
    </li>
  );
}
