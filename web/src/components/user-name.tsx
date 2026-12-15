"use client";

import { useQuery } from "@tanstack/react-query";
import { apiFetch, type Me } from "@/lib/api";

// Proves the whole chain: Supabase session -> token -> FastAPI -> RLS read.
export function UserName() {
  const { data } = useQuery({
    queryKey: ["me"],
    queryFn: () => apiFetch<Me>("/me"),
  });
  return (
    <span className="text-sm">{data?.display_name ?? data?.email ?? ""}</span>
  );
}
