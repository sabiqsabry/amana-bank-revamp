// Password rules follow current guidance: length over composition, paste allowed, no expiry. Pure.
export interface PasswordCheck { ok: boolean; problems: string[] }
export function checkNewPassword(current: string, next: string, confirm: string, username = 'demo'): PasswordCheck {
  const problems: string[] = [];
  if (!current) problems.push('Enter your current password.');
  if (next.length < 12) problems.push('Use at least 12 characters. A few random words work well.');
  if (next.length > 128) problems.push('Use 128 characters or fewer.');
  if (next && current && next === current) problems.push('The new password must differ from the current one.');
  if (next && next.toLowerCase().includes(username.toLowerCase())) problems.push('Do not include your username.');
  if (next && confirm !== next) problems.push('The two new passwords do not match.');
  return { ok: problems.length === 0, problems };
}
