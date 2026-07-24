import React, { useState } from 'react';
import { Issue, InstructionStatusTab, Contact, IssueCreationState } from '../types';
import {
  FileText,
  Plus,
  Search,
  Filter,
  CheckCircle2,
  Calendar,
  User,
  MapPin,
  Tag,
  Camera,
  Trash2,
  ArrowLeft,
  ChevronRight,
  FolderTree,
  AlertCircle
} from 'lucide-react';
import { LOCATION_HIERARCHY } from '../data/mockData';

interface InstructionTabViewProps {
  issues: Issue[];
  currentInstructionTab: InstructionStatusTab;
  onUpdateInstructionTab: (tab: InstructionStatusTab) => void;
  contacts: Contact[];
  onSaveIssue: (asDraft: boolean, newState: IssueCreationState) => void;
  onDeleteIssue: (issue: Issue) => void;
  selectedProject: string;
  userName: string;
}

export const InstructionTabView: React.FC<InstructionTabViewProps> = ({
  issues,
  currentInstructionTab,
  onUpdateInstructionTab,
  contacts,
  onSaveIssue,
  onDeleteIssue,
  selectedProject,
  userName,
}) => {
  const [filterCategory, setFilterCategory] = useState<string>('All');
  const [searchQuery, setSearchQuery] = useState('');
  const [isCreating, setIsCreating] = useState(false);
  const [createStep, setCreateStep] = useState<1 | 2 | 3 | 4>(1);

  // Issue creation wizard form state
  const [locPath, setLocPath] = useState<string[]>(['TP', 'Wing - NA', 'F1', 'Flat 101']);
  const [category, setCategory] = useState<string>('Quality');
  const [description, setDescription] = useState('');
  const [deadline, setDeadline] = useState('Sun, 12 July 10:11 AM');
  const [assignee, setAssignee] = useState(contacts[0]?.name || 'Amit Sharma');
  const [imageUris, setImageUris] = useState<string[]>([
    'https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=500&auto=format&fit=crop'
  ]);

  const statusFilterText =
    currentInstructionTab === InstructionStatusTab.RAISED
      ? 'Raised'
      : currentInstructionTab === InstructionStatusTab.TO_DO
      ? 'To Do'
      : 'Draft';

  const filteredIssues = issues.filter((issue) => {
    if (issue.status !== statusFilterText) return false;
    if (filterCategory !== 'All' && issue.category !== filterCategory) return false;
    if (
      searchQuery &&
      !issue.description.toLowerCase().includes(searchQuery.toLowerCase()) &&
      !issue.locationPath.toLowerCase().includes(searchQuery.toLowerCase())
    ) {
      return false;
    }
    return true;
  });

  const handleFinishCreate = (asDraft: boolean) => {
    const newState: IssueCreationState = {
      locationPath: locPath,
      category,
      description: description || 'No detailed description provided.',
      deadline,
      assignee,
      assigneeCompany: 'Pranav Constructions',
      assigneePhone: '+919664734717',
      reporter: userName || 'Saharsh Sathyanarayanan',
      imageUri: imageUris[0] || null,
      imageUris
    };

    onSaveIssue(asDraft, newState);
    setIsCreating(false);
    setCreateStep(1);
    setDescription('');
  };

  return (
    <div className="space-y-6 pb-20">
      {/* Top Title & Add New Issue Button */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h2 className="font-heading font-extrabold text-2xl text-white flex items-center gap-2">
            <FileText className="w-6 h-6 text-orange-500" /> Quality & Safety Instructions / Issues
          </h2>
          <p className="text-xs text-slate-400 mt-0.5">Report, track, and resolve site non-conformances</p>
        </div>

        <button
          onClick={() => setIsCreating(!isCreating)}
          className="py-2.5 px-4 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs shadow-lg flex items-center justify-center gap-2 transition-all"
        >
          <Plus className="w-4 h-4" />
          <span>{isCreating ? 'Close Form' : 'Raise New Issue'}</span>
        </button>
      </div>

      {/* Multi-Step New Issue Creation Wizard */}
      {isCreating && (
        <div className="p-6 rounded-3xl bg-slate-900 border border-orange-500/40 space-y-5 shadow-2xl">
          <div className="flex items-center justify-between pb-3 border-b border-slate-800">
            <h3 className="font-heading font-bold text-base text-white">
              Raise Issue - Step {createStep} of 4
            </h3>
            <div className="flex gap-1.5">
              {[1, 2, 3, 4].map((step) => (
                <div
                  key={step}
                  className={`w-6 h-2 rounded-full transition-all ${
                    createStep >= step ? 'bg-orange-500' : 'bg-slate-800'
                  }`}
                />
              ))}
            </div>
          </div>

          {/* STEP 1: Location Hierarchy */}
          {createStep === 1 && (
            <div className="space-y-4">
              <label className="text-xs font-bold text-slate-300 flex items-center gap-1.5">
                <MapPin className="w-4 h-4 text-orange-400" /> Select Site Location Hierarchy
              </label>

              <div className="p-3 bg-slate-950 rounded-2xl border border-slate-800 flex items-center gap-2 font-mono text-xs text-orange-400 font-bold">
                <span>{locPath.join(' / ')}</span>
              </div>

              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                {['Living Room', 'Bedroom 1', 'Kitchen', 'Bathroom', 'Lobby Area', 'Balcony'].map((node) => (
                  <button
                    key={node}
                    type="button"
                    onClick={() => setLocPath([...locPath.slice(0, 3), node])}
                    className={`p-3 rounded-xl text-xs font-bold border transition-all text-left ${
                      locPath.includes(node)
                        ? 'bg-orange-500/20 text-orange-300 border-orange-500/50'
                        : 'bg-slate-950 text-slate-400 border-slate-800 hover:text-slate-200'
                    }`}
                  >
                    {node}
                  </button>
                ))}
              </div>

              <button
                onClick={() => setCreateStep(2)}
                className="w-full py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs"
              >
                Next: Issue Details & Category →
              </button>
            </div>
          )}

          {/* STEP 2: Category, Description & Photos */}
          {createStep === 2 && (
            <div className="space-y-4">
              <div className="space-y-1">
                <label className="text-xs font-bold text-slate-300">Category</label>
                <div className="grid grid-cols-4 gap-2">
                  {['Quality', 'Safety', 'Material', 'Other'].map((cat) => (
                    <button
                      key={cat}
                      type="button"
                      onClick={() => setCategory(cat)}
                      className={`py-2 rounded-xl text-xs font-bold transition-all ${
                        category === cat
                          ? 'bg-orange-500 text-white shadow-md'
                          : 'bg-slate-950 text-slate-400 border border-slate-800'
                      }`}
                    >
                      {cat}
                    </button>
                  ))}
                </div>
              </div>

              <div className="space-y-1">
                <label className="text-xs font-bold text-slate-300">Description</label>
                <textarea
                  rows={3}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Describe the issue in detail..."
                  className="w-full bg-slate-950 border border-slate-800 rounded-xl p-3 text-xs text-slate-200 placeholder-slate-500"
                />
              </div>

              <div className="space-y-1">
                <label className="text-xs font-bold text-slate-300">Photo Attachments</label>
                <div className="flex gap-2">
                  {imageUris.map((img, i) => (
                    <img key={i} src={img} alt="Attachment" className="w-16 h-16 rounded-xl object-cover border border-slate-700" />
                  ))}
                  <button
                    type="button"
                    onClick={() => setImageUris([...imageUris, 'https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=500&auto=format&fit=crop'])}
                    className="w-16 h-16 rounded-xl bg-slate-950 border border-dashed border-slate-700 flex flex-col items-center justify-center text-slate-400 hover:text-orange-400 text-[10px]"
                  >
                    <Camera className="w-4 h-4 mb-1" /> Add
                  </button>
                </div>
              </div>

              <div className="flex gap-2">
                <button
                  onClick={() => setCreateStep(1)}
                  className="w-1/3 py-3 rounded-xl bg-slate-800 text-slate-300 font-bold text-xs"
                >
                  ← Back
                </button>
                <button
                  onClick={() => setCreateStep(3)}
                  className="flex-1 py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs"
                >
                  Next: Assign & Deadline →
                </button>
              </div>
            </div>
          )}

          {/* STEP 3: Assign Contacts & Deadline */}
          {createStep === 3 && (
            <div className="space-y-4">
              <div className="space-y-1">
                <label className="text-xs font-bold text-slate-300">Assignee</label>
                <select
                  value={assignee}
                  onChange={(e) => setAssignee(e.target.value)}
                  className="w-full bg-slate-950 border border-slate-800 rounded-xl p-3 text-xs text-slate-200 font-bold"
                >
                  {contacts.map((c) => (
                    <option key={c.id} value={c.name}>{c.name} ({c.company})</option>
                  ))}
                </select>
              </div>

              <div className="space-y-1">
                <label className="text-xs font-bold text-slate-300">Target Deadline</label>
                <input
                  type="text"
                  value={deadline}
                  onChange={(e) => setDeadline(e.target.value)}
                  className="w-full bg-slate-950 border border-slate-800 rounded-xl p-3 text-xs text-slate-200 font-bold"
                />
              </div>

              <div className="flex gap-2">
                <button
                  onClick={() => setCreateStep(2)}
                  className="w-1/3 py-3 rounded-xl bg-slate-800 text-slate-300 font-bold text-xs"
                >
                  ← Back
                </button>
                <button
                  onClick={() => setCreateStep(4)}
                  className="flex-1 py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs"
                >
                  Next: Final Review →
                </button>
              </div>
            </div>
          )}

          {/* STEP 4: Review & Submit */}
          {createStep === 4 && (
            <div className="space-y-4">
              <div className="p-4 rounded-2xl bg-slate-950 border border-slate-800 space-y-2 text-xs">
                <p><strong>Location:</strong> {locPath.join(' / ')}</p>
                <p><strong>Category:</strong> {category}</p>
                <p><strong>Assignee:</strong> {assignee}</p>
                <p><strong>Deadline:</strong> {deadline}</p>
                <p><strong>Description:</strong> {description || 'N/A'}</p>
              </div>

              <div className="flex gap-2">
                <button
                  onClick={() => handleFinishCreate(true)}
                  className="flex-1 py-3 rounded-xl bg-purple-600 hover:bg-purple-500 text-white font-bold text-xs"
                >
                  Save as Draft
                </button>
                <button
                  onClick={() => handleFinishCreate(false)}
                  className="flex-1 py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs"
                >
                  Submit as Raised
                </button>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Sub-Tab Filters: Raised, To Do, Draft */}
      <div className="flex gap-2 p-1 bg-slate-900 rounded-2xl border border-slate-800">
        {[
          { tab: InstructionStatusTab.RAISED, label: 'Raised' },
          { tab: InstructionStatusTab.TO_DO, label: 'To Do' },
          { tab: InstructionStatusTab.DRAFT, label: 'Draft' }
        ].map((item) => (
          <button
            key={item.label}
            onClick={() => onUpdateInstructionTab(item.tab)}
            className={`flex-1 py-2.5 rounded-xl text-xs font-bold transition-all ${
              currentInstructionTab === item.tab
                ? 'bg-slate-800 text-orange-400 shadow-md border border-slate-700'
                : 'text-slate-400 hover:text-slate-200'
            }`}
          >
            {item.label}
          </button>
        ))}
      </div>

      {/* Category Pills & Search Bar */}
      <div className="flex flex-col sm:flex-row gap-3 items-center justify-between">
        <div className="flex gap-1.5 overflow-x-auto w-full sm:w-auto pb-1">
          {['All', 'Quality', 'Safety', 'Material', 'Other'].map((cat) => (
            <button
              key={cat}
              onClick={() => setFilterCategory(cat)}
              className={`px-3 py-1.5 rounded-xl text-xs font-semibold whitespace-nowrap transition-all ${
                filterCategory === cat
                  ? 'bg-orange-500 text-white shadow-md'
                  : 'bg-slate-900 text-slate-400 hover:bg-slate-800 border border-slate-800'
              }`}
            >
              {cat}
            </button>
          ))}
        </div>

        <div className="relative w-full sm:w-64">
          <input
            type="text"
            placeholder="Filter issues..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full bg-slate-900 border border-slate-800 rounded-xl pl-9 pr-3 py-2 text-xs text-slate-200 placeholder-slate-500"
          />
          <Search className="w-3.5 h-3.5 text-slate-500 absolute left-3 top-2.5 pointer-events-none" />
        </div>
      </div>

      {/* Issues List Feed */}
      <div className="space-y-3">
        {filteredIssues.length === 0 ? (
          <div className="p-8 text-center bg-slate-900/50 rounded-2xl border border-slate-800 text-slate-500 text-xs">
            No {statusFilterText} issues found matching your filters.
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

                <div className="flex items-center gap-2">
                  <span className="text-[10px] font-extrabold uppercase px-2.5 py-0.5 rounded bg-blue-500/10 text-blue-400 border border-blue-500/30">
                    {issue.category}
                  </span>
                  <button
                    onClick={() => onDeleteIssue(issue)}
                    className="p-1 rounded text-slate-500 hover:text-red-400 hover:bg-slate-800 transition-colors"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                </div>
              </div>

              <p className="text-xs font-semibold text-slate-200 leading-relaxed">{issue.description}</p>

              <div className="flex flex-wrap items-center justify-between gap-3 text-xs text-slate-400 pt-2 border-t border-slate-800">
                <div className="flex items-center gap-4">
                  <span>Assignee: <strong className="text-slate-200">{issue.assignee}</strong></span>
                  <span>Deadline: <strong className="text-slate-200">{issue.deadline}</strong></span>
                </div>

                {issue.imageUri && (
                  <span className="text-[11px] text-orange-400 font-semibold">📷 Attachment included</span>
                )}
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};
