import React, { useState, useEffect } from 'react';
import { Valid8LogoIcon } from '../components/Logo';
import { ArrowLeft, Clock, RefreshCw, CheckCircle, AlertCircle } from 'lucide-react';

interface OtpVerifyScreenProps {
  signInInput: string;
  generatedOtp: string;
  otpRemainingSeconds: number;
  isOtpExpired: boolean;
  onResendOtp: () => void;
  onVerifyOtp: (otp: string) => boolean;
  onBack: () => void;
}

export const OtpVerifyScreen: React.FC<OtpVerifyScreenProps> = ({
  signInInput,
  generatedOtp,
  otpRemainingSeconds,
  isOtpExpired,
  onResendOtp,
  onVerifyOtp,
  onBack,
}) => {
  const [digits, setDigits] = useState(['', '', '', '']);
  const [error, setError] = useState<string | null>(null);

  // Sync digits to state string
  const handleDigitChange = (index: number, value: string) => {
    if (value.length > 1) {
      // Handles pasting full 4-digit OTP
      const pasted = value.slice(0, 4).split('');
      const newDigits = [...digits];
      pasted.forEach((char, i) => {
        if (i < 4) newDigits[i] = char;
      });
      setDigits(newDigits);
      setError(null);
      return;
    }

    const newDigits = [...digits];
    newDigits[index] = value;
    setDigits(newDigits);
    setError(null);

    // Auto-focus next input
    if (value && index < 3) {
      const nextInput = document.getElementById(`otp-input-${index + 1}`);
      if (nextInput) nextInput.focus();
    }
  };

  const handleKeyDown = (index: number, e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key === 'Backspace' && !digits[index] && index > 0) {
      const prevInput = document.getElementById(`otp-input-${index - 1}`);
      if (prevInput) prevInput.focus();
    }
  };

  const fullOtp = digits.join('');

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (fullOtp.length < 4) {
      setError('Please enter a complete 4-digit OTP code');
      return;
    }
    const success = onVerifyOtp(fullOtp);
    if (!success) {
      setError('Invalid OTP code. Please try again or resend.');
    }
  };

  return (
    <div className="min-h-screen w-full bg-slate-100 dark:bg-gradient-to-br dark:from-slate-950 dark:via-slate-900 dark:to-slate-950 text-slate-900 dark:text-slate-100 flex items-center justify-center p-4 sm:p-6 select-none transition-colors duration-200">
      <div className="w-full max-w-md bg-white/90 dark:bg-slate-900/90 border border-slate-200 dark:border-slate-800 rounded-3xl p-6 sm:p-8 shadow-xl backdrop-blur-xl flex flex-col items-center relative">
        {/* Back Button */}
        <button
          onClick={onBack}
          className="absolute left-6 top-6 p-2 rounded-xl bg-slate-100 dark:bg-slate-800/80 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-300 transition-colors flex items-center justify-center"
        >
          <ArrowLeft className="w-5 h-5" />
        </button>

        {/* Top Icon */}
        <div className="mb-6 pt-4">
          <Valid8LogoIcon sizeDp={64} />
        </div>

        <h1 className="font-heading font-extrabold text-2xl text-slate-900 dark:text-white text-center">Verify Identity</h1>
        <p className="text-slate-500 dark:text-slate-400 text-xs text-center mt-1 max-w-xs">
          Enter the 4-digit OTP code sent to <span className="font-bold text-slate-800 dark:text-slate-200">{signInInput || 'your device'}</span>
        </p>

        {/* OTP Demo Banner */}
        {generatedOtp && (
          <div className="mt-4 w-full p-3 rounded-2xl bg-amber-500/10 border border-amber-500/30 text-amber-600 dark:text-amber-300 text-xs font-mono flex items-center justify-between">
            <span className="font-sans font-bold">Valid8 OTP Code:</span>
            <span className="text-base font-extrabold tracking-widest bg-amber-500/20 px-2.5 py-0.5 rounded-lg border border-amber-500/40">
              {generatedOtp}
            </span>
          </div>
        )}

        <form onSubmit={handleSubmit} className="w-full space-y-6 mt-6">
          {/* 4 Digit Box Inputs */}
          <div className="flex justify-center gap-3">
            {digits.map((digit, idx) => (
              <input
                key={idx}
                id={`otp-input-${idx}`}
                type="text"
                inputMode="numeric"
                maxLength={4}
                value={digit}
                onChange={(e) => handleDigitChange(idx, e.target.value)}
                onKeyDown={(e) => handleKeyDown(idx, e)}
                className="w-14 h-16 bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 focus:border-orange-500 rounded-2xl text-center text-2xl font-heading font-bold text-orange-600 dark:text-orange-400 focus:outline-hidden transition-all shadow-inner"
              />
            ))}
          </div>

          {error && (
            <p className="text-xs font-semibold text-red-500 dark:text-red-400 text-center flex items-center justify-center gap-1">
              <AlertCircle className="w-3.5 h-3.5" /> {error}
            </p>
          )}

          {/* Countdown & Resend */}
          <div className="flex items-center justify-between text-xs text-slate-500 dark:text-slate-400 pt-2 px-1">
            <div className="flex items-center gap-1.5 font-mono">
              <Clock className="w-3.5 h-3.5 text-orange-500 dark:text-orange-400" />
              <span>
                {isOtpExpired ? (
                  <span className="text-red-500 dark:text-red-400 font-bold">Expired</span>
                ) : (
                  `Resend in ${otpRemainingSeconds}s`
                )}
              </span>
            </div>

            <button
              type="button"
              onClick={() => {
                setDigits(['', '', '', '']);
                setError(null);
                onResendOtp();
              }}
              disabled={!isOtpExpired && otpRemainingSeconds > 0}
              className={`flex items-center gap-1 font-bold ${
                isOtpExpired || otpRemainingSeconds === 0
                  ? 'text-orange-600 dark:text-orange-400 hover:text-orange-500 dark:hover:text-orange-300 cursor-pointer'
                  : 'text-slate-400 dark:text-slate-600 cursor-not-allowed'
              }`}
            >
              <RefreshCw className="w-3.5 h-3.5" />
              <span>Resend OTP</span>
            </button>
          </div>

          <button
            type="submit"
            className="w-full py-4 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-heading font-bold text-base shadow-lg shadow-orange-500/25 transition-all transform active:scale-[0.99] flex items-center justify-center gap-2"
          >
            <CheckCircle className="w-5 h-5" />
            <span>Verify & Continue</span>
          </button>
        </form>
      </div>
    </div>
  );
};
