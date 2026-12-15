import Link from "next/link";
import { SignOutButton } from "@/components/sign-out-button";

// Each story adds its own entry here (Accounts, Transactions, Budgets, ...).
const NAV = [{ href: "/", label: "Dashboard" }];

function NavLinks() {
  return NAV.map(({ href, label }) => (
    <Link key={href} href={href}>
      {label}
    </Link>
  ));
}

// Signed-in shell: top bar on desktop, bottom tab bar on phones.
export default function AppLayout({ children }: LayoutProps<"/">) {
  return (
    <div className="flex min-h-full flex-1 flex-col">
      <header className="flex items-center justify-between border-b border-zinc-200 px-4 py-3 dark:border-zinc-800">
        <span className="font-semibold">Personal Finance</span>
        <nav className="hidden gap-6 sm:flex">
          <NavLinks />
        </nav>
        <SignOutButton />
      </header>
      <main className="flex-1 p-4">{children}</main>
      <nav className="sticky bottom-0 flex justify-around border-t border-zinc-200 bg-background py-3 sm:hidden dark:border-zinc-800">
        <NavLinks />
      </nav>
    </div>
  );
}
