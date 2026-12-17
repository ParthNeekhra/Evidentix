import React from 'react';
import { cn } from '@/utils/cn';

function FieldWrapper({ id, label, required, error, hint, children, className }) {
  return (
    <div className={cn('space-y-1.5', className)}>
      {label && (
        <label
          htmlFor={id}
          className="block text-sm font-medium text-slate-700"
        >
          {label}
          {required && <span className="text-danger-600 ml-0.5">*</span>}
        </label>
      )}
      {children}
      {error ? (
        <p className="text-xs font-medium text-danger-700" role="alert">
          {error}
        </p>
      ) : (
        hint && <p className="text-xs text-slate-500">{hint}</p>
      )}
    </div>
  );
}

const baseInputClasses =
  'w-full rounded-lg border bg-white text-sm text-slate-900 placeholder:text-slate-400 transition-colors focus:outline-none focus:ring-2 focus:ring-navy-700/20 focus:border-navy-700 disabled:bg-slate-50 disabled:text-slate-500 disabled:cursor-not-allowed';

export function Input({
  id,
  label,
  required,
  error,
  hint,
  leftIcon: LeftIcon,
  className,
  inputClassName,
  ...props
}) {
  const fieldId = id || props.name;
  return (
    <FieldWrapper
      id={fieldId}
      label={label}
      required={required}
      error={error}
      hint={hint}
      className={className}
    >
      <div className="relative">
        {LeftIcon && (
          <LeftIcon
            className="h-4 w-4 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none"
            aria-hidden="true"
          />
        )}
        <input
          id={fieldId}
          className={cn(
            baseInputClasses,
            'h-10 px-3',
            LeftIcon && 'pl-9',
            error ? 'border-danger-600 focus:border-danger-600 focus:ring-danger-600/20' : 'border-slate-300',
            inputClassName
          )}
          {...props}
        />
      </div>
    </FieldWrapper>
  );
}

export function Textarea({
  id,
  label,
  required,
  error,
  hint,
  rows = 3,
  className,
  textareaClassName,
  ...props
}) {
  const fieldId = id || props.name;
  return (
    <FieldWrapper
      id={fieldId}
      label={label}
      required={required}
      error={error}
      hint={hint}
      className={className}
    >
      <textarea
        id={fieldId}
        rows={rows}
        className={cn(
          baseInputClasses,
          'p-3',
          error ? 'border-danger-600 focus:border-danger-600 focus:ring-danger-600/20' : 'border-slate-300',
          textareaClassName
        )}
        {...props}
      />
    </FieldWrapper>
  );
}

export function Select({
  id,
  label,
  required,
  error,
  hint,
  options = [],
  placeholder,
  className,
  selectClassName,
  children,
  ...props
}) {
  const fieldId = id || props.name;
  return (
    <FieldWrapper
      id={fieldId}
      label={label}
      required={required}
      error={error}
      hint={hint}
      className={className}
    >
      <select
        id={fieldId}
        className={cn(
          baseInputClasses,
          'h-10 px-3',
          error ? 'border-danger-600 focus:border-danger-600 focus:ring-danger-600/20' : 'border-slate-300',
          selectClassName
        )}
        {...props}
      >
        {placeholder && <option value="">{placeholder}</option>}
        {options.map((opt) => (
          <option key={opt.value} value={opt.value}>
            {opt.label}
          </option>
        ))}
        {children}
      </select>
    </FieldWrapper>
  );
}
