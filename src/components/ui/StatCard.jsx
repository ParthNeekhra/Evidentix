import React from 'react';
import { cn } from '@/utils/cn';

const TONE_CLASSES = {
  navy: 'bg-navy-50 text-navy-800 border-navy-100',
  success: 'bg-success-50 text-success-700 border-success-100',
  warning: 'bg-warning-50 text-warning-700 border-warning-100',
  danger: 'bg-danger-50 text-danger-700 border-danger-100',
  neutral: 'bg-slate-100 text-slate-700 border-slate-200',
};

export function StatCard({
  title,
  value,
  subtitle,
  icon: Icon,
  tone = 'navy',
  className,
}) {
  return (
    <div
      className={cn(
        'bg-white border border-slate-200 rounded-xl p-5 shadow-sm flex items-start justify-between gap-4',
        className
      )}
    >
      <div className="min-w-0">
        <p className="text-xs font-medium uppercase tracking-wider text-slate-500">
          {title}
        </p>
        <p className="mt-2 text-2xl font-bold text-slate-900 tabular-nums">
          {value}
        </p>
        {subtitle && (
          <p className="mt-1 text-xs text-slate-500 truncate">{subtitle}</p>
        )}
      </div>
      {Icon && (
        <div
          className={cn(
            'h-10 w-10 rounded-lg border flex items-center justify-center shrink-0',
            TONE_CLASSES[tone] || TONE_CLASSES.navy
          )}
        >
          <Icon className="h-5 w-5" aria-hidden="true" />
        </div>
      )}
    </div>
  );
}
