import React from 'react';
import { cn } from '@/utils/cn';

export function Card({ children, className, padding = false, ...props }) {
  return (
    <div
      className={cn(
        'bg-white border border-slate-200 rounded-xl shadow-sm',
        padding && 'p-5 sm:p-6',
        className
      )}
      {...props}
    >
      {children}
    </div>
  );
}

export function CardHeader({ children, className, action }) {
  return (
    <div
      className={cn(
        'px-5 py-4 border-b border-slate-100 flex flex-wrap items-center justify-between gap-3',
        className
      )}
    >
      <div className="min-w-0 flex-1">{children}</div>
      {action && <div className="shrink-0">{action}</div>}
    </div>
  );
}

export function CardTitle({ children, className }) {
  return (
    <h3 className={cn('text-base font-semibold text-slate-900', className)}>
      {children}
    </h3>
  );
}

export function CardDescription({ children, className }) {
  return (
    <p className={cn('text-sm text-slate-500 mt-0.5', className)}>{children}</p>
  );
}

export function CardContent({ children, className }) {
  return <div className={cn('p-5', className)}>{children}</div>;
}

export function CardFooter({ children, className }) {
  return (
    <div
      className={cn(
        'px-5 py-3.5 bg-slate-50 border-t border-slate-100 rounded-b-xl flex flex-wrap items-center justify-between gap-3',
        className
      )}
    >
      {children}
    </div>
  );
}
