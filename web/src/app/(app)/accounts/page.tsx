import { AccountsList } from "./accounts-list";
import { CreateAccountForm } from "./create-account-form";

export default function AccountsPage() {
  return (
    <div className="flex flex-col gap-4">
      <h1 className="text-2xl font-semibold">Accounts</h1>
      <CreateAccountForm />
      <AccountsList />
    </div>
  );
}
