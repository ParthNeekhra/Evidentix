import React from 'react';
import { cn } from '@/utils/cn';

const BADGE_VARIANTS = {
  neutral: 'bg-slate-100 text-slate-700 border-slate-200',
  navy: 'bg-navy-50 text-navy-800 border-navy-100',
  info: 'bg-sky-50 text-sky-800 border-sky-200',
  success: 'bg-success-50 text-success-700 border-success-100',
  warning: 'bg-warning-50 text-warning-700 border-warning-100',
  danger: 'bg-danger-50 text-danger-700 border-danger-100',
};

const DOT_VARIANTS = {
  neutral: 'bg-slate-500',
  navy: 'bg-navy-700',
  info: 'bg-sky-600',
  success: 'bg-success-600',
  warning: 'bg-warning-600',
  danger: 'bg-danger-600',
};

export function Badge({
  children,
  variant = 'neutral',
  dot = false,
  className,
}) {
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium border whitespace-nowrap',
        BADGE_VARIANTS[variant] || BADGE_VARIANTS.neutral,
        className
      )}
    >
      {dot && (
        <span
          className={cn(
            'h-1.5 w-1.5 rounded-full shrink-0',
            DOT_VARIANTS[variant] || DOT_VARIANTS.neutral
          )}
          aria-hidden="true"
        />
      )}
      {children}
    </span>
  );
}
