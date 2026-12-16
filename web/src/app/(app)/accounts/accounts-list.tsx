"use client";

import { useQuery } from "@tanstack/react-query";
import { apiFetch, type Account, type AccountType } from "@/lib/api";

const TYPE_LABEL: Record<AccountType, string> = {
  bank: "Bank",
  cash: "Cash",
  credit_card: "Credit card",
  wallet: "Wallet",
};

export function AccountsList() {
  const { data, isPending, isError } = useQuery({
    queryKey: ["accounts"],
    queryFn: () => apiFetch<Account[]>("/accounts"),
  });

  if (isPending) return <p>Loading…</p>;
  if (isError)
    return (
      <p role="alert" className="text-danger">
        Could not load your accounts. Try again in a moment.
      </p>
    );
  if (data.length === 0)
    return <p>No accounts yet. Add your first account to start tracking.</p>;

  return (
    <ul className="divide-y divide-border rounded border border-border">
      {data.map((a) => (
        <li key={a.id} className="flex items-center justify-between px-4 py-3">
          <span className="font-medium">{a.name}</span>
          <span className="text-sm">{TYPE_LABEL[a.type]}</span>
        </li>
      ))}
    </ul>
  );
}
