import React, { useState } from 'react';
import { EqcItem, ActiveQuestion } from '../types';
import {
  ClipboardCheck,
  Plus,
  CheckCircle2,
  XCircle,
  SkipForward,
  Camera,
  Users,
  FileCheck,
  ArrowLeft,
  Building2,
  ListFilter,
  Check,
  Sparkles,
  MapPin,
  FileSpreadsheet
} from 'lucide-react';

interface InspectionTabViewProps {
  eqcList: EqcItem[];
  checklists: string[];
  selectedProject: string;
  onCompleteQc: (newItem: EqcItem) => void;
}

export const InspectionTabView: React.FC<InspectionTabViewProps> = ({
  eqcList,
  checklists,
  selectedProject,
  onCompleteQc,
}) => {
  const [activeTab, setActiveTab] = useState<'Available' | 'Paused' | 'Approval'>('Available');
  const [isAdding, setIsAdding] = useState(false);

  // EQC Creation Form State
  const [formProject, setFormProject] = useState(selectedProject || 'Training Project');
  const [formChecklist, setFormChecklist] = useState(checklists[0] || 'Execution - Internal Plaster');
  const [formLocation, setFormLocation] = useState('Wing - NA / F1 / F1 - Lobby Area / Lobby');

  // Active Questions Inspection Screen State
  const [isInspecting, setIsInspecting] = useState(false);
  const [questions, setQuestions] = useState<ActiveQuestion[]>([]);
  const [witnesses, setWitnesses] = useState<string[]>(['Pankti Mehta']);
  const [selectedTeam, setSelectedTeam] = useState('Test Agency');
  const [drawingsCount, setDrawingsCount] = useState(1);
  const [photosCount, setPhotosCount] = useState(0);
  const [showSuccess, setShowSuccess] = useState(false);

  const availableWitnesses = ['Pankti Mehta', 'Saharsh Sathyanarayanan', 'Site Quality Auditor'];
  const teams = ['Test Agency', 'BuildQC Solutions', 'Valid8 Internal Audit Team'];

  // Start Inspection Questionnaire Handler
  const handleStartInspection = () => {
    if (!formLocation.trim()) return;

    let qList: string[] = [];
    if (formChecklist.toLowerCase().includes('column')) {
      qList = [
        'Is Column Centreline proper?',
        'Distances between column/columns are proper?',
        'Column Sizes are proper?',
        'Is column reinforcement matching structural drawings?',
        'Is provision kept for Electrical Box/points on columns?'
      ];
    } else if (formChecklist.toLowerCase().includes('plumbing')) {
      qList = [
        'Are plumbing pipes aligned and slope verified?',
        'Is hydrostatic water pressure testing conducted?',
        'Are all fittings double-checked for leaks?',
        'Are drain outlets capped and protected?'
      ];
    } else {
      qList = [
        'Is plaster thickness verified as per spec?',
        'Are surface corners plumb and smooth?',
        'Are crack isolation joint meshes installed?',
        'Is curing cycle logged as per standard?'
      ];
    }

    setQuestions(qList.map((text, idx) => ({
      id: idx + 1,
      text,
      answer: '',
      remark: '',
      photosCount: 0
    })));

    setIsInspecting(true);
  };

  const handleUpdateAnswer = (id: number, answer: '' | 'Yes' | 'No' | 'Skip') => {
    setQuestions(questions.map((q) => (q.id === id ? { ...q, answer } : q)));
  };

  const handleUpdateRemark = (id: number, remark: string) => {
    setQuestions(questions.map((q) => (q.id === id ? { ...q, remark } : q)));
  };

  const handleAddQuestionPhoto = (id: number) => {
    setQuestions(questions.map((q) => (q.id === id ? { ...q, photosCount: q.photosCount + 1 } : q)));
  };

  const handleFinishInspection = () => {
    const newItem: EqcItem = {
      id: Date.now().toString(),
      title: `${formProject === 'Training Project' ? 'TP' : 'ANKUR'} / ${formLocation}`,
      checklistName: formChecklist,
      inspectStage: 'Single Stage (1/1)',
      inspector: 'Saharsh Sathyanarayanan',
      dateTime: new Date().toLocaleString(),
      status: 'Available',
      project: formProject
    };

    onCompleteQc(newItem);
    setShowSuccess(true);
  };

  const filteredList = eqcList.filter((item) => {
    if (activeTab === 'Approval') return item.status === 'Approval';
    if (activeTab === 'Paused') return item.status === 'Paused';
    return item.status === 'Available';
  });

  if (showSuccess) {
    return (
      <div className="min-h-[70vh] flex flex-col items-center justify-center p-6 text-center space-y-6">
        <div className="w-20 h-20 rounded-full bg-emerald-500/10 border-2 border-emerald-500/40 text-emerald-400 flex items-center justify-center animate-bounce shadow-xl shadow-emerald-500/20">
          <CheckCircle2 className="w-10 h-10" />
        </div>
        <div>
          <h2 className="font-heading font-extrabold text-2xl text-white">Inspection Submitted!</h2>
          <p className="text-xs text-slate-400 mt-1 max-w-sm">
            Quality control checklist has been saved to local database and synced to PostgreSQL 'cisodashboard'.
          </p>
        </div>
        <button
          onClick={() => {
            setShowSuccess(false);
            setIsInspecting(false);
            setIsAdding(false);
          }}
          className="px-6 py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-sm shadow-lg transition-all"
        >
          Return to Inspections List
        </button>
      </div>
    );
  }

  // Questionnaire Screen View
  if (isInspecting) {
    return (
      <div className="space-y-6 pb-20 max-w-3xl mx-auto">
        {/* Header Bar */}
        <div className="flex items-center justify-between bg-slate-900 p-4 rounded-2xl border border-slate-800">
          <button
            onClick={() => setIsInspecting(false)}
            className="flex items-center gap-1.5 text-xs font-bold text-slate-400 hover:text-white"
          >
            <ArrowLeft className="w-4 h-4" /> Back
          </button>
          <span className="font-heading font-bold text-sm text-white truncate max-w-xs">{formChecklist}</span>
          <span className="text-[10px] font-bold text-emerald-400 bg-emerald-500/10 px-2 py-0.5 rounded border border-emerald-500/20">
            Stage 1/1
          </span>
        </div>

        {/* Info Overview Card */}
        <div className="p-4 rounded-2xl bg-slate-900 border border-slate-800 space-y-2 text-xs">
          <div className="flex items-center gap-2 text-slate-300 font-semibold">
            <MapPin className="w-4 h-4 text-orange-400" />
            <span className="font-mono text-slate-200">{formProject} / {formLocation}</span>
          </div>
          <div className="flex items-center gap-4 text-slate-400 pt-1 border-t border-slate-800">
            <span>Agency: <strong className="text-slate-200">{selectedTeam}</strong></span>
            <span>Witnesses: <strong className="text-slate-200">{witnesses.join(', ')}</strong></span>
          </div>
        </div>

        {/* Questions Checklist List */}
        <div className="space-y-4">
          <h3 className="font-heading font-bold text-base text-white flex items-center gap-2">
            <FileSpreadsheet className="w-4 h-4 text-orange-400" />
            Checklist Questions ({questions.length})
          </h3>

          {questions.map((q, idx) => (
            <div key={q.id} className="p-4 rounded-2xl bg-slate-900 border border-slate-800 space-y-3">
              <p className="text-xs font-bold text-slate-200 leading-relaxed">
                {idx + 1}. {q.text}
              </p>

              {/* Yes / No / Skip Answer Buttons */}
              <div className="grid grid-cols-3 gap-2">
                <button
                  type="button"
                  onClick={() => handleUpdateAnswer(q.id, 'Yes')}
                  className={`py-2 rounded-xl text-xs font-bold flex items-center justify-center gap-1 transition-all ${
                    q.answer === 'Yes'
                      ? 'bg-emerald-500 text-white shadow-md'
                      : 'bg-slate-950 text-slate-400 border border-slate-800 hover:text-emerald-400'
                  }`}
                >
                  <CheckCircle2 className="w-3.5 h-3.5" /> Yes
                </button>

                <button
                  type="button"
                  onClick={() => handleUpdateAnswer(q.id, 'No')}
                  className={`py-2 rounded-xl text-xs font-bold flex items-center justify-center gap-1 transition-all ${
                    q.answer === 'No'
                      ? 'bg-red-500 text-white shadow-md'
                      : 'bg-slate-950 text-slate-400 border border-slate-800 hover:text-red-400'
                  }`}
                >
                  <XCircle className="w-3.5 h-3.5" /> No
                </button>

                <button
                  type="button"
                  onClick={() => handleUpdateAnswer(q.id, 'Skip')}
                  className={`py-2 rounded-xl text-xs font-bold flex items-center justify-center gap-1 transition-all ${
                    q.answer === 'Skip'
                      ? 'bg-amber-500 text-white shadow-md'
                      : 'bg-slate-950 text-slate-400 border border-slate-800 hover:text-amber-400'
                  }`}
                >
                  <SkipForward className="w-3.5 h-3.5" /> Skip
                </button>
              </div>

              {/* Remarks & Photo attachment */}
              <div className="flex gap-2 pt-1">
                <input
                  type="text"
                  placeholder="Add remark or note..."
                  value={q.remark}
                  onChange={(e) => handleUpdateRemark(q.id, e.target.value)}
                  className="flex-1 bg-slate-950 border border-slate-800 rounded-xl px-3 py-1.5 text-xs text-slate-200 placeholder-slate-500"
                />
                <button
                  type="button"
                  onClick={() => handleAddQuestionPhoto(q.id)}
                  className="px-3 py-1.5 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-300 text-xs font-semibold flex items-center gap-1"
                >
                  <Camera className="w-3.5 h-3.5 text-orange-400" />
                  <span>{q.photosCount > 0 ? `${q.photosCount} Photo` : 'Photo'}</span>
                </button>
              </div>
            </div>
          ))}
        </div>

        {/* Witness Selection & Submit */}
        <div className="p-4 rounded-2xl bg-slate-900 border border-slate-800 space-y-3">
          <label className="text-xs font-bold text-slate-300 flex items-center gap-1.5">
            <Users className="w-4 h-4 text-orange-400" /> Select Witness Signatories
          </label>
          <div className="flex flex-wrap gap-2">
            {availableWitnesses.map((w) => {
              const selected = witnesses.includes(w);
              return (
                <button
                  key={w}
                  type="button"
                  onClick={() => {
                    if (selected) setWitnesses(witnesses.filter((x) => x !== w));
                    else setWitnesses([...witnesses, w]);
                  }}
                  className={`px-3 py-1.5 rounded-xl text-xs font-semibold flex items-center gap-1 transition-all ${
                    selected
                      ? 'bg-orange-500/20 text-orange-300 border border-orange-500/40'
                      : 'bg-slate-950 text-slate-400 border border-slate-800'
                  }`}
                >
                  {selected && <Check className="w-3 h-3" />}
                  <span>{w}</span>
                </button>
              );
            })}
          </div>
        </div>

        <button
          onClick={handleFinishInspection}
          className="w-full py-4 rounded-2xl bg-orange-500 hover:bg-orange-600 text-white font-heading font-bold text-base shadow-xl transition-all"
        >
          Submit Quality Inspection
        </button>
      </div>
    );
  }

  return (
    <div className="space-y-6 pb-20">
      {/* Top Header Title & Start New QC Button */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h2 className="font-heading font-extrabold text-2xl text-white flex items-center gap-2">
            <ClipboardCheck className="w-6 h-6 text-orange-500" /> Execution Quality Control (EQC)
          </h2>
          <p className="text-xs text-slate-400 mt-0.5">Manage quality inspections, checklists and audits</p>
        </div>

        <button
          onClick={() => setIsAdding(!isAdding)}
          className="py-2.5 px-4 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs shadow-lg flex items-center justify-center gap-2 transition-all"
        >
          <Plus className="w-4 h-4" />
          <span>{isAdding ? 'Close Form' : 'Start New QC Inspection'}</span>
        </button>
      </div>

      {/* Start New EQC Form Panel */}
      {isAdding && (
        <div className="p-5 rounded-3xl bg-slate-900 border border-orange-500/30 space-y-4 shadow-xl">
          <h3 className="font-heading font-bold text-base text-white flex items-center gap-2">
            <Sparkles className="w-4 h-4 text-orange-400" /> New Execution Quality Inspection
          </h3>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {/* Project Selection */}
            <div className="space-y-1">
              <label className="text-xs font-semibold text-slate-400">Project</label>
              <select
                value={formProject}
                onChange={(e) => setFormProject(e.target.value)}
                className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3.5 py-2.5 text-xs text-slate-200 font-semibold"
              >
                <option value="Training Project">Training Project</option>
                <option value="ANKUR">ANKUR Residential</option>
                <option value="Sunlight Towers">Sunlight Towers</option>
              </select>
            </div>

            {/* Checklist Selection */}
            <div className="space-y-1">
              <label className="text-xs font-semibold text-slate-400">QC Checklist Type</label>
              <select
                value={formChecklist}
                onChange={(e) => setFormChecklist(e.target.value)}
                className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3.5 py-2.5 text-xs text-slate-200 font-semibold"
              >
                {checklists.map((chk) => (
                  <option key={chk} value={chk}>{chk}</option>
                ))}
              </select>
            </div>
          </div>

          {/* Location Path Input */}
          <div className="space-y-1">
            <label className="text-xs font-semibold text-slate-400">Location Path</label>
            <input
              type="text"
              value={formLocation}
              onChange={(e) => setFormLocation(e.target.value)}
              placeholder="e.g. Wing - NA / F1 / F1 - Lobby Area / Lobby"
              className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3.5 py-2.5 text-xs text-slate-200 placeholder-slate-600 font-mono"
            />
          </div>

          <button
            onClick={handleStartInspection}
            className="w-full py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs shadow-lg transition-all"
          >
            Begin Inspection Questions
          </button>
        </div>
      )}

      {/* Filter Tabs */}
      <div className="flex gap-2 p-1 bg-slate-900 rounded-2xl border border-slate-800">
        {(['Available', 'Paused', 'Approval'] as const).map((tab) => (
          <button
            key={tab}
            onClick={() => setActiveTab(tab)}
            className={`flex-1 py-2 rounded-xl text-xs font-bold transition-all ${
              activeTab === tab
                ? 'bg-slate-800 text-orange-400 shadow-md border border-slate-700'
                : 'text-slate-400 hover:text-slate-200'
            }`}
          >
            {tab}
          </button>
        ))}
      </div>

      {/* Inspection List */}
      <div className="space-y-3">
        {filteredList.map((item) => (
          <div
            key={item.id}
            className="p-5 rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 transition-all shadow-lg space-y-3"
          >
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="font-mono text-xs font-bold text-slate-200 bg-slate-950 px-3 py-1 rounded-lg border border-slate-800">
                {item.title}
              </span>
              <span className="text-[10px] font-extrabold uppercase bg-orange-500/10 text-orange-400 border border-orange-500/30 px-2.5 py-0.5 rounded">
                {item.status}
              </span>
            </div>

            <div className="space-y-1">
              <h4 className="font-heading font-bold text-base text-white">{item.checklistName}</h4>
              <p className="text-xs text-slate-400">{item.inspectStage}</p>
            </div>

            <div className="flex flex-wrap items-center justify-between gap-3 text-xs text-slate-500 pt-2 border-t border-slate-800/80">
              <span>Inspector: <strong className="text-slate-300">{item.inspector}</strong></span>
              <span>{item.dateTime}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};
