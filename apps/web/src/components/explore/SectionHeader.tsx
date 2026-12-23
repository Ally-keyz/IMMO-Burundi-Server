import type { ReactNode } from 'react';

interface SectionHeaderProps {
  title: string;
  desc?: string;
  action?: ReactNode;
  className?: string;
}

/** Centered section header: title and description centered, action below. */
export default function SectionHeader({ title, desc, action, className = '' }: SectionHeaderProps): JSX.Element {
  return (
    <div className={`mb-8 flex flex-col items-center gap-4 text-center ${className}`}>
      <div>
        <h2 className="text-3xl font-medium text-gray-900">{title}</h2>
        {desc ? <p className="mt-1 text-meta text-gray-500">{desc}</p> : null}
      </div>
      {action ? <div className="shrink-0">{action}</div> : null}
    </div>
  );
}