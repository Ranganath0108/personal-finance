variable "project_id" {
  type    = string
  default = "ranganath-project"
}

# Mumbai, Tier 1 pricing (D-22, task 5.2).
variable "region" {
  type    = string
  default = "asia-south1"
}

# Runtime config for the API (task 7.10). All three are public values: the anon key is
# the publishable key and the API acts as the signed-in user with their own token.
# CI passes them in as TF_VAR_* from GitHub repository variables.
variable "supabase_url" {
  type = string
}

variable "supabase_anon_key" {
  type = string
}

# Browser origins allowed to call the API, comma-separated (the Vercel production URL).
# ponytail: Vercel preview URLs are not allowed, so previews cannot call the live API.
variable "allowed_origins" {
  type = string
}
