import React, { useState } from 'react';
import { Navigate, useNavigate } from 'react-router-dom';
import { Lock, Moon, ShieldCheck, Sun } from 'lucide-react';
import { useAuth } from '../../auth/AuthProvider';
import { useTheme } from '../../theme/ThemeProvider';
import type { AdminRole } from '../../types/admin';

export function LoginPage() {
  const { user, loginWithCredentials, loginAsRole } = useAuth();
  const { resolved, toggleLightDark } = useTheme();
  const navigate = useNavigate();

  const [email, setEmail] = useState('owner@zervgo.example');
  const [password, setPassword] = useState('zervgo123');
  const [totp, setTotp] = useState('123456');
  const [needs2FA, setNeeds2FA] = useState(true);
  const [error, setError] = useState('');

  if (user) {
    return <Navigate to="/dashboard" replace />;
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    const res = loginWithCredentials(email, password, needs2FA ? totp : undefined);
    if (res.ok) {
      navigate('/dashboard');
      return;
    }
    if (res.needs2FA) {
      setNeeds2FA(true);
    }
    if (res.error) setError(res.error);
  };

  const quickRole = (role: AdminRole) => {
    loginAsRole(role);
    navigate('/dashboard');
  };

  return (
    <div
      className="min-h-screen flex items-center justify-center p-6 relative"
      style={{ backgroundColor: 'var(--zg-bg)', color: 'var(--zg-text)' }}
    >
      <button
        type="button"
        onClick={toggleLightDark}
        aria-label="Toggle theme"
        className="absolute top-6 right-6 p-2.5 rounded-xl border"
        style={{ backgroundColor: 'var(--zg-surface)', borderColor: 'var(--zg-line)' }}
      >
        {resolved === 'dark' ? <Sun className="w-4 h-4" /> : <Moon className="w-4 h-4" />}
      </button>

      <div className="zg-card w-full max-w-md p-8 space-y-6">
        <div className="flex flex-col items-center text-center space-y-2">
          <img
            src={resolved === 'dark' ? '/assets/logo-dark.png' : '/assets/logo-light.png'}
            alt="ZervGo"
            className="h-14 w-auto object-contain mb-1"
          />
          <h1 className="text-[22px] font-extrabold">Admin Operations Sign In</h1>
          <p className="text-[13px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Back office access for J&amp;S Engineering staff. 2FA mandatory for Owner &amp; Finance.
          </p>
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="admin-email" className="block text-[12.5px] font-bold mb-1.5">
              Work email
            </label>
            <input
              id="admin-email"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="zg-input w-full px-3.5 py-2.5 text-[14px]"
            />
          </div>

          <div>
            <label htmlFor="admin-password" className="block text-[12.5px] font-bold mb-1.5">
              Password
            </label>
            <input
              id="admin-password"
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="zg-input w-full px-3.5 py-2.5 text-[14px]"
            />
          </div>

          {needs2FA && (
            <div>
              <label htmlFor="admin-totp" className="flex items-center gap-1.5 text-[12.5px] font-bold mb-1.5">
                <ShieldCheck className="w-4 h-4" style={{ color: 'var(--zg-success)' }} />
                Authenticator 2FA code (6 digits)
              </label>
              <input
                id="admin-totp"
                type="text"
                inputMode="numeric"
                maxLength={6}
                value={totp}
                onChange={(e) => setTotp(e.target.value.replace(/\D/g, ''))}
                placeholder="123456"
                className="zg-input w-full px-3.5 py-2.5 text-[14px] tracking-widest font-bold"
              />
            </div>
          )}

          {error && (
            <p className="text-[12.5px] font-semibold" style={{ color: 'var(--zg-danger)' }} role="alert">
              {error}
            </p>
          )}

          <button type="submit" className="zg-btn-primary w-full flex items-center justify-center gap-2">
            <Lock className="w-4 h-4" />
            Sign in to Admin Panel
          </button>
        </form>

        <div className="pt-4 border-t space-y-2.5" style={{ borderColor: 'var(--zg-line)' }}>
          <p className="text-[11.5px] font-bold uppercase tracking-wider text-center" style={{ color: 'var(--zg-text-muted)' }}>
            Quick Role Preview (Mock Mode)
          </p>
          <div className="grid grid-cols-2 gap-2">
            {(['owner', 'admin', 'support', 'finance'] as AdminRole[]).map((role) => (
              <button
                key={role}
                type="button"
                onClick={() => quickRole(role)}
                className="zg-btn-secondary px-3 py-2 text-[12.5px] capitalize"
              >
                Enter as {role}
              </button>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
