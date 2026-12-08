export function getPasswordPolicyError(password) {
  if (typeof password !== "string" || password.length < 12) {
    return "Use at least 12 characters for your password.";
  }
  if (!/[a-z]/.test(password) || !/[A-Z]/.test(password)) {
    return "Include at least one uppercase and one lowercase letter.";
  }
  if (!/[0-9]/.test(password)) {
    return "Include at least one number.";
  }
  if (!/[^A-Za-z0-9]/.test(password)) {
    return "Include at least one symbol (for example: !, @, or #).";
  }
  return "";
}
