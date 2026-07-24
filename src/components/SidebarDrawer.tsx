import React from 'react';
import {
  User,
  Globe,
  Laptop,
  HelpCircle,
  Compass,
  List,
  Edit,
  Sun,
  Moon,
  Settings,
  LogOut,
  X,
  CheckCircle2
} from 'lucide-react';

interface SidebarDrawerProps {
  isOpen: boolean;
  onClose: () => void;
  userName: string;
  userEmail: string;
  selectedOrganization: string;
  darkMode: boolean | null; // null = system, true = dark, false = light
  setDarkMode: (mode: boolean | null) => void;
  onLogout: () => void;
}

export const SidebarDrawer: React.FC<SidebarDrawerProps> = ({
  isOpen,
  onClose,
  userName,
  userEmail,
  selectedOrganization,
  darkMode,
  setDarkMode,
  onLogout,
}) => {
  if (!isOpen) return null;

  const displayName = userName.includes('@')
    ? userName.split('@')[0].replace('.', ' ')
    : userName || 'Saharsh Sathyanarayanan';

  const email = userEmail.includes('@') ? userEmail : 'saharsh.s@techsecdigital.com';

  return (
    <div className="fixed inset-0 z-50 flex">
      {/* Backdrop */}
      <div
        className="fixed inset-0 bg-slate-950/60 backdrop-blur-xs transition-opacity"
        onClick={onClose}
      />

      {/* Drawer Container */}
      <div className="relative w-80 max-w-[85vw] bg-white dark:bg-slate-900 border-r border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 flex flex-col h-full z-10 shadow-2xl animate-in slide-in-from-left duration-200">
        {/* Header Close button */}
        <div className="p-4 flex justify-between items-center border-b border-slate-200 dark:border-slate-800">
          <span className="text-xs font-bold tracking-widest text-slate-500 dark:text-slate-400 uppercase">Profile & Options</span>
          <button
            onClick={onClose}
            className="p-1.5 rounded-lg text-slate-500 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Scrollable Content */}
        <div className="flex-1 overflow-y-auto p-5 space-y-6">
          {/* User Profile Card */}
          <div className="flex flex-col items-start gap-3">
            <div className="w-16 h-16 rounded-full bg-orange-500/10 border-2 border-orange-500/30 flex items-center justify-center text-orange-500 font-bold text-xl shadow-inner">
              <User className="w-8 h-8" />
            </div>

            <div>
              <h3 className="font-heading font-bold text-lg text-slate-900 dark:text-white capitalize">{displayName}</h3>
              <p className="text-xs text-slate-500 dark:text-slate-400 font-mono mt-0.5">{email}</p>
              
              <div className="flex items-center gap-2 mt-2">
                <span className="text-xs text-slate-700 dark:text-slate-300 font-medium">+919664734717</span>
                <span className="inline-flex items-center gap-1 text-[9px] font-extrabold text-emerald-600 dark:text-emerald-400 bg-emerald-500/10 border border-emerald-500/30 px-1.5 py-0.5 rounded tracking-wider">
                  <CheckCircle2 className="w-2.5 h-2.5" /> VERIFIED
                </span>
              </div>
            </div>
          </div>

          {/* Active Organization */}
          <div className="p-3.5 rounded-xl bg-slate-100 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700/50 flex items-center gap-3">
            <div className="p-2 rounded-lg bg-orange-500/10 text-orange-600 dark:text-orange-400">
              <Globe className="w-5 h-5" />
            </div>
            <div className="flex flex-col">
              <span className="text-[10px] uppercase font-semibold text-slate-500 dark:text-slate-400 tracking-wider">Active Organisation</span>
              <span className="text-sm font-bold text-slate-900 dark:text-slate-100">{selectedOrganization}</span>
            </div>
          </div>

          {/* Navigation Items */}
          <div className="space-y-1 pt-2">
            {[
              { label: 'Web portal', icon: Laptop },
              { label: 'Support', icon: HelpCircle },
              { label: 'Find Location', icon: Compass },
              { label: 'View logs', icon: List },
              { label: 'Change password', icon: Edit }
            ].map((item) => {
              const Icon = item.icon;
              return (
                <button
                  key={item.label}
                  onClick={() => {
                    onClose();
                  }}
                  className="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-slate-700 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800/70 font-medium text-sm transition-colors"
                >
                  <Icon className="w-4 h-4 text-slate-400" />
                  <span>{item.label}</span>
                </button>
              );
            })}
          </div>

          {/* Interactive Theme Mode Switcher */}
          <div className="space-y-2 pt-2 border-t border-slate-200 dark:border-slate-800">
            <span className="text-[10px] font-bold tracking-widest text-slate-500 dark:text-slate-400 uppercase">Theme Mode</span>
            
            <div className="grid grid-cols-3 gap-1 p-1 bg-slate-100 dark:bg-slate-950 rounded-xl border border-slate-200 dark:border-slate-800">
              <button
                onClick={() => setDarkMode(false)}
                className={`flex items-center justify-center gap-1.5 py-2 rounded-lg text-xs font-semibold transition-all ${
                  darkMode === false
                    ? 'bg-white dark:bg-slate-800 text-orange-600 dark:text-orange-400 shadow-sm border border-slate-200 dark:border-slate-700'
                    : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200'
                }`}
              >
                <Sun className="w-3.5 h-3.5" />
                <span>Light</span>
              </button>

              <button
                onClick={() => setDarkMode(true)}
                className={`flex items-center justify-center gap-1.5 py-2 rounded-lg text-xs font-semibold transition-all ${
                  darkMode === true
                    ? 'bg-white dark:bg-slate-800 text-orange-600 dark:text-orange-400 shadow-sm border border-slate-200 dark:border-slate-700'
                    : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200'
                }`}
              >
                <Moon className="w-3.5 h-3.5" />
                <span>Dark</span>
              </button>

              <button
                onClick={() => setDarkMode(null)}
                className={`flex items-center justify-center gap-1.5 py-2 rounded-lg text-xs font-semibold transition-all ${
                  darkMode === null
                    ? 'bg-white dark:bg-slate-800 text-orange-600 dark:text-orange-400 shadow-sm border border-slate-200 dark:border-slate-700'
                    : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200'
                }`}
              >
                <Settings className="w-3.5 h-3.5" />
                <span>System</span>
              </button>
            </div>
          </div>
        </div>

        {/* Footer & Logout */}
        <div className="p-4 border-t border-slate-200 dark:border-slate-800 space-y-3 bg-slate-50/90 dark:bg-slate-900/90">
          <button
            onClick={() => {
              onClose();
              onLogout();
            }}
            className="w-full flex items-center justify-center gap-2 py-2.5 px-4 rounded-xl bg-red-500/10 hover:bg-red-500/20 text-red-600 dark:text-red-400 border border-red-500/20 text-sm font-bold transition-colors"
          >
            <LogOut className="w-4 h-4" />
            <span>Log out</span>
          </button>

          <div className="flex justify-between items-center text-[10px] text-slate-400 dark:text-slate-500 pt-1 font-mono">
            <span>Valid8-mobile</span>
            <span>App Ver: 3.21.0.255</span>
          </div>
        </div>
      </div>
    </div>
  );
};
