// Select the original trial expiry, never a client-supplied duration.
// Rows must come from the authenticated owner's workspace and trial claim.
export function resolveOriginalTrialEnd(claimEnd: unknown, workspaceEnd: unknown) {
  if (typeof claimEnd !== "string" || typeof workspaceEnd !== "string") return null;
  const claim = Date.parse(claimEnd), workspace = Date.parse(workspaceEnd);
  if (!Number.isFinite(claim) || !Number.isFinite(workspace) || claim <= 0 || workspace <= 0) return null;
  // Use the earlier expiry if records disagree; never grant a fresh trial.
  return Math.floor(Math.min(claim,workspace)/1000);
}
