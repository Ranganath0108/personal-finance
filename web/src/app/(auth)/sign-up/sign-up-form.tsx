"use client";

import { useActionState } from "react";
import { signUp, type SignUpState } from "./actions";

const initial: SignUpState = {};
const input =
  "w-full rounded border border-zinc-300 px-3 py-2 dark:border-zinc-700";

export function SignUpForm() {
  const [state, formAction, pending] = useActionState(signUp, initial);

  if (state.checkEmail) {
    return (
      <p>
        Check your email for a confirmation link, then{" "}
        <a href="/sign-in" className="underline">
          sign in
        </a>
        .
      </p>
    );
  }

  return (
    <form action={formAction} className="flex flex-col gap-4">
      <label className="flex flex-col gap-1">
        Name
        <input name="name" type="text" autoComplete="name" className={input} />
      </label>
      <label className="flex flex-col gap-1">
        Email
        <input
          name="email"
          type="email"
          required
          autoComplete="email"
          className={input}
        />
      </label>
      <label className="flex flex-col gap-1">
        Password
        <input
          name="password"
          type="password"
          required
          minLength={8}
          autoComplete="new-password"
          className={input}
        />
      </label>
      {state.error && (
        <p role="alert" className="text-red-600">
          {state.error}
        </p>
      )}
      <button
        type="submit"
        disabled={pending}
        className="rounded bg-foreground px-3 py-2 text-background disabled:opacity-50"
      >
        {pending ? "Creating account…" : "Create account"}
      </button>
      <p>
        Already have an account?{" "}
        <a href="/sign-in" className="underline">
          Sign in
        </a>
      </p>
    </form>
  );
}
