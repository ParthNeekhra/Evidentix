import React from 'react';
import { cn } from '@/utils/cn';

export function EmptyState({
  icon: Icon,
  title,
  description,
  action,
  className,
}) {
  return (
    <div
      className={cn(
        'border border-dashed border-slate-300 bg-slate-50/60 rounded-xl px-6 py-10 text-center flex flex-col items-center',
        className
      )}
    >
      {Icon && (
        <div className="h-11 w-11 rounded-xl bg-white border border-slate-200 shadow-sm flex items-center justify-center text-slate-500 mb-3">
          <Icon className="h-5 w-5" aria-hidden="true" />
        </div>
      )}
      <h4 className="text-sm font-semibold text-slate-900">{title}</h4>
      {description && (
        <p className="text-sm text-slate-500 max-w-md mt-1">{description}</p>
      )}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
