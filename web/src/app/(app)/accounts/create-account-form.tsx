"use client";

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { useRef } from "react";
import { apiFetch, ApiError, type Account } from "@/lib/api";

const input = "w-full rounded border border-border px-3 py-2";

export function CreateAccountForm() {
  const queryClient = useQueryClient();
  const formRef = useRef<HTMLFormElement>(null);

  const create = useMutation({
    mutationFn: (body: object) =>
      apiFetch<Account>("/accounts", { method: "POST", body }),
    onSuccess: () => {
      formRef.current?.reset();
      return queryClient.invalidateQueries({ queryKey: ["accounts"] });
    },
  });

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = new FormData(e.currentTarget);
    const opening = String(form.get("opening_balance")).trim();
    create.mutate({
      name: form.get("name"),
      type: form.get("type"),
      // Sent as typed (a string), so money never goes through a float.
      ...(opening ? { opening_balance: opening } : {}),
    });
  }

  const error =
    create.error instanceof ApiError && create.error.status === 422
      ? "Check the name and the opening balance (at most 2 decimals)."
      : create.error?.message;

  return (
    <form
      ref={formRef}
      onSubmit={onSubmit}
      className="flex flex-col gap-3 rounded border border-border p-4 sm:flex-row sm:items-end"
    >
      <label className="flex flex-1 flex-col gap-1">
        Name
        <input name="name" required maxLength={100} className={input} />
      </label>
      <label className="flex flex-col gap-1">
        Type
        <select name="type" defaultValue="bank" className={input}>
          <option value="bank">Bank</option>
          <option value="cash">Cash</option>
          <option value="credit_card">Credit card</option>
          <option value="wallet">Wallet</option>
        </select>
      </label>
      <label className="flex flex-col gap-1">
        Opening balance
        <input
          name="opening_balance"
          type="number"
          step="0.01"
          placeholder="0"
          className={input}
        />
      </label>
      <button
        type="submit"
        disabled={create.isPending}
        className="rounded bg-foreground px-3 py-2 text-background disabled:opacity-50"
      >
        {create.isPending ? "Adding…" : "Add account"}
      </button>
      {error && (
        <p role="alert" className="text-danger sm:basis-full">
          {error}
        </p>
      )}
    </form>
  );
}
