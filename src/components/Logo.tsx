import React from 'react';

interface Valid8LogoProps {
  className?: string;
  size?: 'sm' | 'md' | 'lg';
}

export const Valid8LogoIcon: React.FC<{ sizeDp?: number; animate?: boolean }> = ({
  sizeDp = 64,
  animate = false,
}) => {
  return (
    <div
      style={{ width: sizeDp, height: sizeDp }}
      className={`relative flex items-center justify-center rounded-2xl bg-gradient-to-br from-amber-500 via-orange-500 to-amber-600 shadow-lg shadow-orange-500/25 text-white ${
        animate ? 'animate-bounce' : ''
      }`}
    >
      <svg
        className="w-3/5 h-3/5 stroke-current"
        fill="none"
        viewBox="0 0 24 24"
        strokeWidth="3"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <path d="M20 6L9 17l-5-5" />
      </svg>
      <div className="absolute -top-1 -right-1 w-3 h-3 bg-emerald-400 rounded-full border-2 border-slate-900 animate-pulse" />
    </div>
  );
};

export const Valid8Logo: React.FC<Valid8LogoProps> = ({ size = 'md' }) => {
  const iconSize = size === 'sm' ? 36 : size === 'lg' ? 72 : 52;
  const textSize = size === 'sm' ? 'text-xl' : size === 'lg' ? 'text-3xl' : 'text-2xl';

  return (
    <div className="flex items-center gap-3 select-none">
      <Valid8LogoIcon sizeDp={iconSize} />
      <div className="flex flex-col">
        <span className={`font-heading font-extrabold tracking-tight ${textSize} text-slate-900 dark:text-white flex items-center gap-0.5`}>
          Valid<span className="text-orange-500">8</span>
        </span>
        <span className="text-[10px] font-semibold tracking-widest text-slate-400 dark:text-slate-500 uppercase -mt-1">
          Quality Inspection
        </span>
      </div>
    </div>
  );
};
