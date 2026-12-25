export type RepoErrorCode = 'NETWORK' | 'SERVER' | 'TIMEOUT' | 'VALIDATION' | 'NOT_FOUND' | 'AUTH' | 'LOCKED' | 'CONFLICT' | 'QUOTE_EXPIRED';
/** Every repository failure is a RepoError, so screens can say what happened and whether retrying is sensible. */
export class RepoError extends Error {
  constructor(public code: RepoErrorCode, message: string, public retryable = false, public field?: string) {
    super(message);
    this.name = 'RepoError';
  }
}
export const isRepoError = (e: unknown): e is RepoError => e instanceof RepoError;
/** One sentence for the person: what happened and what to do. */
export function describeError(e: unknown): { title: string; detail: string; retryable: boolean } {
  if (isRepoError(e)) {
    switch (e.code) {
      case 'NETWORK': return { title: 'Could not reach Amãna', detail: 'Check your connection. Nothing was changed. Try again.', retryable: true };
      case 'TIMEOUT': return { title: 'This is taking too long', detail: 'The request timed out. Nothing was changed. Try again.', retryable: true };
      case 'SERVER': return { title: 'Something went wrong on our side', detail: 'This is not your fault. Nothing was changed. Try again in a moment.', retryable: true };
      case 'NOT_FOUND': return { title: 'We could not find that', detail: e.message, retryable: false };
      case 'LOCKED': return { title: 'Sign-in is locked', detail: e.message, retryable: false };
      default: return { title: 'That did not work', detail: e.message, retryable: e.retryable };
    }
  }
  return { title: 'Something went wrong', detail: e instanceof Error ? e.message : 'Try again.', retryable: true };
}
