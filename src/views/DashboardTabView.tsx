import React from 'react';
import { Issue, BottomNavTab, InstructionStatusTab } from '../types';
import {
  CheckSquare,
  AlertTriangle,
  FileEdit,
  Clock,
  ChevronRight,
  ClipboardList,
  FileText,
  User,
  Tag,
  Calendar,
  Building
} from 'lucide-react';

interface DashboardTabViewProps {
  userName: string;
  issues: Issue[];
  selectedProject: string;
  onSelectProject: (proj: string) => void;
  onNavigateTab: (tab: BottomNavTab) => void;
  onSetInstructionTab: (tab: InstructionStatusTab) => void;
  onSelectIssue: (issue: Issue) => void;
  projects?: string[];
}

const projectInitials = (name: string) =>
  name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((w) => w[0])
    .join('')
    .toUpperCase();

export const DashboardTabView: React.FC<DashboardTabViewProps> = ({
  userName,
  issues,
  selectedProject,
  onSelectProject,
  onNavigateTab,
  onSetInstructionTab,
  onSelectIssue,
  projects: projectNames = ['Training Project', 'ANKUR', 'Sunlight Towers', 'North Avenue'],
}) => {
  const todoCount = issues.filter((i) => i.status === 'To Do').length;
  const raisedCount = issues.filter((i) => i.status === 'Raised').length;
  const draftCount = issues.filter((i) => i.status === 'Draft').length;

  const projects = projectNames.map((fullName) => ({
    initials: projectInitials(fullName),
    fullName,
    timezone: 'IST (+05:30)'
  }));

  const displayName = userName.includes('@')
    ? userName.split('@')[0].replace('.', ' ')
    : userName || 'Saharsh Sathyanarayanan';

  return (
    <div className="space-y-6 pb-20">
      {/* Welcome Greeting Banner */}
      <div className="rounded-3xl bg-gradient-to-r from-orange-600 via-amber-600 to-orange-500 p-6 text-white shadow-xl shadow-orange-500/10">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="text-xs font-bold uppercase tracking-widest text-amber-200">
              Valid8 Quality & Safety
            </span>
            <h2 className="font-heading font-extrabold text-2xl sm:text-3xl capitalize mt-1">
              Welcome back, {displayName}
            </h2>
            <p className="text-xs text-amber-100/90 mt-1">
              Active Project: <span className="font-bold underline">{selectedProject}</span>
            </p>
          </div>

          <div className="flex items-center gap-2 bg-black/20 backdrop-blur-xs px-4 py-2 rounded-2xl border border-white/10 self-start sm:self-auto text-xs font-medium">
            <Clock className="w-4 h-4 text-amber-300" />
            <span>{new Date().toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' })}</span>
          </div>
        </div>
      </div>

      {/* Overview Status Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        {/* To Do Card */}
        <div
          onClick={() => {
            onNavigateTab(BottomNavTab.TODO);
          }}
          className="rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 p-4 transition-all hover:scale-[1.01] cursor-pointer shadow-lg group"
        >
          <div className="flex items-center justify-between pb-3 border-b border-slate-800">
            <div className="flex items-center gap-2 text-slate-300 font-semibold text-xs">
              <CheckSquare className="w-4 h-4 text-blue-400" />
              <span>To Do</span>
            </div>
            <span className="text-xs text-slate-500 group-hover:text-slate-300">View tasks</span>
          </div>
          <div className="flex items-center justify-between pt-3">
            <span className="font-heading font-extrabold text-3xl text-white">{todoCount || 12}</span>
            <ChevronRight className="w-5 h-5 text-slate-600 group-hover:text-orange-400 transition-colors" />
          </div>
        </div>

        {/* Raised Card */}
        <div
          onClick={() => {
            onNavigateTab(BottomNavTab.INSTRUCTION);
            onSetInstructionTab(InstructionStatusTab.RAISED);
          }}
          className="rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 p-4 transition-all hover:scale-[1.01] cursor-pointer shadow-lg group"
        >
          <div className="flex items-center justify-between pb-3 border-b border-slate-800">
            <div className="flex items-center gap-2 text-slate-300 font-semibold text-xs">
              <AlertTriangle className="w-4 h-4 text-orange-400" />
              <span>Raised</span>
            </div>
            <span className="text-xs text-slate-500 group-hover:text-slate-300">View issues</span>
          </div>
          <div className="flex items-center justify-between pt-3">
            <span className="font-heading font-extrabold text-3xl text-white">{raisedCount || 5}</span>
            <ChevronRight className="w-5 h-5 text-slate-600 group-hover:text-orange-400 transition-colors" />
          </div>
        </div>

        {/* Draft Card */}
        <div
          onClick={() => {
            onNavigateTab(BottomNavTab.INSTRUCTION);
            onSetInstructionTab(InstructionStatusTab.DRAFT);
          }}
          className="rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 p-4 transition-all hover:scale-[1.01] cursor-pointer shadow-lg group"
        >
          <div className="flex items-center justify-between pb-3 border-b border-slate-800">
            <div className="flex items-center gap-2 text-slate-300 font-semibold text-xs">
              <FileEdit className="w-4 h-4 text-purple-400" />
              <span>Draft</span>
            </div>
            <span className="text-xs text-slate-500 group-hover:text-slate-300">View drafts</span>
          </div>
          <div className="flex items-center justify-between pt-3">
            <span className="font-heading font-extrabold text-3xl text-white">{draftCount || 3}</span>
            <ChevronRight className="w-5 h-5 text-slate-600 group-hover:text-orange-400 transition-colors" />
          </div>
        </div>
      </div>

      {/* Projects Grid Section */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <h3 className="font-heading font-bold text-lg text-white">Select Project</h3>
          <span className="text-xs text-slate-400">{projects.length} Active Sites</span>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {projects.map((proj) => {
            const isSelected = selectedProject === proj.fullName;
            return (
              <div
                key={proj.fullName}
                onClick={() => onSelectProject(proj.fullName)}
                className={`rounded-2xl bg-slate-900 border transition-all cursor-pointer shadow-lg overflow-hidden ${
                  isSelected ? 'border-orange-500 shadow-orange-500/10' : 'border-slate-800 hover:border-slate-700'
                }`}
              >
                <div className="p-4 space-y-2">
                  <div className="flex items-center justify-between">
                    <span className="font-heading font-black text-xl text-orange-400">{proj.initials}</span>
                    <Building className="w-4 h-4 text-slate-600" />
                  </div>
                  <h4 className="font-bold text-sm text-slate-100 truncate">{proj.fullName}</h4>
                  <p className="text-[11px] text-slate-500 flex items-center gap-1">
                    <Clock className="w-3 h-3" /> {proj.timezone}
                  </p>
                </div>

                {/* Bottom Action buttons */}
                <div className="grid grid-cols-2 border-t border-slate-800 bg-slate-950/50">
                  <button
                    type="button"
                    onClick={(e) => {
                      e.stopPropagation();
                      onSelectProject(proj.fullName);
                      onNavigateTab(BottomNavTab.INSPECTION);
                    }}
                    className="py-2.5 flex items-center justify-center gap-1 text-slate-400 hover:text-orange-400 text-xs font-semibold hover:bg-slate-800/50 transition-colors"
                  >
                    <ClipboardList className="w-3.5 h-3.5" />
                    <span>Checklist</span>
                  </button>

                  <button
                    type="button"
                    onClick={(e) => {
                      e.stopPropagation();
                      onSelectProject(proj.fullName);
                      onNavigateTab(BottomNavTab.INSTRUCTION);
                    }}
                    className="py-2.5 flex items-center justify-center gap-1 text-slate-400 hover:text-orange-400 text-xs font-semibold border-l border-slate-800 hover:bg-slate-800/50 transition-colors"
                  >
                    <FileText className="w-3.5 h-3.5" />
                    <span>Issues</span>
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Recent Quality & Safety Issues Feed */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <h3 className="font-heading font-bold text-lg text-white">Recent Quality & Safety Issues</h3>
          <button
            onClick={() => onNavigateTab(BottomNavTab.INSTRUCTION)}
            className="text-xs font-semibold text-orange-400 hover:text-orange-300"
          >
            View all
          </button>
        </div>

        <div className="space-y-3">
          {issues.map((issue) => (
            <div
              key={issue.id}
              onClick={() => onSelectIssue(issue)}
              className="rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 p-4 transition-all hover:scale-[1.005] cursor-pointer shadow-lg space-y-3"
            >
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="font-mono text-xs font-bold text-slate-400 bg-slate-950 px-2.5 py-1 rounded-lg border border-slate-800">
                  {issue.locationPath}
                </span>

                <div className="flex items-center gap-2">
                  <span
                    className={`text-[10px] font-extrabold uppercase px-2.5 py-1 rounded-md tracking-wider ${
                      issue.category === 'Safety'
                        ? 'bg-red-500/10 text-red-400 border border-red-500/30'
                        : issue.category === 'Quality'
                        ? 'bg-blue-500/10 text-blue-400 border border-blue-500/30'
                        : 'bg-emerald-500/10 text-emerald-400 border border-emerald-500/30'
                    }`}
                  >
                    {issue.category}
                  </span>

                  <span
                    className={`text-[10px] font-extrabold uppercase px-2.5 py-1 rounded-md tracking-wider ${
                      issue.status === 'Raised'
                        ? 'bg-orange-500/10 text-orange-400 border border-orange-500/30'
                        : issue.status === 'To Do'
                        ? 'bg-blue-500/10 text-blue-400 border border-blue-500/30'
                        : 'bg-purple-500/10 text-purple-400 border border-purple-500/30'
                    }`}
                  >
                    {issue.status}
                  </span>
                </div>
              </div>

              <p className="text-sm font-semibold text-slate-200 line-clamp-2">{issue.description}</p>

              <div className="flex flex-wrap items-center justify-between gap-3 text-xs text-slate-400 pt-1 border-t border-slate-800/80">
                <div className="flex items-center gap-4">
                  <span className="flex items-center gap-1">
                    <User className="w-3.5 h-3.5 text-slate-500" /> {issue.assignee || 'Unassigned'}
                  </span>
                  <span className="flex items-center gap-1">
                    <Calendar className="w-3.5 h-3.5 text-slate-500" /> {issue.deadline}
                  </span>
                </div>

                {issue.imageUri && (
                  <span className="text-[11px] text-orange-400 font-semibold flex items-center gap-1">
                    📷 Photo attached
                  </span>
                )}
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};
