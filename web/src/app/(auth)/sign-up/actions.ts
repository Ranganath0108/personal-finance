"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export type SignUpState = { error?: string; checkEmail?: boolean };

export async function signUp(
  _prev: SignUpState,
  formData: FormData,
): Promise<SignUpState> {
  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email: String(formData.get("email")),
    password: String(formData.get("password")),
    // The handle_new_user trigger copies this into profiles.display_name.
    options: { data: { display_name: String(formData.get("name")) } },
  });

  if (error) return { error: error.message };
  // With email confirmation on, there is no session until the link is clicked.
  if (!data.session) return { checkEmail: true };
  redirect("/");
}
