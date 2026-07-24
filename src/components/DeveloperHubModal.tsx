import React, { useState } from 'react';
import { Code, Copy, Check, ChevronDown, ChevronUp, Database, FileText, Server, Terminal, Smartphone } from 'lucide-react';
import { DEV_HUB_SNIPPETS } from '../data/mockData';

interface DeveloperHubModalProps {
  isOpen?: boolean;
  onToggle?: () => void;
  inline?: boolean;
}

export const DeveloperHubCard: React.FC = () => {
  const [isExpanded, setIsExpanded] = useState(false);
  const [selectedTab, setSelectedTab] = useState<'app' | 'pages' | 'sql' | 'env' | 'flutter' | 'guide'>('app');
  const [copied, setCopied] = useState(false);

  const getCodeText = () => {
    switch (selectedTab) {
      case 'app': return DEV_HUB_SNIPPETS.appRouter;
      case 'pages': return DEV_HUB_SNIPPETS.pagesRouter;
      case 'sql': return DEV_HUB_SNIPPETS.databaseSql;
      case 'env': return DEV_HUB_SNIPPETS.envLocal;
      case 'flutter': return DEV_HUB_SNIPPETS.flutterStructure;
      case 'guide': return DEV_HUB_SNIPPETS.setupGuide;
      default: return DEV_HUB_SNIPPETS.appRouter;
    }
  };

  const handleCopy = () => {
    navigator.clipboard.writeText(getCodeText());
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="w-full rounded-2xl bg-white dark:bg-slate-900/90 border border-slate-200 dark:border-slate-800 p-4 shadow-xl text-left transition-colors duration-200">
      <button
        onClick={() => setIsExpanded(!isExpanded)}
        className="w-full flex items-center justify-between text-left transition-colors hover:opacity-90"
      >
        <div className="flex items-center gap-2.5">
          <div className="p-2 rounded-lg bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20">
            <Code className="w-4 h-4" />
          </div>
          <div>
            <span className="font-heading font-bold text-sm text-slate-900 dark:text-slate-100">
              Developer Backend Hub
            </span>
            <p className="text-xs text-slate-500 dark:text-slate-400">PostgreSQL 'cisodashboard' API setup</p>
          </div>
        </div>
        <div className="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-slate-200">
          {isExpanded ? <ChevronUp className="w-5 h-5" /> : <ChevronDown className="w-5 h-5" />}
        </div>
      </button>

      {isExpanded && (
        <div className="mt-4 pt-3 border-t border-slate-200 dark:border-slate-800 space-y-3">
          <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
            Expose your PostgreSQL database ('cisodashboard') inside your project using these API routes to share the same backend:
          </p>

          {/* Tab selector buttons */}
          <div className="grid grid-cols-3 sm:grid-cols-6 gap-1.5 p-1 bg-slate-100 dark:bg-slate-950/80 rounded-xl border border-slate-200 dark:border-slate-800">
            {[
              { id: 'app', label: 'App Router', icon: Server },
              { id: 'pages', label: 'Pages Router', icon: FileText },
              { id: 'sql', label: 'Database SQL', icon: Database },
              { id: 'env', label: '.env.local', icon: Terminal },
              { id: 'flutter', label: 'Flutter Structure', icon: Smartphone },
              { id: 'guide', label: 'Setup Guide', icon: Code }
            ].map((tab) => {
              const Icon = tab.icon;
              const isActive = selectedTab === tab.id;
              return (
                <button
                  key={tab.id}
                  onClick={() => setSelectedTab(tab.id as any)}
                  className={`flex flex-col items-center justify-center gap-1 py-1.5 px-1 rounded-lg text-[10px] font-semibold transition-all ${
                    isActive
                      ? 'bg-purple-600 text-white shadow-md'
                      : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-slate-200 hover:bg-slate-200/50 dark:hover:bg-slate-800/50'
                  }`}
                >
                  <Icon className="w-3.5 h-3.5" />
                  <span className="truncate w-full text-center">{tab.label}</span>
                </button>
              );
            })}
          </div>

          {/* Code Viewer Container */}
          <div className="relative rounded-xl bg-slate-900 dark:bg-slate-950 border border-slate-800 overflow-hidden text-emerald-400">
            <div className="flex items-center justify-between px-3 py-2 bg-slate-800/80 dark:bg-slate-900 border-b border-slate-800">
              <span className="text-[11px] font-mono font-semibold text-slate-300 dark:text-slate-400">
                {selectedTab === 'app' && 'app/api/login/route.ts'}
                {selectedTab === 'pages' && 'pages/api/login.ts'}
                {selectedTab === 'sql' && 'setup.sql'}
                {selectedTab === 'env' && '.env.local'}
                {selectedTab === 'flutter' && 'FLUTTER_PROJECT_STRUCTURE.md'}
                {selectedTab === 'guide' && 'WINDOWS_LOCAL_SETUP.md'}
              </span>
              <button
                onClick={handleCopy}
                className="flex items-center gap-1.5 px-2 py-1 rounded-md bg-emerald-500/10 hover:bg-emerald-500/20 text-emerald-400 text-xs font-semibold transition-colors"
              >
                {copied ? <Check className="w-3.5 h-3.5" /> : <Copy className="w-3.5 h-3.5" />}
                <span>{copied ? 'Copied!' : 'Copy Code'}</span>
              </button>
            </div>

            <pre className="p-3 max-h-56 overflow-y-auto text-xs font-mono text-emerald-400 leading-relaxed select-text">
              <code>{getCodeText()}</code>
            </pre>
          </div>
        </div>
      )}
    </div>
  );
};
