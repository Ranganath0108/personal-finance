-- Task:     6.7
-- Author:   ranganath0108
-- Purpose:  seed the system default categories (user_id null), shared by every user
-- Decision: D-05, D-26, D-27. Later additions are new migrations like this one.

insert into public.categories (user_id, name, kind) values
  -- expense
  (null, 'Food & Dining', 'expense'),
  (null, 'Groceries', 'expense'),
  (null, 'Transport', 'expense'),
  (null, 'Fuel', 'expense'),
  (null, 'Rent', 'expense'),
  (null, 'Utilities', 'expense'),
  (null, 'Mobile & Internet', 'expense'),
  (null, 'Shopping', 'expense'),
  (null, 'Health', 'expense'),
  (null, 'Insurance', 'expense'),
  (null, 'Education', 'expense'),
  (null, 'Entertainment', 'expense'),
  (null, 'Travel', 'expense'),
  (null, 'EMI & Loans', 'expense'),
  (null, 'Subscriptions', 'expense'),
  (null, 'Gifts & Donations', 'expense'),
  (null, 'Taxes', 'expense'),
  -- Money leaves the account but is not spent; Phase 2 models it properly (net worth).
  (null, 'Investments', 'expense'),
  (null, 'Other', 'expense'),
  -- income
  (null, 'Salary', 'income'),
  (null, 'Business', 'income'),
  (null, 'Interest', 'income'),
  (null, 'Dividends', 'income'),
  (null, 'Rental income', 'income'),
  (null, 'Refunds', 'income'),
  (null, 'Gifts received', 'income'),
  (null, 'Other', 'income');
