import { createContext, forwardRef, useContext, useEffect, useId, useRef, useState, type InputHTMLAttributes, type ReactNode, type SelectHTMLAttributes, type TextareaHTMLAttributes } from 'react';
import { AlertCircle } from 'lucide-react';
import { formatMoney, parseMoney, toInputValue } from '../domain/money';
import { cx } from './cx';
import s from './Field.module.css';

interface FieldCtx { id: string; describedBy: string | undefined; invalid: boolean; required: boolean }
const Ctx = createContext<FieldCtx | null>(null);
const useFieldCtx = () => useContext(Ctx);

export interface FieldProps { label: ReactNode; hint?: ReactNode; error?: ReactNode; required?: boolean; optionalText?: string; children: ReactNode; className?: string }
/** Persistent label above the control, hint under it, inline error that says what, why and how to fix. The input keeps its value on error. */
export function Field({ label, hint, error, required = false, optionalText, children, className }: FieldProps) {
  const id = useId();
  const hintId = hint ? `${id}-hint` : undefined, errId = error ? `${id}-err` : undefined;
  const describedBy = [hintId, errId].filter(Boolean).join(' ') || undefined;
  return (
    <Ctx.Provider value={{ id, describedBy, invalid: !!error, required }}>
      <div className={cx(s.field, className)}>
        <label htmlFor={id} className={s.label}>{label}{!required && optionalText && <span className={s.optional}> ({optionalText})</span>}</label>
        {children}
        {hint && <p id={hintId} className={s.hint}>{hint}</p>}
        {error && <p id={errId} className={s.error} role="alert"><AlertCircle size={16} aria-hidden /><span>{error}</span></p>}
      </div>
    </Ctx.Provider>
  );
}
function useControlProps() {
  const f = useFieldCtx();
  return { id: f?.id, 'aria-describedby': f?.describedBy, 'aria-invalid': f?.invalid || undefined, required: f?.required || undefined };
}

export const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement> & { trailing?: ReactNode; leading?: ReactNode }>(function Input({ className, trailing, leading, ...rest }, ref) {
  const c = useControlProps();
  return (
    <span className={cx(s.control, c['aria-invalid'] && s.invalid, rest.disabled && s.disabled, className)}>
      {leading && <span className={s.affix}>{leading}</span>}
      <input ref={ref} className={s.input} {...c} {...rest} />
      {trailing && <span className={s.trailing}>{trailing}</span>}
    </span>
  );
});
export const Textarea = forwardRef<HTMLTextAreaElement, TextareaHTMLAttributes<HTMLTextAreaElement>>(function Textarea({ className, ...rest }, ref) {
  const c = useControlProps();
  return <span className={cx(s.control, c['aria-invalid'] && s.invalid, className)}><textarea ref={ref} rows={3} className={cx(s.input, s.textarea)} {...c} {...rest} /></span>;
});
export const Select = forwardRef<HTMLSelectElement, SelectHTMLAttributes<HTMLSelectElement>>(function Select({ className, children, ...rest }, ref) {
  const c = useControlProps();
  return <span className={cx(s.control, s.selectWrap, c['aria-invalid'] && s.invalid, className)}><select ref={ref} className={cx(s.input, s.select)} {...c} {...rest}>{children}</select></span>;
});

export interface AmountInputProps { valueMinor: number | null; onChange: (minor: number | null, raw: string) => void; disabled?: boolean; name?: string; placeholder?: string; currency?: string; max?: number; onBlur?: () => void }
/** Amount in LKR: shows the currency, uses a decimal keypad, never accepts more than 2 decimals, formats on blur. Value is integer minor units. */
export const AmountInput = forwardRef<HTMLInputElement, AmountInputProps>(function AmountInput({ valueMinor, onChange, disabled, name, placeholder = '0.00', currency = 'LKR', max, onBlur }, ref) {
  const c = useControlProps();
  const [raw, setRaw] = useState(valueMinor == null ? '' : toInputValue(valueMinor));
  const focused = useRef(false);
  useEffect(() => { if (!focused.current) setRaw(valueMinor == null ? '' : toInputValue(valueMinor)); }, [valueMinor]);
  return (
    <span className={cx(s.control, s.amount, c['aria-invalid'] && s.invalid, disabled && s.disabled)}>
      <span className={s.affix} aria-hidden>{currency}</span>
      <input
        ref={ref} className={cx(s.input, s.amountInput)} inputMode="decimal" autoComplete="off" name={name} placeholder={placeholder} disabled={disabled} value={raw} {...c}
        onFocus={() => { focused.current = true; }}
        onChange={(e) => {
          const v = e.target.value.replace(/[^\d.,]/g, '');
          setRaw(v);
          const m = parseMoney(v);
          onChange(v === '' ? null : m != null && (max == null || m <= max) ? m : m, v);
        }}
        onBlur={() => { focused.current = false; const m = parseMoney(raw); if (m != null) setRaw(toInputValue(m)); onBlur?.(); }}
      />
      <span className="sr-only">{valueMinor != null ? formatMoney(valueMinor) : ''}</span>
    </span>
  );
});
