const inr = new Intl.NumberFormat("en-IN", {
  style: "currency",
  currency: "INR",
});

// Display only: the amount stays a string everywhere else. At most 14 digits,
// so the conversion is exact to the paisa.
export function formatInr(amount: string): string {
  return inr.format(Number(amount));
}
