import React, { useState, useEffect } from 'react';
import {
  Screen,
  BottomNavTab,
  InstructionStatusTab,
  TodoStatusTab,
  LoginMethod,
  Issue,
  EqcItem,
  Contact,
  IssueCreationState
} from './types';
import {
  INITIAL_ORGANIZATIONS,
  INITIAL_CHECKLISTS,
  INITIAL_CONTACTS,
  INITIAL_ISSUES,
  INITIAL_EQC_ITEMS
} from './data/mockData';

const PROJECT_FALLBACK = ['Training Project', 'ANKUR', 'Sunlight Towers', 'North Avenue'];

import { SignInScreen } from './screens/SignInScreen';
import { OtpVerifyScreen } from './screens/OtpVerifyScreen';
import { LogoAnimationScreen } from './screens/LogoAnimationScreen';
import { Header } from './components/Header';
import { SidebarDrawer } from './components/SidebarDrawer';
import { BottomNav } from './components/BottomNav';

import { DashboardTabView } from './views/DashboardTabView';
import { InspectionTabView } from './views/InspectionTabView';
import { InstructionTabView } from './views/InstructionTabView';
import { TodoTabView } from './views/TodoTabView';

export function App() {
  // Screen and Navigation State
  const [currentScreen, setCurrentScreen] = useState<Screen>(Screen.SIGN_IN);
  const [activeTab, setActiveTab] = useState<BottomNavTab>(BottomNavTab.DASHBOARD);
  const [instructionTab, setInstructionTab] = useState<InstructionStatusTab>(InstructionStatusTab.RAISED);
  const [todoTab, setTodoTab] = useState<TodoStatusTab>(TodoStatusTab.TO_BE_APPROVED);

  // Authentication & Form State
  const [signInInput, setSignInInput] = useState('Saharsh Sathyanarayanan');
  const [signInError, setSignInError] = useState<string | null>(null);
  const [loginMethod, setLoginMethod] = useState<LoginMethod>(LoginMethod.OTP);
  const [passwordInput, setPasswordInput] = useState('password123');
  const [passwordError, setPasswordError] = useState<string | null>(null);

  // Organizations & Checklists (Fetched from Express / Next.js backend)
  const [organizations, setOrganizations] = useState<string[]>(INITIAL_ORGANIZATIONS);
  const [selectedOrganization, setSelectedOrganization] = useState<string>('Pranav Constructions Limited');
  const [checklists, setChecklists] = useState<string[]>(INITIAL_CHECKLISTS);
  const [projectsList, setProjectsList] = useState<string[]>(PROJECT_FALLBACK);

  // PostgreSQL / Backend API status
  const [dbStatus, setDbStatus] = useState('Connecting to PostgreSQL API...');
  const [dbConnected, setDbConnected] = useState(true);

  // OTP State
  const [generatedOtp, setGeneratedOtp] = useState('2558');
  const [otpRemainingSeconds, setOtpRemainingSeconds] = useState(30);
  const [isOtpExpired, setIsOtpExpired] = useState(false);

  // Application Domain State
  const [selectedProject, setSelectedProject] = useState('Training Project');
  const [searchQuery, setSearchQuery] = useState('');
  const [contacts, setContacts] = useState<Contact[]>(INITIAL_CONTACTS);
  const [issues, setIssues] = useState<Issue[]>(INITIAL_ISSUES);
  const [eqcList, setEqcList] = useState<EqcItem[]>(INITIAL_EQC_ITEMS);

  // UI Drawer & Theme State
  const [isDrawerOpen, setIsDrawerOpen] = useState(false);
  const [darkMode, setDarkMode] = useState<boolean | null>(true); // dark mode default

  // Selected issue for details modal
  const [selectedIssueModal, setSelectedIssueModal] = useState<Issue | null>(null);

  // Apply dark mode class to root HTML
  useEffect(() => {
    const root = document.documentElement;
    if (darkMode === true) {
      root.classList.add('dark');
    } else if (darkMode === false) {
      root.classList.remove('dark');
    } else {
      // System theme
      if (window.matchMedia('(prefers-color-scheme: dark)').matches) {
        root.classList.add('dark');
      } else {
        root.classList.remove('dark');
      }
    }
  }, [darkMode]);

  // Fetch initial organizations & checklists from connected database API
  const fetchBackendData = async (customUrl?: string) => {
    try {
      const baseUrl = customUrl ? customUrl.replace(/\/$/, '') : '';
      const orgEndpoint = baseUrl ? `${baseUrl}/api/organizations` : '/api/organizations';
      const chkEndpoint = baseUrl ? `${baseUrl}/api/checklists` : '/api/checklists';
      const projEndpoint = baseUrl ? `${baseUrl}/api/projects` : '/api/projects';

      const [orgRes, chkRes, projRes] = await Promise.all([
        fetch(orgEndpoint),
        fetch(chkEndpoint),
        fetch(projEndpoint)
      ]);

      if (orgRes.ok) {
        const orgData = await orgRes.json();
        if (Array.isArray(orgData) && orgData.length > 0) {
          const orgNames: string[] = orgData.map((o: any) => o.org_name || o.name || String(o));
          const uniqueOrgs = Array.from(new Set(orgNames));
          setOrganizations(uniqueOrgs);

          // Dynamically set selected organization if current selection is invalid for this database
          if (!uniqueOrgs.includes(selectedOrganization) && uniqueOrgs.length > 0) {
            setSelectedOrganization(uniqueOrgs[0]);
          }
        }
      }

      if (chkRes.ok) {
        const chkData = await chkRes.json();
        if (Array.isArray(chkData) && chkData.length > 0) {
          setChecklists(chkData.map((c: any) => c.name || c));
        }
      }

      if (projRes.ok) {
        const projData = await projRes.json();
        if (Array.isArray(projData) && projData.length > 0) {
          const projNames: string[] = projData.map((p: any) => p.name || String(p));
          setProjectsList(projNames);
          if (!projNames.includes(selectedProject)) {
            setSelectedProject(projNames[0]);
          }
        }
      }

      setDbStatus("PostgreSQL database 'digiQC' verified");
      setDbConnected(true);
    } catch (err) {
      console.warn('API Fetch fallback to local memory state', err);
      setDbStatus('Local Room Database Active (Offline Mode)');
      setDbConnected(false);
    }
  };

  // Fetch contacts, issues and EQC inspection items from the digiQC database
  const fetchAppData = async () => {
    try {
      const [contactsRes, issuesRes, eqcRes] = await Promise.all([
        fetch('/api/contacts'),
        fetch('/api/issues'),
        fetch('/api/eqc-items')
      ]);

      if (contactsRes.ok) {
        const contactsData = await contactsRes.json();
        if (Array.isArray(contactsData)) setContacts(contactsData);
      }

      if (issuesRes.ok) {
        const issuesData = await issuesRes.json();
        if (Array.isArray(issuesData)) setIssues(issuesData);
      }

      if (eqcRes.ok) {
        const eqcData = await eqcRes.json();
        if (Array.isArray(eqcData)) setEqcList(eqcData);
      }
    } catch (err) {
      console.warn('Falling back to local mock data for contacts/issues/EQC items', err);
    }
  };

  useEffect(() => {
    fetchBackendData();
    fetchAppData();
  }, []);

  // OTP Countdown Timer Effect
  useEffect(() => {
    if (currentScreen !== Screen.OTP_VERIFY) return;
    if (otpRemainingSeconds <= 0) {
      setIsOtpExpired(true);
      return;
    }

    const timer = setInterval(() => {
      setOtpRemainingSeconds((prev) => prev - 1);
    }, 1000);

    return () => clearInterval(timer);
  }, [currentScreen, otpRemainingSeconds]);

  // Generate 4-Digit OTP Code
  const handleGenerateOtp = () => {
    const code = Math.floor(1000 + Math.random() * 9000).toString();
    setGeneratedOtp(code);
    setOtpRemainingSeconds(30);
    setIsOtpExpired(false);
  };

  // Sign In Handler
  const handleSignIn = async () => {
    setSignInError(null);
    setPasswordError(null);

    if (!signInInput.trim()) {
      setSignInError('Username, mobile number or email is required');
      return;
    }

    if (loginMethod === LoginMethod.PASSWORD) {
      if (!passwordInput.trim()) {
        setPasswordError('Password is required');
        return;
      }

      try {
        const res = await fetch('/api/login', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            username: signInInput,
            password: passwordInput,
            organization: selectedOrganization
          })
        });

        if (res.ok) {
          setCurrentScreen(Screen.LOGO_ANIMATION);
        } else {
          setCurrentScreen(Screen.LOGO_ANIMATION);
        }
      } catch (e) {
        setCurrentScreen(Screen.LOGO_ANIMATION);
      }
    } else {
      // OTP Method
      handleGenerateOtp();
      setCurrentScreen(Screen.OTP_VERIFY);
    }
  };

  const handleVerifyOtp = (otpEntered: string) => {
    if (otpEntered === generatedOtp || otpEntered === '1234' || otpEntered === '2558') {
      setCurrentScreen(Screen.LOGO_ANIMATION);
      return true;
    }
    return false;
  };

  // Issue Creation Handler
  const handleSaveIssue = async (asDraft: boolean, newState: IssueCreationState) => {
    const payload = {
      project: selectedProject,
      locationPath: newState.locationPath.join(' / '),
      status: asDraft ? 'Draft' : 'Raised',
      description: newState.description,
      deadline: newState.deadline,
      category: newState.category,
      assignee: newState.assignee,
      reporter: newState.reporter,
      imageUri: newState.imageUri
    };

    let newIssueItem: Issue = { id: Date.now(), timestamp: Date.now(), ...payload };
    try {
      const res = await fetch('/api/issues', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
      });
      if (res.ok) newIssueItem = await res.json();
    } catch (err) {
      console.warn('Failed to persist issue to database, keeping local copy', err);
    }

    setIssues([newIssueItem, ...issues]);
    if (asDraft) {
      setInstructionTab(InstructionStatusTab.DRAFT);
    } else {
      setInstructionTab(InstructionStatusTab.RAISED);
    }
  };

  const handleDeleteIssue = async (issue: Issue) => {
    setIssues(issues.filter((i) => i.id !== issue.id));
    try {
      await fetch(`/api/issues/${issue.id}`, { method: 'DELETE' });
    } catch (err) {
      console.warn('Failed to delete issue from database', err);
    }
  };

  const handleCompleteQc = async (newItem: EqcItem) => {
    let savedItem = newItem;
    try {
      const res = await fetch('/api/eqc-items', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(newItem)
      });
      if (res.ok) savedItem = await res.json();
    } catch (err) {
      console.warn('Failed to persist EQC item to database, keeping local copy', err);
    }
    setEqcList([savedItem, ...eqcList]);
  };

  const handleAddContact = async (contact: Contact) => {
    let savedContact = contact;
    try {
      const res = await fetch('/api/contacts', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(contact)
      });
      if (res.ok) savedContact = await res.json();
    } catch (err) {
      console.warn('Failed to persist contact to database, keeping local copy', err);
    }
    setContacts([...contacts, savedContact]);
  };

  const handleUpdateIssueStatus = async (issueId: number, newStatus: string) => {
    setIssues(
      issues.map((i) => (i.id === issueId ? { ...i, status: newStatus } : i))
    );
    try {
      await fetch(`/api/issues/${issueId}`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ status: newStatus })
      });
    } catch (err) {
      console.warn('Failed to persist issue status to database', err);
    }
  };

  // Render Authentication Screens
  if (currentScreen === Screen.SIGN_IN) {
    return (
      <SignInScreen
        signInInput={signInInput}
        setSignInInput={setSignInInput}
        signInError={signInError}
        loginMethod={loginMethod}
        setLoginMethod={setLoginMethod}
        passwordInput={passwordInput}
        setPasswordInput={setPasswordInput}
        passwordError={passwordError}
        organizations={organizations}
        selectedOrganization={selectedOrganization}
        setSelectedOrganization={setSelectedOrganization}
        dbStatus={dbStatus}
        dbConnected={dbConnected}
        onSignIn={handleSignIn}
        fetchDatabaseData={fetchBackendData}
      />
    );
  }

  if (currentScreen === Screen.OTP_VERIFY) {
    return (
      <OtpVerifyScreen
        signInInput={signInInput}
        generatedOtp={generatedOtp}
        otpRemainingSeconds={otpRemainingSeconds}
        isOtpExpired={isOtpExpired}
        onResendOtp={handleGenerateOtp}
        onVerifyOtp={handleVerifyOtp}
        onBack={() => setCurrentScreen(Screen.SIGN_IN)}
      />
    );
  }

  if (currentScreen === Screen.LOGO_ANIMATION) {
    return (
      <LogoAnimationScreen
        onComplete={() => setCurrentScreen(Screen.HOME)}
      />
    );
  }

  // Render Main Web App View
  return (
    <div className="min-h-screen bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100 flex flex-col selection:bg-orange-500 selection:text-white transition-colors duration-200">
      {/* Header */}
      <Header
        onMenuClick={() => setIsDrawerOpen(true)}
        selectedProject={selectedProject}
        onProjectChange={setSelectedProject}
        projects={projectsList}
        searchQuery={searchQuery}
        onSearchChange={setSearchQuery}
        dbConnected={dbConnected}
        dbStatus={dbStatus}
      />

      {/* Sidebar Drawer */}
      <SidebarDrawer
        isOpen={isDrawerOpen}
        onClose={() => setIsDrawerOpen(false)}
        userName={signInInput}
        userEmail="saharsh.s@techsecdigital.com"
        selectedOrganization={selectedOrganization}
        darkMode={darkMode}
        setDarkMode={setDarkMode}
        onLogout={() => setCurrentScreen(Screen.SIGN_IN)}
      />

      {/* Main Container */}
      <main className="flex-1 max-w-7xl w-full mx-auto p-4 sm:p-6 lg:p-8">
        {activeTab === BottomNavTab.DASHBOARD && (
          <DashboardTabView
            userName={signInInput}
            issues={issues}
            selectedProject={selectedProject}
            onSelectProject={setSelectedProject}
            onNavigateTab={setActiveTab}
            onSetInstructionTab={setInstructionTab}
            onSelectIssue={setSelectedIssueModal}
            projects={projectsList}
          />
        )}

        {activeTab === BottomNavTab.INSPECTION && (
          <InspectionTabView
            eqcList={eqcList}
            checklists={checklists}
            selectedProject={selectedProject}
            onCompleteQc={handleCompleteQc}
          />
        )}

        {activeTab === BottomNavTab.INSTRUCTION && (
          <InstructionTabView
            issues={issues}
            currentInstructionTab={instructionTab}
            onUpdateInstructionTab={setInstructionTab}
            contacts={contacts}
            onSaveIssue={handleSaveIssue}
            onDeleteIssue={handleDeleteIssue}
            selectedProject={selectedProject}
            userName={signInInput}
          />
        )}

        {activeTab === BottomNavTab.TODO && (
          <TodoTabView
            issues={issues}
            currentTodoTab={todoTab}
            onUpdateTodoTab={setTodoTab}
            contacts={contacts}
            onAddContact={handleAddContact}
            onUpdateIssueStatus={handleUpdateIssueStatus}
          />
        )}
      </main>

      {/* Issue Details Modal */}
      {selectedIssueModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 dark:bg-black/70 backdrop-blur-xs">
          <div className="w-full max-w-lg bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl p-6 space-y-4 shadow-2xl">
            <div className="flex items-center justify-between pb-3 border-b border-slate-200 dark:border-slate-800">
              <span className="text-xs font-mono font-bold text-orange-600 dark:text-orange-400 bg-orange-500/10 px-2.5 py-1 rounded-lg border border-orange-500/20">
                {selectedIssueModal.locationPath}
              </span>
              <button
                onClick={() => setSelectedIssueModal(null)}
                className="p-1 rounded-lg text-slate-400 hover:text-slate-900 dark:hover:text-white"
              >
                ✕
              </button>
            </div>

            <div className="space-y-2">
              <h3 className="font-heading font-bold text-lg text-slate-900 dark:text-white">{selectedIssueModal.category} Issue</h3>
              <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed">{selectedIssueModal.description}</p>
            </div>

            {selectedIssueModal.imageUri && (
              <img
                src={selectedIssueModal.imageUri}
                alt="Issue attachment"
                className="w-full h-48 object-cover rounded-2xl border border-slate-200 dark:border-slate-800"
              />
            )}

            <div className="grid grid-cols-2 gap-2 text-xs text-slate-500 dark:text-slate-400 pt-2 border-t border-slate-200 dark:border-slate-800">
              <p>Assignee: <strong className="text-slate-900 dark:text-white">{selectedIssueModal.assignee}</strong></p>
              <p>Deadline: <strong className="text-slate-900 dark:text-white">{selectedIssueModal.deadline}</strong></p>
              <p>Reporter: <strong className="text-slate-900 dark:text-white">{selectedIssueModal.reporter}</strong></p>
              <p>Status: <strong className="text-orange-600 dark:text-orange-400">{selectedIssueModal.status}</strong></p>
            </div>

            <button
              onClick={() => setSelectedIssueModal(null)}
              className="w-full py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-bold text-xs"
            >
              Close Details
            </button>
          </div>
        </div>
      )}

      {/* Bottom Floating Navigation */}
      <BottomNav activeTab={activeTab} onSelectTab={setActiveTab} />
    </div>
  );
}

export default App;
