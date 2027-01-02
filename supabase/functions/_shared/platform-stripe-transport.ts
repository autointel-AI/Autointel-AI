// Sandbox-only Stripe transport. Never use connected merchant account headers.
export function platformStripeTransport(secret: string, expectedAccount: string) {
  if (!secret.startsWith("sk_test_") || !/^acct_[A-Za-z0-9]+$/.test(expectedAccount)) throw new Error("Sandbox configuration required");
  const headers = {Authorization:"Bearer "+secret};
  async function request(path: string, init: RequestInit = {}) {
    const response = await fetch("https://api.stripe.com/v1/"+path,{...init,redirect:"error",signal:AbortSignal.timeout(15000),headers:{...headers,...init.headers}});
    if (!response.ok) throw new Error("Stripe request failed");
    return await response.json();
  }
  return {
    async verifyAccount() {
      const account = await request("account");
      if (account.id !== expectedAccount) throw new Error("Unexpected Stripe account");
    },
    async create(fields: URLSearchParams, key: string) {
      await this.verifyAccount();
      return request("checkout/sessions",{method:"POST",headers:{"Content-Type":"application/x-www-form-urlencoded","Idempotency-Key":key},body:fields});
    },
    async retrieve(sessionId: string) {
      if (!/^cs_test_[A-Za-z0-9]+$/.test(sessionId)) throw new Error("Invalid sandbox session");
      await this.verifyAccount();
      return request("checkout/sessions/"+sessionId);
    }
  };
}
