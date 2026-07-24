import React, { useState } from 'react';
import { Issue, TodoStatusTab, Contact } from '../types';
import {
  CheckSquare,
  UserPlus,
  Phone,
  Building,
  CheckCircle2,
  Clock,
  Search,
  Users,
  Smartphone,
  Plus
} from 'lucide-react';

interface TodoTabViewProps {
  issues: Issue[];
  currentTodoTab: TodoStatusTab;
  onUpdateTodoTab: (tab: TodoStatusTab) => void;
  contacts: Contact[];
  onAddContact: (contact: Contact) => void;
  onUpdateIssueStatus: (issueId: number, newStatus: string) => void;
}

export const TodoTabView: React.FC<TodoTabViewProps> = ({
  issues,
  currentTodoTab,
  onUpdateTodoTab,
  contacts,
  onAddContact,
  onUpdateIssueStatus,
}) => {
  const [showAddContact, setShowAddContact] = useState(false);
  const [newName, setNewName] = useState('');
  const [newPhone, setNewPhone] = useState('');
  const [newCompany, setNewCompany] = useState('');
  const [activeView, setActiveView] = useState<'tasks' | 'contacts'>('tasks');

  const filteredIssues = issues.filter((i) => {
    if (currentTodoTab === TodoStatusTab.TO_BE_APPROVED) {
      return i.status === 'To Do' || i.status === 'Raised';
    } else {
      return i.status === 'Draft';
    }
  });

  const handleCreateContact = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newName.trim()) return;
    onAddContact({
      id: Date.now(),
      name: newName,
      phone: newPhone || '+91 98000 00000',
      company: newCompany || 'Valid8 Partner',
      isPhoneContact: false
    });
    setNewName('');
    setNewPhone('');
    setNewCompany('');
    setShowAddContact(false);
  };

  return (
    <div className="space-y-6 pb-20">
      {/* Header Bar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h2 className="font-heading font-extrabold text-2xl text-white flex items-center gap-2">
            <CheckSquare className="w-6 h-6 text-orange-500" /> Site Tasks & Contacts Manager
          </h2>
          <p className="text-xs text-slate-400 mt-0.5">Approval tasks, assignments and phone directory</p>
        </div>

        {/* View Switcher: Tasks vs Contacts */}
        <div className="flex gap-1.5 p-1 bg-slate-900 rounded-xl border border-slate-800 self-start sm:self-auto">
          <button
            onClick={() => setActiveView('tasks')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
              activeView === 'tasks' ? 'bg-orange-500 text-white shadow-md' : 'text-slate-400 hover:text-slate-200'
            }`}
          >
            Tasks ({filteredIssues.length})
          </button>
          <button
            onClick={() => setActiveView('contacts')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
              activeView === 'contacts' ? 'bg-orange-500 text-white shadow-md' : 'text-slate-400 hover:text-slate-200'
            }`}
          >
            Contacts Directory ({contacts.length})
          </button>
        </div>
      </div>

      {activeView === 'tasks' ? (
        <div className="space-y-4">
          {/* Status Sub-tabs */}
          <div className="flex gap-2 p-1 bg-slate-900 rounded-2xl border border-slate-800">
            {[
              { tab: TodoStatusTab.TO_BE_APPROVED, label: 'To Be Approved' },
              { tab: TodoStatusTab.DRAFT, label: 'Draft Tasks' }
            ].map((item) => (
              <button
                key={item.label}
                onClick={() => onUpdateTodoTab(item.tab)}
                className={`flex-1 py-2.5 rounded-xl text-xs font-bold transition-all ${
                  currentTodoTab === item.tab
                    ? 'bg-slate-800 text-orange-400 shadow-md border border-slate-700'
                    : 'text-slate-400 hover:text-slate-200'
                }`}
              >
                {item.label}
              </button>
            ))}
          </div>

          {/* Task list items */}
          <div className="space-y-3">
            {filteredIssues.length === 0 ? (
              <div className="p-8 text-center bg-slate-900/50 rounded-2xl border border-slate-800 text-slate-500 text-xs">
                No pending tasks found.
              </div>
            ) : (
              filteredIssues.map((issue) => (
                <div
                  key={issue.id}
                  className="p-5 rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 transition-all shadow-lg space-y-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-mono text-xs font-bold text-slate-200 bg-slate-950 px-3 py-1 rounded-lg border border-slate-800">
                      {issue.locationPath}
                    </span>

                    <span className="text-[10px] font-extrabold uppercase px-2.5 py-0.5 rounded bg-amber-500/10 text-amber-400 border border-amber-500/30">
                      {issue.status}
                    </span>
                  </div>

                  <p className="text-xs font-semibold text-slate-200">{issue.description}</p>

                  <div className="flex flex-wrap items-center justify-between gap-3 text-xs text-slate-400 pt-2 border-t border-slate-800">
                    <div className="flex items-center gap-4">
                      <span>Assignee: <strong className="text-slate-200">{issue.assignee}</strong></span>
                      <span>Target: <strong className="text-slate-200">{issue.deadline}</strong></span>
                    </div>

                    <button
                      type="button"
                      onClick={() => onUpdateIssueStatus(issue.id, 'Approved')}
                      className="px-3 py-1.5 bg-emerald-500/20 hover:bg-emerald-500/30 text-emerald-400 border border-emerald-500/30 rounded-xl font-bold text-xs flex items-center gap-1 transition-colors"
                    >
                      <CheckCircle2 className="w-3.5 h-3.5" /> Approve Task
                    </button>
                  </div>
                </div>
              ))
            )}
          </div>
        </div>
      ) : (
        /* Contacts Directory View */
        <div className="space-y-4">
          <div className="flex items-center justify-between">
            <h3 className="font-heading font-bold text-base text-white flex items-center gap-2">
              <Users className="w-4 h-4 text-orange-400" /> Site Personnel Contacts
            </h3>

            <button
              onClick={() => setShowAddContact(!showAddContact)}
              className="py-2 px-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs flex items-center gap-1.5 shadow-md"
            >
              <Plus className="w-3.5 h-3.5" /> Add Contact
            </button>
          </div>

          {/* Add Contact Modal/Form */}
          {showAddContact && (
            <form onSubmit={handleCreateContact} className="p-4 rounded-2xl bg-slate-900 border border-orange-500/30 space-y-3">
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <input
                  type="text"
                  placeholder="Full Name"
                  value={newName}
                  onChange={(e) => setNewName(e.target.value)}
                  className="bg-slate-950 border border-slate-800 rounded-xl px-3 py-2 text-xs text-slate-200"
                  required
                />
                <input
                  type="text"
                  placeholder="Phone Number"
                  value={newPhone}
                  onChange={(e) => setNewPhone(e.target.value)}
                  className="bg-slate-950 border border-slate-800 rounded-xl px-3 py-2 text-xs text-slate-200"
                />
                <input
                  type="text"
                  placeholder="Company"
                  value={newCompany}
                  onChange={(e) => setNewCompany(e.target.value)}
                  className="bg-slate-950 border border-slate-800 rounded-xl px-3 py-2 text-xs text-slate-200"
                />
              </div>
              <button
                type="submit"
                className="w-full py-2.5 rounded-xl bg-orange-500 text-white font-bold text-xs"
              >
                Save New Contact
              </button>
            </form>
          )}

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
            {contacts.map((c) => (
              <div
                key={c.id}
                className="p-4 rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 transition-all shadow-md space-y-2"
              >
                <div className="flex items-center justify-between">
                  <span className="font-heading font-bold text-sm text-white">{c.name}</span>
                  {c.isPhoneContact && (
                    <span className="text-[9px] font-bold text-blue-400 bg-blue-500/10 px-1.5 py-0.5 rounded border border-blue-500/20">
                      Phone Sync
                    </span>
                  )}
                </div>
                <p className="text-xs text-slate-400 flex items-center gap-1.5">
                  <Phone className="w-3.5 h-3.5 text-orange-400" /> {c.phone}
                </p>
                <p className="text-xs text-slate-400 flex items-center gap-1.5">
                  <Building className="w-3.5 h-3.5 text-slate-500" /> {c.company}
                </p>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};
