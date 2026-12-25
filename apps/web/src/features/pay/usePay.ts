import { useNavigate } from 'react-router';
import { useRepo } from '../../data/context';
import type { QuoteIssue } from '../../domain/models';
import { paths } from '../../app/routes';
import { flow, type Draft } from './flow';

/** Saves the draft, asks the repository for a quote, and opens the review screen. Blocking problems come back instead, so the form keeps its input. */
export function useGoToReview() {
  const repo = useRepo(); const navigate = useNavigate();
  return async (draft: Omit<Draft, 'idempotencyKey'>, o?: { newKey?: boolean }): Promise<{ issues: QuoteIssue[]; error?: unknown }> => {
    flow.setDraft(draft, o);
    try {
      const q = await repo.quoteTransfer(draft.request);
      if (q.issues.length) return { issues: q.issues };
      flow.setQuote(q); void navigate(paths.pay.review());
      return { issues: [] };
    } catch (error) { return { issues: [], error }; }
  };
}
