import Link from "next/link";
import { Providers } from "@/components/providers";
import { SignOutButton } from "@/components/sign-out-button";
import { UserName } from "@/components/user-name";

// Each story adds its own entry here (Accounts, Transactions, Budgets, ...).
const NAV = [
  { href: "/", label: "Dashboard" },
  { href: "/accounts", label: "Accounts" },
];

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
    <Providers>
      <div className="flex min-h-full flex-1 flex-col">
        <header className="flex items-center justify-between border-b border-border px-4 py-3">
          <span className="font-semibold">Personal Finance</span>
          <nav className="hidden gap-6 sm:flex">
            <NavLinks />
          </nav>
          <div className="flex items-center gap-4">
            <UserName />
            <SignOutButton />
          </div>
        </header>
        <main className="flex-1 p-4">{children}</main>
        <nav className="sticky bottom-0 flex justify-around border-t border-border bg-background py-3 sm:hidden">
          <NavLinks />
        </nav>
      </div>
    </Providers>
  );
}
