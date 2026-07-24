import React, { useEffect } from 'react';
import { Valid8LogoIcon } from '../components/Logo';

interface LogoAnimationScreenProps {
  onComplete: () => void;
}

export const LogoAnimationScreen: React.FC<LogoAnimationScreenProps> = ({ onComplete }) => {
  useEffect(() => {
    const timer = setTimeout(() => {
      onComplete();
    }, 1200);
    return () => clearTimeout(timer);
  }, [onComplete]);

  return (
    <div className="min-h-screen w-full bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-white flex flex-col items-center justify-center p-6 select-none animate-in fade-in duration-300 transition-colors duration-200">
      <div className="flex flex-col items-center gap-6">
        <Valid8LogoIcon sizeDp={96} animate={true} />
        
        <div className="flex flex-col items-center gap-2">
          <h2 className="font-heading font-extrabold text-3xl tracking-tight text-slate-900 dark:text-white flex items-center gap-1">
            Valid<span className="text-orange-500">8</span>
          </h2>
          <span className="text-xs font-semibold tracking-widest text-slate-500 dark:text-slate-400 uppercase">
            Quality Inspection System
          </span>
        </div>

        <div className="w-32 h-1 bg-slate-200 dark:bg-slate-800 rounded-full overflow-hidden mt-4">
          <div className="h-full bg-gradient-to-r from-amber-500 to-orange-500 animate-pulse w-full" />
        </div>
      </div>
    </div>
  );
};
