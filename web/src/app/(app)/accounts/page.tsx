import { AccountsList } from "./accounts-list";

export default function AccountsPage() {
  return (
    <div className="flex flex-col gap-4">
      <h1 className="text-2xl font-semibold">Accounts</h1>
      <AccountsList />
    </div>
  );
}
