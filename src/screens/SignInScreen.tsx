import React, { useState } from 'react';
import { LoginMethod } from '../types';
import { Valid8Logo } from '../components/Logo';
import { DeveloperHubCard } from '../components/DeveloperHubModal';
import { Building, Settings, CheckCircle2, AlertCircle, Eye, EyeOff, Server, Lock, Smartphone } from 'lucide-react';

interface SignInScreenProps {
  signInInput: string;
  setSignInInput: (val: string) => void;
  signInError: string | null;
  loginMethod: LoginMethod;
  setLoginMethod: (method: LoginMethod) => void;
  passwordInput: string;
  setPasswordInput: (val: string) => void;
  passwordError: string | null;
  organizations: string[];
  selectedOrganization: string;
  setSelectedOrganization: (org: string) => void;
  dbStatus: string;
  dbConnected: boolean;
  onSignIn: () => void;
  fetchDatabaseData: (customUrl?: string) => void;
}

export const SignInScreen: React.FC<SignInScreenProps> = ({
  signInInput,
  setSignInInput,
  signInError,
  loginMethod,
  setLoginMethod,
  passwordInput,
  setPasswordInput,
  passwordError,
  organizations,
  selectedOrganization,
  setSelectedOrganization,
  dbStatus,
  dbConnected,
  onSignIn,
  fetchDatabaseData,
}) => {
  const [showPassword, setShowPassword] = useState(false);
  const [selectedServer, setSelectedServer] = useState('Server Configuration');
  const [customUrlInput, setCustomUrlInput] = useState('http://localhost:3000/');
  const [orgDropdownOpen, setOrgDropdownOpen] = useState(false);
  const [serverDropdownOpen, setServerDropdownOpen] = useState(false);

  const serverOptions = [
    'Server Configuration',
    'Next.js Local API (10.0.2.2:3000)',
    'Production Cloud Server',
    'Next.js Staging Server (Port 3001)',
    'Custom IP Address/Port'
  ];

  return (
    <div className="min-h-screen w-full bg-slate-100 dark:bg-gradient-to-br dark:from-slate-950 dark:via-slate-900 dark:to-slate-950 text-slate-900 dark:text-slate-100 flex items-center justify-center p-4 sm:p-6 select-none transition-colors duration-200">
      <div className="w-full max-w-md bg-white/90 dark:bg-slate-900/90 border border-slate-200 dark:border-slate-800 rounded-3xl p-6 sm:p-8 shadow-xl shadow-black/10 dark:shadow-black/50 backdrop-blur-xl flex flex-col items-center">
        {/* Top Valid8 Logo */}
        <div className="mb-8 pt-2">
          <Valid8Logo size="lg" />
        </div>

        {/* Title & Subtitle */}
        <div className="w-full text-left mb-6">
          <h1 className="font-heading font-extrabold text-2xl sm:text-3xl text-slate-900 dark:text-white">Sign in</h1>
          <p className="text-slate-500 dark:text-slate-400 text-sm mt-1">Enter username, mobile number or email</p>
        </div>

        {/* Username Input Field */}
        <div className="w-full space-y-1.5 mb-4">
          <div className="relative">
            <input
              type="text"
              value={signInInput}
              onChange={(e) => setSignInInput(e.target.value)}
              placeholder="Username, Email or phone"
              className={`w-full bg-slate-50 dark:bg-slate-950/80 border ${
                signInError ? 'border-red-500' : 'border-slate-200 dark:border-slate-800 focus:border-orange-500'
              } rounded-xl px-4 py-3.5 text-sm text-slate-900 dark:text-slate-100 placeholder-slate-400 dark:placeholder-slate-500 focus:outline-hidden transition-all`}
            />
          </div>
          {signInError && (
            <p className="text-xs font-semibold text-red-500 dark:text-red-400 flex items-center gap-1 mt-1">
              <AlertCircle className="w-3.5 h-3.5" /> {signInError}
            </p>
          )}
        </div>

        {/* Login Method Selector: Password vs OTP */}
        <div className="w-full bg-slate-100 dark:bg-slate-950/90 border border-slate-200 dark:border-slate-800 rounded-2xl p-1.5 mb-4 flex gap-1">
          <button
            type="button"
            onClick={() => setLoginMethod(LoginMethod.OTP)}
            className={`flex-1 py-2.5 rounded-xl font-heading font-bold text-xs transition-all flex items-center justify-center gap-1.5 ${
              loginMethod === LoginMethod.OTP
                ? 'bg-white dark:bg-slate-800 text-slate-900 dark:text-white shadow-md border border-slate-200 dark:border-slate-700/80'
                : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200'
            }`}
          >
            <Smartphone className="w-3.5 h-3.5" />
            <span>OTP Code</span>
          </button>

          <button
            type="button"
            onClick={() => setLoginMethod(LoginMethod.PASSWORD)}
            className={`flex-1 py-2.5 rounded-xl font-heading font-bold text-xs transition-all flex items-center justify-center gap-1.5 ${
              loginMethod === LoginMethod.PASSWORD
                ? 'bg-white dark:bg-slate-800 text-slate-900 dark:text-white shadow-md border border-slate-200 dark:border-slate-700/80'
                : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200'
            }`}
          >
            <Lock className="w-3.5 h-3.5" />
            <span>Password</span>
          </button>
        </div>

        {/* Password field OR OTP info */}
        {loginMethod === LoginMethod.PASSWORD ? (
          <div className="w-full space-y-1.5 mb-4">
            <div className="relative">
              <input
                type={showPassword ? 'text' : 'password'}
                value={passwordInput}
                onChange={(e) => setPasswordInput(e.target.value)}
                placeholder="Enter password"
                className={`w-full bg-slate-50 dark:bg-slate-950/80 border ${
                  passwordError ? 'border-red-500' : 'border-slate-200 dark:border-slate-800 focus:border-orange-500'
                } rounded-xl px-4 py-3.5 text-sm text-slate-900 dark:text-slate-100 placeholder-slate-400 dark:placeholder-slate-500 focus:outline-hidden transition-all pr-10`}
              />
              <button
                type="button"
                onClick={() => setShowPassword(!showPassword)}
                className="absolute right-3 top-3.5 text-slate-400 hover:text-slate-600 dark:hover:text-slate-200"
              >
                {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
              </button>
            </div>
            {passwordError && (
              <p className="text-xs font-semibold text-red-500 dark:text-red-400 flex items-center gap-1 mt-1">
                <AlertCircle className="w-3.5 h-3.5" /> {passwordError}
              </p>
            )}
          </div>
        ) : (
          <p className="w-full text-xs text-slate-500 dark:text-slate-400 text-left mb-4 pl-1">
            A 4-digit verification code will be sent to confirm your identity.
          </p>
        )}

        {/* Organisation Selector */}
        <div className="w-full text-left space-y-1.5 mb-4">
          <label className="text-xs font-semibold text-slate-500 dark:text-slate-400">Organisation</label>
          <div className="relative">
            <button
              type="button"
              onClick={() => setOrgDropdownOpen(!orgDropdownOpen)}
              className="w-full bg-slate-50 dark:bg-slate-950/80 border border-slate-200 dark:border-slate-800 rounded-xl px-4 py-3 text-sm text-slate-900 dark:text-slate-100 flex items-center justify-between hover:border-slate-300 dark:hover:border-slate-700 transition-colors"
            >
              <div className="flex items-center gap-2.5">
                <Building className="w-4 h-4 text-blue-500 dark:text-blue-400" />
                <span className="font-semibold text-sm truncate">{selectedOrganization}</span>
              </div>
              <span className="text-xs text-slate-400 dark:text-slate-500">▼</span>
            </button>

            {orgDropdownOpen && (
              <div className="absolute top-full left-0 right-0 mt-1 bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl shadow-2xl z-20 max-h-48 overflow-y-auto">
                {organizations.map((org) => (
                  <button
                    key={org}
                    type="button"
                    onClick={() => {
                      setSelectedOrganization(org);
                      setOrgDropdownOpen(false);
                    }}
                    className={`w-full text-left px-4 py-2.5 text-xs font-medium transition-colors hover:bg-slate-100 dark:hover:bg-slate-800 ${
                      selectedOrganization === org ? 'text-orange-600 dark:text-orange-400 font-bold bg-slate-100 dark:bg-slate-800/50' : 'text-slate-700 dark:text-slate-300'
                    }`}
                  >
                    {org}
                  </button>
                ))}
              </div>
            )}
          </div>
        </div>

        {/* Server Configuration Dropdown */}
        <div className="w-full text-left space-y-1.5 mb-4">
          <div className="relative">
            <button
              type="button"
              onClick={() => setServerDropdownOpen(!serverDropdownOpen)}
              className="w-full bg-slate-50 dark:bg-slate-950/80 border border-slate-200 dark:border-slate-800 rounded-xl px-4 py-3 text-sm text-slate-900 dark:text-slate-100 flex items-center justify-between hover:border-slate-300 dark:hover:border-slate-700 transition-colors"
            >
              <div className="flex items-center gap-2.5">
                <Settings className="w-4 h-4 text-purple-500 dark:text-purple-400" />
                <span className="font-semibold text-sm truncate">{selectedServer}</span>
              </div>
              <span className="text-xs text-slate-400 dark:text-slate-500">▼</span>
            </button>

            {serverDropdownOpen && (
              <div className="absolute top-full left-0 right-0 mt-1 bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl shadow-2xl z-20 max-h-48 overflow-y-auto">
                {serverOptions.map((srv) => (
                  <button
                    key={srv}
                    type="button"
                    onClick={() => {
                      setSelectedServer(srv);
                      setServerDropdownOpen(false);
                      if (srv !== 'Custom IP Address/Port') {
                        fetchDatabaseData();
                      }
                    }}
                    className={`w-full text-left px-4 py-2.5 text-xs font-medium transition-colors hover:bg-slate-100 dark:hover:bg-slate-800 ${
                      selectedServer === srv ? 'text-purple-600 dark:text-purple-400 font-bold bg-slate-100 dark:bg-slate-800/50' : 'text-slate-700 dark:text-slate-300'
                    }`}
                  >
                    {srv}
                  </button>
                ))}
              </div>
            )}
          </div>

          {selectedServer === 'Custom IP Address/Port' && (
            <div className="mt-2 space-y-2 p-3 bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 rounded-xl">
              <label className="text-[11px] font-semibold text-slate-500 dark:text-slate-400">Custom Server Base URL</label>
              <input
                type="text"
                value={customUrlInput}
                onChange={(e) => setCustomUrlInput(e.target.value)}
                placeholder="e.g. http://192.168.1.100:3000/"
                className="w-full bg-white dark:bg-slate-900 border border-slate-300 dark:border-slate-700 rounded-lg px-3 py-2 text-xs text-slate-900 dark:text-slate-200"
              />
              <button
                type="button"
                onClick={() => fetchDatabaseData(customUrlInput)}
                className="w-full py-2 bg-blue-600 hover:bg-blue-500 text-white rounded-lg text-xs font-bold transition-colors flex items-center justify-center gap-1.5 cursor-pointer active:scale-95"
              >
                <Server className="w-3.5 h-3.5" />
                <span>Connect & Verify API</span>
              </button>
            </div>
          )}
        </div>

        {/* Developer Backend Hub Expandable Card */}
        <div className="w-full mb-4">
          <DeveloperHubCard />
        </div>

        {/* Database Status Indicator Bar */}
        <div className="w-full flex items-center gap-2 mb-6 px-1">
          <div className={`w-2.5 h-2.5 rounded-full ${dbConnected ? 'bg-emerald-500 animate-pulse' : 'bg-amber-500'}`} />
          <span className={`text-xs font-medium ${dbConnected ? 'text-emerald-600 dark:text-emerald-400' : 'text-amber-600 dark:text-amber-400'}`}>
            {dbStatus}
          </span>
        </div>

        {/* Submit / Continue Button */}
        <button
          type="button"
          onClick={onSignIn}
          className="w-full py-4 rounded-xl bg-slate-900 dark:bg-slate-950 hover:bg-slate-800 text-white font-heading font-bold text-base border border-slate-800 shadow-xl transition-all transform active:scale-[0.99] flex items-center justify-center gap-2"
        >
          <span>Continue</span>
        </button>
      </div>
    </div>
  );
};
