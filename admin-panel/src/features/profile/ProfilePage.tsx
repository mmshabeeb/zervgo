import React, { useState } from 'react';
import { Moon, Sun } from 'lucide-react';
import { useAuth } from '../../auth/AuthProvider';
import { requiresTwoFactor, roleLabel } from '../../auth/permissions';
import { Modal } from '../../components/Modal';
import { useTheme } from '../../theme/ThemeProvider';
import { getInitials } from '../../utils/format';

export function ProfilePage() {
  const { user, updateProfile } = useAuth();
  const { resolved, setMode } = useTheme();

  const [name, setName] = useState(user?.name ?? '');
  const [email, setEmail] = useState(user?.email ?? '');
  const [phone, setPhone] = useState(user?.phone ?? '');
  const [notifs, setNotifs] = useState({
    newWorkers: true,
    unassignedOrders: true,
    supportEscalations: true,
  });
  const [pwdOpen, setPwdOpen] = useState(false);
  const [savedMsg, setSavedMsg] = useState('');

  if (!user) return null;

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    updateProfile({ name, email, phone });
    setSavedMsg('Profile changes saved.');
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-[24px] font-extrabold">Profile</h1>
        <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
          Your account and security.
        </p>
      </div>

      {savedMsg && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-success)', color: 'var(--zg-success)' }}>
          <span>{savedMsg}</span>
          <button type="button" onClick={() => setSavedMsg('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        <form onSubmit={handleSave} className="lg:col-span-6 zg-card p-6 space-y-4">
          <div className="flex items-center gap-4">
            <span className="w-14 h-14 rounded-full flex items-center justify-center text-white text-[18px] font-extrabold" style={{ backgroundColor: '#072048' }}>
              {getInitials(name || user.name)}
            </span>
            <div>
              <h2 className="text-[16px] font-extrabold">{name || user.name}</h2>
              <p className="text-[12.5px]" style={{ color: 'var(--zg-text-muted)' }}>
                {roleLabel(user.role)} · J&amp;S Engineering
              </p>
            </div>
          </div>

          <div>
            <label className="block text-[12px] font-bold mb-1">Full name</label>
            <input value={name} onChange={(e) => setName(e.target.value)} className="zg-input w-full px-3.5 py-2.5 text-[14px]" />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Email</label>
            <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} className="zg-input w-full px-3.5 py-2.5 text-[14px]" />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Phone</label>
            <input value={phone} onChange={(e) => setPhone(e.target.value)} className="zg-input w-full px-3.5 py-2.5 text-[14px]" />
          </div>
          <button type="submit" className="zg-btn-primary px-5 py-2.5 text-[13.5px]">
            Save changes
          </button>
        </form>

        <div className="lg:col-span-6 space-y-4">
          <section className="zg-card p-5 flex items-center justify-between gap-4">
            <div>
              <h2 className="text-[14.5px] font-extrabold">Appearance</h2>
              <p className="text-[12.5px]" style={{ color: 'var(--zg-text-muted)' }}>
                Interface theme (light or dark)
              </p>
            </div>
            <div className="inline-flex items-center p-1 rounded-xl border" style={{ backgroundColor: 'var(--zg-surface-muted)', borderColor: 'var(--zg-line)' }}>
              <button
                type="button"
                onClick={() => setMode('light')}
                aria-label="Profile light theme"
                className="p-2 rounded-lg"
                style={{
                  backgroundColor: resolved === 'light' ? 'var(--zg-red)' : 'transparent',
                  color: resolved === 'light' ? '#FFFFFF' : 'var(--zg-text-muted)',
                }}
              >
                <Sun className="w-4 h-4" />
              </button>
              <button
                type="button"
                onClick={() => setMode('dark')}
                aria-label="Profile dark theme"
                className="p-2 rounded-lg"
                style={{
                  backgroundColor: resolved === 'dark' ? 'var(--zg-red)' : 'transparent',
                  color: resolved === 'dark' ? '#FFFFFF' : 'var(--zg-text-muted)',
                }}
              >
                <Moon className="w-4 h-4" />
              </button>
            </div>
          </section>

          <section className="zg-card p-5 space-y-4">
            <h2 className="text-[14.5px] font-extrabold">Security</h2>
            <div className="flex items-center justify-between">
              <div>
                <p className="text-[13.5px] font-semibold">Two-factor authentication</p>
                {requiresTwoFactor(user.role) && (
                  <p className="text-[11.5px]" style={{ color: 'var(--zg-text-muted)' }}>
                    Mandatory for {roleLabel(user.role)} role (BR-AUTH-06)
                  </p>
                )}
              </div>
              <button
                type="button"
                role="switch"
                aria-checked={user.twoFactorEnabled}
                disabled={requiresTwoFactor(user.role)}
                onClick={() => updateProfile({ twoFactorEnabled: !user.twoFactorEnabled })}
                className="w-11 h-6 rounded-full p-0.5 transition-colors flex items-center disabled:opacity-75"
                style={{
                  backgroundColor: user.twoFactorEnabled ? '#12A150' : 'var(--zg-line)',
                  justifyContent: user.twoFactorEnabled ? 'flex-end' : 'flex-start',
                }}
              >
                <span className="w-5 h-5 rounded-full bg-white shadow" />
              </button>
            </div>
            <div className="flex items-center justify-between">
              <span className="text-[13.5px] font-semibold">Password</span>
              <button type="button" onClick={() => setPwdOpen(true)} className="zg-btn-secondary px-3.5 py-1.5 text-[12.5px]" style={{ minHeight: 34 }}>
                Change
              </button>
            </div>
          </section>

          <section className="zg-card p-5 space-y-3">
            <h2 className="text-[14.5px] font-extrabold">Notifications</h2>
            {(
              [
                ['newWorkers', 'New worker applications'],
                ['unassignedOrders', 'Unassigned orders'],
                ['supportEscalations', 'Support escalations'],
              ] as const
            ).map(([k, label]) => (
              <div key={k} className="flex items-center justify-between">
                <span className="text-[13.5px]">{label}</span>
                <button
                  type="button"
                  role="switch"
                  aria-checked={notifs[k]}
                  onClick={() => setNotifs((prev) => ({ ...prev, [k]: !prev[k] }))}
                  className="w-11 h-6 rounded-full p-0.5 transition-colors flex items-center"
                  style={{
                    backgroundColor: notifs[k] ? '#12A150' : 'var(--zg-line)',
                    justifyContent: notifs[k] ? 'flex-end' : 'flex-start',
                  }}
                >
                  <span className="w-5 h-5 rounded-full bg-white shadow" />
                </button>
              </div>
            ))}
          </section>
        </div>
      </div>

      <Modal open={pwdOpen} onClose={() => setPwdOpen(false)} title="Change password" subtitle="Password change signs out all other active sessions.">
        <div className="space-y-3">
          <input type="password" placeholder="Current password" className="zg-input w-full px-3 py-2 text-[13.5px]" />
          <input type="password" placeholder="New password (min 8 characters)" className="zg-input w-full px-3 py-2 text-[13.5px]" />
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setPwdOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button
              type="button"
              onClick={() => {
                setPwdOpen(false);
                setSavedMsg('Password updated; other sessions signed out.');
              }}
              className="zg-btn-primary px-4 py-2 text-[13px]"
            >
              Update password
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
