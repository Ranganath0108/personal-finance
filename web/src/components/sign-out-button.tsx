import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

async function signOut() {
  "use server";
  const supabase = await createClient();
  await supabase.auth.signOut();
  redirect("/sign-in");
}

export function SignOutButton() {
  return (
    <form action={signOut}>
      <button type="submit" className="underline">
        Sign out
      </button>
    </form>
  );
}
