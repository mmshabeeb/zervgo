import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import type { AdminRole } from '../types/admin';
import { hasPermission, requiresTwoFactor, type AdminModule } from './permissions';

export interface AuthUser {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: AdminRole;
  twoFactorEnabled: boolean;
}

const DEMO_USERS: Record<AdminRole, AuthUser> = {
  owner: {
    id: 'tm_1',
    name: 'Owner',
    email: 'owner@zervgo.example',
    phone: '+91 98765 43210',
    role: 'owner',
    twoFactorEnabled: true,
  },
  admin: {
    id: 'tm_2',
    name: 'Asha Nair',
    email: 'asha@zervgo.example',
    phone: '+91 98200 11223',
    role: 'admin',
    twoFactorEnabled: true,
  },
  support: {
    id: 'tm_3',
    name: 'Dev Menon',
    email: 'dev@zervgo.example',
    phone: '+91 98300 44556',
    role: 'support',
    twoFactorEnabled: false,
  },
  finance: {
    id: 'tm_4',
    name: 'Kiran Rao',
    email: 'kiran@zervgo.example',
    phone: '+91 98400 77889',
    role: 'finance',
    twoFactorEnabled: true,
  },
};

interface AuthContextValue {
  user: AuthUser | null;
  loginWithCredentials: (email: string, password: string, totpCode?: string) => { ok: boolean; needs2FA?: boolean; error?: string };
  loginAsRole: (role: AdminRole) => void;
  updateProfile: (patch: Partial<Pick<AuthUser, 'name' | 'email' | 'phone' | 'twoFactorEnabled'>>) => void;
  logout: () => void;
  can: (module: AdminModule) => boolean;
}

const STORAGE_KEY = 'zervgo_admin_session';
const IDLE_TIMEOUT_MS = 30 * 60 * 1000; // 30 minutes per BR-AUTH-06 / Admin spec

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<AuthUser | null>(() => {
    try {
      const raw = window.localStorage.getItem(STORAGE_KEY);
      if (!raw) return null;
      return JSON.parse(raw) as AuthUser;
    } catch {
      return null;
    }
  });

  const logout = useCallback(() => {
    setUser(null);
    window.localStorage.removeItem(STORAGE_KEY);
  }, []);

  // 30-minute inactivity timeout
  useEffect(() => {
    if (!user) return;
    let timer = window.setTimeout(logout, IDLE_TIMEOUT_MS);
    const reset = () => {
      window.clearTimeout(timer);
      timer = window.setTimeout(logout, IDLE_TIMEOUT_MS);
    };
    const events = ['mousedown', 'keydown', 'scroll', 'touchstart'];
    events.forEach((ev) => window.addEventListener(ev, reset, { passive: true }));
    return () => {
      window.clearTimeout(timer);
      events.forEach((ev) => window.removeEventListener(ev, reset));
    };
  }, [user, logout]);

  const loginWithCredentials = (email: string, password: string, totpCode?: string) => {
    const normalized = email.trim().toLowerCase();
    const matched = Object.values(DEMO_USERS).find((u) => u.email.toLowerCase() === normalized);
    if (!matched || password.length < 4) {
      return { ok: false, error: 'Invalid email or password (demo password: 4+ characters).' };
    }
    if (requiresTwoFactor(matched.role) && !totpCode) {
      return { ok: false, needs2FA: true };
    }
    if (requiresTwoFactor(matched.role) && !/^\d{6}$/.test(totpCode ?? '')) {
      return { ok: false, needs2FA: true, error: 'Enter a valid 6-digit authenticator code (e.g. 123456).' };
    }
    setUser(matched);
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(matched));
    return { ok: true };
  };

  const loginAsRole = (role: AdminRole) => {
    const next = DEMO_USERS[role];
    setUser(next);
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
  };

  const updateProfile = (patch: Partial<Pick<AuthUser, 'name' | 'email' | 'phone' | 'twoFactorEnabled'>>) => {
    setUser((prev) => {
      if (!prev) return prev;
      const updated = { ...prev, ...patch };
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(updated));
      return updated;
    });
  };

  const can = useCallback(
    (module: AdminModule) => {
      if (!user) return false;
      return hasPermission(user.role, module);
    },
    [user]
  );

  const value = useMemo(
    () => ({ user, loginWithCredentials, loginAsRole, updateProfile, logout, can }),
    [user, logout, can]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}
