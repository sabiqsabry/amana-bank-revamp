import { forwardRef, type ButtonHTMLAttributes, type ReactNode } from 'react';
import { Link, type LinkProps } from 'react-router';
import { Loader2 } from 'lucide-react';
import { cx } from './cx';
import s from './Button.module.css';

export type ButtonVariant = 'primary' | 'secondary' | 'quiet' | 'destructive';
export interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant; size?: 'sm' | 'md' | 'lg'; /** Keeps the label in layout (width never changes) and shows a spinner. */ loading?: boolean;
  icon?: ReactNode; iconAfter?: ReactNode; block?: boolean;
}
export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  { variant = 'secondary', size = 'md', loading = false, icon, iconAfter, block, className, children, disabled, type = 'button', ...rest }, ref,
) {
  return (
    <button ref={ref} type={type} className={cx(s.btn, s[variant], s[size], block && s.block, loading && s.loading, className)} disabled={disabled || loading} aria-busy={loading || undefined} {...rest}>
      <span className={s.content}>{icon}{children != null && <span className={s.label}>{children}</span>}{iconAfter}</span>
      {loading && <span className={s.spinner} aria-hidden><Loader2 size={18} /></span>}
    </button>
  );
});

/** A router link that looks like a Button. */
export function LinkButton({ variant = 'secondary', size = 'md', icon, iconAfter, block, className, children, ...rest }: LinkProps & Pick<ButtonProps, 'variant' | 'size' | 'icon' | 'iconAfter' | 'block'>) {
  return <Link className={cx(s.btn, s[variant], s[size], block && s.block, className)} {...rest}><span className={s.content}>{icon}<span className={s.label}>{children}</span>{iconAfter}</span></Link>;
}
