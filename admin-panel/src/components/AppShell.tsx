import React, { useState } from 'react';
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import {
  Bell,
  Briefcase,
  ClipboardList,
  Headphones,
  Landmark,
  LayoutDashboard,
  LogOut,
  MapPin,
  Moon,
  PanelLeftClose,
  PanelLeftOpen,
  Search,
  Star,
  Sun,
  Tag,
  UserCheck,
  UserCog,
  Users,
  Shield,
} from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { roleLabel, type AdminModule } from '../auth/permissions';
import { useTheme } from '../theme/ThemeProvider';
import type { AdminRole } from '../types/admin';
import { getInitials } from '../utils/format';

interface NavGroup {
  heading: string;
  items: { label: string; to: string; icon: React.ComponentType<{ className?: string }>; module: AdminModule }[];
}

const NAV_GROUPS: NavGroup[] = [
  {
    heading: 'OVERVIEW',
    items: [{ label: 'Dashboard', to: '/dashboard', icon: LayoutDashboard, module: 'dashboard' }],
  },
  {
    heading: 'MANAGEMENT',
    items: [
      { label: 'Orders', to: '/orders', icon: ClipboardList, module: 'orders' },
      { label: 'Workers', to: '/workers', icon: UserCheck, module: 'workers' },
      { label: 'Customers', to: '/customers', icon: Users, module: 'customers' },
      { label: 'Job Categories', to: '/categories', icon: Briefcase, module: 'catalogue' },
      { label: 'Locations', to: '/locations', icon: MapPin, module: 'catalogue' },
      { label: 'Reviews', to: '/reviews', icon: Star, module: 'trust' },
      { label: 'Support', to: '/support', icon: Headphones, module: 'trust' },
      { label: 'Promo codes', to: '/promos', icon: Tag, module: 'catalogue' },
    ],
  },
  {
    heading: 'FINANCE',
    items: [{ label: 'Accounting', to: '/accounting', icon: Landmark, module: 'accounting' }],
  },
  {
    heading: 'ADMINISTRATION',
    items: [{ label: 'Team', to: '/team', icon: Shield, module: 'team' }],
  },
  {
    heading: 'ACCOUNT',
    items: [{ label: 'Profile', to: '/profile', icon: UserCog, module: 'profile' }],
  },
];

