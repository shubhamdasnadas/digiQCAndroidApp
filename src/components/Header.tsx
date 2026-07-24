import React from 'react';
import { Menu, Search, Database, Building2 } from 'lucide-react';
import { Valid8Logo } from './Logo';

interface HeaderProps {
  onMenuClick: () => void;
  selectedProject: string;
  onProjectChange: (project: string) => void;
  searchQuery: string;
  onSearchChange: (query: string) => void;
  dbConnected: boolean;
  dbStatus: string;
}

export const Header: React.FC<HeaderProps> = ({
  onMenuClick,
  selectedProject,
  onProjectChange,
  searchQuery,
  onSearchChange,
  dbConnected,
  dbStatus
}) => {
  return (
    <header className="sticky top-0 z-30 bg-white/90 dark:bg-slate-900/90 backdrop-blur-md border-b border-slate-200 dark:border-slate-800 px-4 py-3 transition-colors duration-200">
      <div className="max-w-7xl mx-auto flex items-center justify-between gap-3">
        {/* Left Section: Menu button & Logo */}
        <div className="flex items-center gap-3">
          <button
            onClick={onMenuClick}
            className="p-2 rounded-xl text-slate-700 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800 focus:outline-hidden transition-colors"
            title="Open Drawer Menu"
          >
            <Menu className="w-5 h-5" />
          </button>

          <Valid8Logo size="sm" />
        </div>

        {/* Middle Section: Project Selector & Search Bar */}
        <div className="hidden md:flex items-center gap-3 flex-1 max-w-xl">
          {/* Project selector dropdown */}
          <div className="relative">
            <select
              value={selectedProject}
              onChange={(e) => onProjectChange(e.target.value)}
              className="appearance-none bg-slate-100 dark:bg-slate-800 border border-slate-300 dark:border-slate-700 text-slate-800 dark:text-slate-200 text-xs font-semibold rounded-xl pl-8 pr-7 py-2 focus:outline-hidden focus:border-orange-500 cursor-pointer transition-colors"
            >
              <option value="Training Project">Training Project</option>
              <option value="ANKUR">ANKUR</option>
              <option value="Sunlight Towers">Sunlight Towers</option>
              <option value="North Avenue">North Avenue</option>
            </select>
            <Building2 className="w-4 h-4 text-orange-500 dark:text-orange-400 absolute left-2.5 top-2.5 pointer-events-none" />
          </div>

          {/* Search Bar */}
          <div className="relative flex-1">
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => onSearchChange(e.target.value)}
              placeholder="Search checklists, locations, or issues..."
              className="w-full bg-slate-100 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 rounded-xl pl-9 pr-3 py-1.5 text-xs text-slate-900 dark:text-slate-200 placeholder-slate-400 dark:placeholder-slate-500 focus:outline-hidden focus:border-orange-500 transition-colors"
            />
            <Search className="w-4 h-4 text-slate-400 dark:text-slate-500 absolute left-3 top-2 pointer-events-none" />
          </div>
        </div>

        {/* Right Section: Database Status Indicator */}
        <div className="flex items-center gap-2">
          <div className="hidden sm:flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-slate-100 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-[11px]">
            <Database className={`w-3.5 h-3.5 ${dbConnected ? 'text-emerald-500 dark:text-emerald-400' : 'text-amber-500 dark:text-amber-400'}`} />
            <span className={`font-semibold ${dbConnected ? 'text-emerald-600 dark:text-emerald-400' : 'text-amber-600 dark:text-amber-400'}`}>
              {dbConnected ? 'PostgreSQL Active' : 'Offline / Room Mode'}
            </span>
          </div>

          {/* Mobile search toggle / Project indicator */}
          <div className="md:hidden flex items-center">
            <select
              value={selectedProject}
              onChange={(e) => onProjectChange(e.target.value)}
              className="bg-slate-100 dark:bg-slate-800 border border-slate-300 dark:border-slate-700 text-slate-800 dark:text-slate-200 text-xs font-bold rounded-lg px-2 py-1"
            >
              <option value="Training Project">TP (Training)</option>
              <option value="ANKUR">ANKUR</option>
              <option value="Sunlight Towers">SL</option>
            </select>
          </div>
        </div>
      </div>
    </header>
  );
};
