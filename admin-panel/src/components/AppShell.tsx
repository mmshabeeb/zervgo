import React, { useEffect, useRef, useState } from 'react';
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import {
  Bell,
  Briefcase,
  ChevronDown,
  ClipboardList,
  Headphones,
  Landmark,
  LayoutDashboard,
  LogOut,
  MapPin,
  Menu,
  Moon,
  PanelLeftClose,
  PanelLeftOpen,
  Search,
  Shield,
  Star,
  Sun,
  Tag,
  UserCheck,
  UserCog,
  Users,
  X,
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
  const location = useLocation();

  const [collapsed, setCollapsed] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [notifOpen, setNotifOpen] = useState(false);
  const [roleMenuOpen, setRoleMenuOpen] = useState(false);
  const menuContainerRef = useRef<HTMLDivElement>(null);

  // Close mobile drawer on route change
  useEffect(() => {
    setMobileOpen(false);
  }, [location.pathname]);

  // Close popovers on outside click or Escape
  useEffect(() => {
    const onPointerDown = (e: MouseEvent) => {
      if (menuContainerRef.current && !menuContainerRef.current.contains(e.target as Node)) {
        setNotifOpen(false);
        setRoleMenuOpen(false);
      }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setNotifOpen(false);
        setRoleMenuOpen(false);
        setMobileOpen(false);
      }
    };
    document.addEventListener('mousedown', onPointerDown);
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onPointerDown);
      document.removeEventListener('keydown', onKeyDown);
    };
  }, []);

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

  const renderNavContent = (isCompact: boolean) => (
    <>
      <div className="flex items-center justify-between px-4 py-4 border-b" style={{ borderColor: 'var(--zg-line)' }}>
        <button
          type="button"
          onClick={() => navigate('/dashboard')}
          className="flex items-center gap-2 text-left focus:outline-none transition-opacity hover:opacity-90"
          aria-label="ZervGo Dashboard"
        >
          <img
            src={
              isCompact
                ? resolved === 'dark'
                  ? '/assets/logo-mark-dark.png'
                  : '/assets/logo-mark-light.png'
                : resolved === 'dark'
                ? '/assets/logo-dark.png'
                : '/assets/logo-light.png'
            }
            alt="ZervGo"
            className={`object-contain transition-all duration-200 ${isCompact ? 'h-8 w-8' : 'h-10 w-auto'}`}
          />
        </button>
        <button
          type="button"
          onClick={() => (mobileOpen ? setMobileOpen(false) : setCollapsed((c) => !c))}
          aria-label={mobileOpen ? 'Close navigation menu' : isCompact ? 'Expand sidebar' : 'Collapse sidebar'}
          className="p-1.5 rounded-lg border hover:opacity-80 transition-all cursor-pointer"
          style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-secondary)' }}
        >
          {mobileOpen ? (
            <X className="w-4 h-4" />
          ) : isCompact ? (
            <PanelLeftOpen className="w-4 h-4" />
          ) : (
            <PanelLeftClose className="w-4 h-4" />
          )}
        </button>
      </div>

      <nav className="flex-1 overflow-y-auto px-3 py-4 space-y-5" aria-label="Sidebar navigation">
        {NAV_GROUPS.map((group) => {
          const visibleItems = group.items.filter((item) => can(item.module));
          if (visibleItems.length === 0) return null;
          return (
            <div key={group.heading}>
              {!isCompact && (
                <p
                  className="px-3 mb-1.5 text-[10.5px] font-bold tracking-wider uppercase transition-opacity duration-200"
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
                        title={isCompact ? item.label : undefined}
                        className="group relative flex items-center gap-3 px-3 py-2.5 rounded-xl text-[13.5px] font-semibold transition-all duration-150 ease-out hover:translate-x-0.5"
                        style={({ isActive }) => ({
                          backgroundColor: isActive ? 'var(--zg-sidebar-active)' : 'transparent',
                          color: isActive ? 'var(--zg-red-accent)' : 'var(--zg-text-secondary)',
                          fontWeight: isActive ? 700 : 600,
                        })}
                      >
                        {({ isActive }) => (
                          <>
                            {isActive && (
                              <span
                                className="absolute left-0 top-2 bottom-2 w-1 rounded-r-full zg-fade-in"
                                style={{ backgroundColor: 'var(--zg-red)' }}
                              />
                            )}
                            <Icon className="w-4 h-4 shrink-0 transition-transform duration-150 group-hover:scale-105" />
                            {!isCompact && <span className="truncate">{item.label}</span>}
                          </>
                        )}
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
          {!isCompact && (
            <div className="min-w-0">
              <p className="text-[13px] font-bold truncate">{user.name}</p>
              <p className="text-[11px] truncate" style={{ color: 'var(--zg-text-muted)' }}>
                {roleLabel(user.role)}
              </p>
            </div>
          )}
        </div>
        {!isCompact && (
          <button
            type="button"
            onClick={logout}
            aria-label="Log out"
            title="Log out"
            className="p-2 rounded-lg hover:bg-black/5 dark:hover:bg-white/5 transition-colors cursor-pointer"
            style={{ color: 'var(--zg-text-secondary)' }}
          >
            <LogOut className="w-4 h-4" />
          </button>
        )}
      </div>
    </>
  );

  return (
    <div className="min-h-screen flex" style={{ backgroundColor: 'var(--zg-bg)', color: 'var(--zg-text)' }}>
      {/* Desktop Left Sidebar */}
      <aside
        className="hidden lg:flex shrink-0 flex-col border-r transition-[width] duration-300 ease-out sticky top-0 h-screen"
        style={{
          width: collapsed ? 76 : 240,
          backgroundColor: 'var(--zg-sidebar-bg)',
          borderColor: 'var(--zg-line)',
        }}
      >
        {renderNavContent(collapsed)}
      </aside>

      {/* Mobile / Tablet Slide-over Drawer */}
      {mobileOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex zg-fade-in">
          <div className="fixed inset-0 bg-black/50 backdrop-blur-[2px]" onClick={() => setMobileOpen(false)} />
          <aside
            className="relative w-64 max-w-[80vw] h-full flex flex-col border-r shadow-2xl zg-pop-in"
            style={{ backgroundColor: 'var(--zg-sidebar-bg)', borderColor: 'var(--zg-line)' }}
          >
            {renderNavContent(false)}
          </aside>
        </div>
      )}

      {/* Main Column */}
      <div className="flex-1 flex flex-col min-w-0">
        {/* Top Bar */}
        <header
          className="h-16 px-4 sm:px-7 border-b flex items-center justify-between gap-3 sm:gap-4 sticky top-0 z-30 transition-colors duration-200"
          style={{ backgroundColor: 'var(--zg-surface)', borderColor: 'var(--zg-line)' }}
        >
          <div className="flex items-center gap-3 flex-1 min-w-0">
            <button
              type="button"
              onClick={() => setMobileOpen(true)}
              aria-label="Open navigation menu"
              className="lg:hidden p-2 rounded-xl border"
              style={{ borderColor: 'var(--zg-line)', backgroundColor: 'var(--zg-surface-muted)' }}
            >
              <Menu className="w-4 h-4" />
            </button>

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
          </div>

          <div ref={menuContainerRef} className="flex items-center gap-2.5 sm:gap-3 relative">
            {/* Theme toggle pill */}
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
                className="p-1.5 rounded-lg transition-all duration-200 cursor-pointer"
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
                className="p-1.5 rounded-lg transition-all duration-200 cursor-pointer"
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
                aria-expanded={notifOpen}
                className="relative p-2 rounded-xl border transition-colors hover:bg-black/5 dark:hover:bg-white/5 cursor-pointer"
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
                  className="zg-card zg-pop-in absolute right-0 mt-2 w-80 p-4 shadow-xl z-40 space-y-2.5"
                  role="region"
                  aria-label="Recent notifications"
                >
                  <p className="text-[13px] font-extrabold">Notifications</p>
                  <button
                    type="button"
                    onClick={() => {
                      setNotifOpen(false);
                      if (can('workers')) navigate('/workers?status=pending');
                    }}
                    className="w-full text-left text-[12.5px] p-2.5 rounded-xl transition-opacity hover:opacity-85 cursor-pointer"
                    style={{ backgroundColor: 'var(--zg-surface-muted)' }}
                  >
                    <p className="font-bold">27 workers awaiting verification</p>
                    <p style={{ color: 'var(--zg-text-secondary)' }}>Priya Rao &amp; Anil Singh submitted KYC today.</p>
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setNotifOpen(false);
                      if (can('trust')) navigate('/support');
                    }}
                    className="w-full text-left text-[12.5px] p-2.5 rounded-xl transition-opacity hover:opacity-85 cursor-pointer"
                    style={{ backgroundColor: 'var(--zg-surface-muted)' }}
                  >
                    <p className="font-bold">High-priority ticket T-1042</p>
                    <p style={{ color: 'var(--zg-text-secondary)' }}>SLA response due in 42 minutes.</p>
                  </button>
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
                aria-expanded={roleMenuOpen}
                className="flex items-center gap-2 pl-1 pr-2 py-1 rounded-xl hover:bg-black/5 dark:hover:bg-white/5 transition-colors cursor-pointer"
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
                <ChevronDown
                  className={`w-3.5 h-3.5 hidden sm:block transition-transform duration-200 ${roleMenuOpen ? 'rotate-180' : ''}`}
                  style={{ color: 'var(--zg-text-muted)' }}
                />
              </button>
              {roleMenuOpen && (
                <div className="zg-card zg-pop-in absolute right-0 mt-2 w-56 p-2 shadow-xl z-40 space-y-1">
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
                      className="w-full text-left px-3 py-2 rounded-lg text-[13px] font-semibold flex items-center justify-between hover:bg-black/5 dark:hover:bg-white/5 transition-colors cursor-pointer"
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
                    className="w-full text-left px-3 py-2 rounded-lg text-[13px] font-bold hover:bg-black/5 dark:hover:bg-white/5 transition-colors cursor-pointer"
                    style={{ color: 'var(--zg-danger)' }}
                  >
                    Sign out
                  </button>
                </div>
              )}
            </div>
          </div>
        </header>

        {/* Page Content with smooth enter transition on route change */}
        <main className="flex-1 p-4 sm:p-7 max-w-[1440px] w-full mx-auto">
          <div key={location.pathname} className="zg-page-enter">
            <Outlet />
          </div>
        </main>
      </div>
    </div>
  );
}