export function AppShell() {
  const { user, can, logout, loginAsRole } = useAuth();
  const { resolved, setMode } = useTheme();
  const navigate = useNavigate();
  const [collapsed, setCollapsed] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [notifOpen, setNotifOpen] = useState(false);
  const [roleMenuOpen, setRoleMenuOpen] = useState(false);

  if (!user) return null;

  const initials = getInitials(user.name);

  const handleSearch = (e: React.FormEvent) => {
    e.preventDefault();
    const q = searchQuery.trim();
    if (!q) return;
    if (/^zg\d+/i.test(q)) {
      navigate(`/orders?q=${encodeURIComponent(q)}`);
    } else if (can('workers')) {
      navigate(`/workers?q=${encodeURIComponent(q)}`);
    } else {
      navigate(`/orders?q=${encodeURIComponent(q)}`);
    }
  };

  return (
    <div className="min-h-screen flex" style={{ backgroundColor: 'var(--zg-bg)', color: 'var(--zg-text)' }}>
      {/* Left Sidebar */}
      <aside
        className="shrink-0 flex flex-col border-r transition-all duration-200"
        style={{
          width: collapsed ? 76 : 240,
          backgroundColor: 'var(--zg-sidebar-bg)',
          borderColor: 'var(--zg-line)',
        }}
      >
        <div className="flex items-center justify-between px-4 py-4 border-b" style={{ borderColor: 'var(--zg-line)' }}>
          <button
            type="button"
            onClick={() => navigate('/dashboard')}
            className="flex items-center gap-2 text-left focus:outline-none"
            aria-label="ZervGo Dashboard"
          >
            <img
              src={
                collapsed
                  ? resolved === 'dark'
                    ? '/assets/logo-mark-dark.png'
                    : '/assets/logo-mark-light.png'
                  : resolved === 'dark'
                  ? '/assets/logo-dark.png'
                  : '/assets/logo-light.png'
              }
              alt="ZervGo"
              className={collapsed ? 'h-8 w-8 object-contain' : 'h-10 w-auto object-contain'}
            />
          </button>
          <button
            type="button"
            onClick={() => setCollapsed((c) => !c)}
            aria-label={collapsed ? 'Expand sidebar' : 'Collapse sidebar'}
            className="p-1.5 rounded-lg border hover:opacity-80"
            style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-secondary)' }}
          >
            {collapsed ? <PanelLeftOpen className="w-4 h-4" /> : <PanelLeftClose className="w-4 h-4" />}
          </button>
        </div>

        <nav className="flex-1 overflow-y-auto px-3 py-4 space-y-5" aria-label="Sidebar navigation">
          {NAV_GROUPS.map((group) => {
            const visibleItems = group.items.filter((item) => can(item.module));
            if (visibleItems.length === 0) return null;
            return (
              <div key={group.heading}>
                {!collapsed && (
                  <p
                    className="px-3 mb-1.5 text-[10.5px] font-bold tracking-wider uppercase"
                    style={{ color: 'var(--zg-text-muted)' }}
                  >
                    {group.heading}
                  </p>
                )}
                <ul className="space-y-0.5">
                  {visibleItems.map((item) => {
                    const Icon = item.icon;
                    return (
                      <li key={item.to}>
                        <NavLink
                          to={item.to}
                          title={collapsed ? item.label : undefined}
                          className={({ isActive }) =>
                            `flex items-center gap-3 px-3 py-2.5 rounded-xl text-[13.5px] font-semibold transition-colors ${
                              isActive ? 'font-bold' : ''
                            }`
                          }
                          style={({ isActive }) => ({
                            backgroundColor: isActive ? 'var(--zg-sidebar-active)' : 'transparent',
                            color: isActive ? 'var(--zg-red-accent)' : 'var(--zg-text-secondary)',
                          })}
                        >
                          <Icon className="w-4 h-4 shrink-0" />
                          {!collapsed && <span>{item.label}</span>}
                        </NavLink>
                      </li>
                    );
                  })}
                </ul>
              </div>
            );
          })}
        </nav>

        <div className="p-3 border-t flex items-center justify-between gap-2" style={{ borderColor: 'var(--zg-line)' }}>
          <div className="flex items-center gap-2.5 min-w-0">
            <span
              className="w-9 h-9 rounded-full shrink-0 flex items-center justify-center text-white text-[12px] font-extrabold"
              style={{ backgroundColor: '#072048' }}
            >
              {initials}
            </span>
            {!collapsed && (
              <div className="min-w-0">
                <p className="text-[13px] font-bold truncate">{user.name}</p>
                <p className="text-[11px] truncate" style={{ color: 'var(--zg-text-muted)' }}>
                  {roleLabel(user.role)}
                </p>
              </div>
            )}
          </div>
          {!collapsed && (
            <button
              type="button"
              onClick={logout}
              aria-label="Log out"
              title="Log out"
              className="p-2 rounded-lg hover:bg-black/5 dark:hover:bg-white/5"
              style={{ color: 'var(--zg-text-secondary)' }}
            >
              <LogOut className="w-4 h-4" />
            </button>
          )}
        </div>
      </aside>

      {/* Main Column */}
      <div className="flex-1 flex flex-col min-w-0">
        {/* Top Bar */}
        <header
          className="h-16 px-7 border-b flex items-center justify-between gap-4 sticky top-0 z-30"
          style={{ backgroundColor: 'var(--zg-surface)', borderColor: 'var(--zg-line)' }}
        >
          <form onSubmit={handleSearch} className="flex-1 max-w-md relative">
            <Search
              className="w-4 h-4 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none"
              style={{ color: 'var(--zg-text-muted)' }}
            />
            <input
              type="search"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search workers by name, phone, category..."
              aria-label="Global search"
              className="zg-input w-full pl-10 pr-4 py-2 text-[13px]"
            />
          </form>

          <div className="flex items-center gap-3 relative">
            {/* Theme toggle pill matching UI screens */}
            <div
              className="inline-flex items-center p-1 rounded-xl border"
              style={{ backgroundColor: 'var(--zg-surface-muted)', borderColor: 'var(--zg-line)' }}
              role="group"
              aria-label="Theme switch"
            >
              <button
                type="button"
                onClick={() => setMode('light')}
                aria-label="Light theme"
                className="p-1.5 rounded-lg transition-colors"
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
                aria-label="Dark theme"
                className="p-1.5 rounded-lg transition-colors"
                style={{
                  backgroundColor: resolved === 'dark' ? 'var(--zg-red)' : 'transparent',
                  color: resolved === 'dark' ? '#FFFFFF' : 'var(--zg-text-muted)',
                }}
              >
                <Moon className="w-4 h-4" />
              </button>
            </div>

            {/* Notification Bell */}
            <div className="relative">
              <button
                type="button"
                onClick={() => {
                  setNotifOpen((o) => !o);
                  setRoleMenuOpen(false);
                }}
                aria-label="Notifications"
                className="relative p-2 rounded-xl border"
                style={{ borderColor: 'var(--zg-line)', backgroundColor: 'var(--zg-surface)' }}
              >
                <Bell className="w-4 h-4" />
                <span
                  className="w-2 h-2 rounded-full absolute top-1.5 right-1.5"
                  style={{ backgroundColor: 'var(--zg-red)' }}
                />
              </button>
              {notifOpen && (
                <div
                  className="zg-card absolute right-0 mt-2 w-80 p-4 shadow-xl z-40 space-y-2.5"
                  role="region"
                  aria-label="Recent notifications"
                >
                  <p className="text-[13px] font-extrabold">Notifications</p>
                  <div className="text-[12.5px] p-2.5 rounded-xl" style={{ backgroundColor: 'var(--zg-surface-muted)' }}>
                    <p className="font-bold">27 workers awaiting verification</p>
                    <p style={{ color: 'var(--zg-text-secondary)' }}>Priya Rao & Anil Singh submitted KYC today.</p>
                  </div>
                  <div className="text-[12.5px] p-2.5 rounded-xl" style={{ backgroundColor: 'var(--zg-surface-muted)' }}>
                    <p className="font-bold">High-priority ticket T-1042</p>
                    <p style={{ color: 'var(--zg-text-secondary)' }}>SLA response due in 42 minutes.</p>
                  </div>
                </div>
              )}
            </div>

            {/* User Pill + Demo Role Switcher */}
            <div className="relative">
              <button
                type="button"
                onClick={() => {
                  setRoleMenuOpen((o) => !o);
                  setNotifOpen(false);
                }}
                className="flex items-center gap-2.5 pl-1 pr-2 py-1 rounded-xl hover:bg-black/5 dark:hover:bg-white/5"
                aria-label="Account menu"
              >
                <span
                  className="w-9 h-9 rounded-full flex items-center justify-center text-white text-[12px] font-extrabold"
                  style={{ backgroundColor: '#072048' }}
                >
                  {initials}
                </span>
                <div className="text-left leading-tight hidden sm:block">
                  <p className="text-[13px] font-bold">{user.name}</p>
                  <p className="text-[11px]" style={{ color: 'var(--zg-text-muted)' }}>
                    {roleLabel(user.role)}
                  </p>
                </div>
              </button>
              {roleMenuOpen && (
                <div className="zg-card absolute right-0 mt-2 w-56 p-2 shadow-xl z-40 space-y-1">
                  <p className="px-2.5 py-1 text-[11px] font-bold uppercase" style={{ color: 'var(--zg-text-muted)' }}>
                    Switch Role (QA Demo)
                  </p>
                  {(['owner', 'admin', 'support', 'finance'] as AdminRole[]).map((r) => (
                    <button
                      key={r}
                      type="button"
                      onClick={() => {
                        loginAsRole(r);
                        setRoleMenuOpen(false);
                        navigate('/dashboard');
                      }}
                      className="w-full text-left px-3 py-2 rounded-lg text-[13px] font-semibold flex items-center justify-between hover:bg-black/5 dark:hover:bg-white/5"
                    >
                      <span>{roleLabel(r)}</span>
                      {user.role === r && (
                        <span className="text-[11px] font-bold" style={{ color: 'var(--zg-red)' }}>
                          Active
                        </span>
                      )}
                    </button>
                  ))}
                  <hr style={{ borderColor: 'var(--zg-line)' }} />
                  <button
                    type="button"
                    onClick={() => {
                      setRoleMenuOpen(false);
                      logout();
                    }}
                    className="w-full text-left px-3 py-2 rounded-lg text-[13px] font-bold"
                    style={{ color: 'var(--zg-danger)' }}
                  >
                    Sign out
                  </button>
                </div>
              )}
            </div>
          </div>
        </header>

        {/* Page Content */}
        <main className="flex-1 p-7 max-w-[1440px] w-full mx-auto">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
