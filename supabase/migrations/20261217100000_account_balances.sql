-- Task:     8.4
-- Author:   ranganath0108
-- Purpose:  account_balances view: each account with its computed current balance
-- Decision: D-27 (dashboard-style numbers come from Postgres), D-28

-- Balance = opening balance + income - expense - transfers out + transfers in, ignoring
-- soft-deleted transactions. Computed, never stored, so it cannot drift.
-- security_invoker makes the view run with the caller's rights, so RLS on accounts and
-- transactions applies and a user only ever sees their own accounts.
-- ponytail: the OR in the join cannot use an index on transactions; fine for one user's
-- data, revisit with a UNION ALL plus indexes if balances get slow.
create view public.account_balances
with (security_invoker = true) as
select
  a.id,
  a.user_id,
  a.name,
  a.type,
  a.opening_balance,
  a.archived_at,
  a.created_at,
  a.opening_balance + coalesce(sum(
    case
      when t.kind = 'income' and t.account_id = a.id then t.amount
      when t.kind = 'expense' and t.account_id = a.id then -t.amount
      when t.kind = 'transfer' and t.account_id = a.id then -t.amount
      when t.kind = 'transfer' and t.to_account_id = a.id then t.amount
    end
  ), 0) as balance
from public.accounts a
left join public.transactions t
  on t.deleted_at is null
  and (t.account_id = a.id or t.to_account_id = a.id)
group by a.id;

grant select on public.account_balances to authenticated;
