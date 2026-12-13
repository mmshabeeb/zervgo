import { useQuery } from '@tanstack/react-query';
import { Link, useNavigate } from 'react-router-dom';
import { ArrowRight, Briefcase, CheckCircle2, Clock, ShieldCheck, UserCheck, Users } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { orderBucketLabel, orderTone, StatusBadge } from '../../components/StatusBadge';
import { formatInr, getInitials } from '../../utils/format';

export function DashboardPage() {
  const { user, can } = useAuth();
  const navigate = useNavigate();

  const { data, isLoading } = useQuery({
    queryKey: ['admin-dashboard', user?.role],
    queryFn: () => adminApi.getDashboard(user!.role),
    enabled: Boolean(user),
    refetchInterval: 60_000,
  });

  if (isLoading || !data) {
    return <div className="p-8 text-[14px]" style={{ color: 'var(--zg-text-secondary)' }}>Loading dashboard...</div>;
  }

  return (
    <div className="space-y-6">
      {/* Hero Banner */}
      <section
        className="rounded-[18px] p-6 sm:p-7 text-white flex flex-col sm:flex-row items-start sm:items-center gap-5"
        style={{ background: 'linear-gradient(135deg, #072048 0%, #0E2E66 100%)' }}
      >
        <div className="w-16 h-16 rounded-2xl bg-white/10 flex items-center justify-center shrink-0 border border-white/15">
          <img src="/assets/logo-mark-dark.png" alt="" className="w-10 h-10 object-contain" />
        </div>
        <div className="space-y-2 flex-1">
          <p className="text-[11px] font-bold tracking-widest uppercase text-white/75">MONDAY, 14 DECEMBER</p>
          <h1 className="text-[26px] font-extrabold leading-tight">Good evening, {user?.name}</h1>
          <p className="text-[13.5px] text-white/80">
            Every decision made here moves ZervGo forward. This is your command centre.
          </p>
          {data.workforce.pendingVerification > 0 && can('workers') && (
            <button
              type="button"
              onClick={() => navigate('/workers?status=pending')}
              className="mt-2 inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white/12 hover:bg-white/20 text-[12.5px] font-bold border border-white/15 transition-colors"
            >
              <ShieldCheck className="w-4 h-4 text-[#F5A524]" />
              <span>{data.workforce.pendingVerification} workers awaiting verification</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </button>
          )}
        </div>
      </section>

      {/* Workforce Grouped Card */}
      <section className="zg-card p-5">
        <div className="flex items-center justify-between mb-4">
          <h2 className="text-[14px] font-extrabold">Workforce</h2>
          <span className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
            Worker onboarding and activity
          </span>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 divide-y sm:divide-y-0 sm:divide-x" style={{ borderColor: 'var(--zg-line)' }}>
          <button
            type="button"
            onClick={() => can('workers') && navigate('/workers')}
            className="text-left px-4 py-2 hover:opacity-85 transition-opacity"
          >
            <div className="flex items-center gap-1.5 text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
              <Briefcase className="w-3.5 h-3.5" style={{ color: 'var(--zg-red)' }} />
              <span>Total workers</span>
            </div>
            <p className="text-[26px] font-extrabold mt-2">{data.workforce.total}</p>
          </button>

          <button
            type="button"
            onClick={() => can('workers') && navigate('/workers?status=approved')}
            className="text-left px-4 py-2 hover:opacity-85 transition-opacity"
            style={{ borderColor: 'var(--zg-line)' }}
          >
            <div className="flex items-center gap-1.5 text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
              <CheckCircle2 className="w-3.5 h-3.5" style={{ color: 'var(--zg-success)' }} />
              <span>Verified</span>
            </div>
            <p className="text-[26px] font-extrabold mt-2">{data.workforce.verified}</p>
            <p className="text-[11px]" style={{ color: 'var(--zg-text-muted)' }}>
              of {data.workforce.total} total
            </p>
          </button>

          <button
            type="button"
            onClick={() => can('workers') && navigate('/workers?status=pending')}
            className="text-left px-4 py-2 hover:opacity-85 transition-opacity"
            style={{ borderColor: 'var(--zg-line)' }}
          >
            <div className="flex items-center gap-1.5 text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
              <Clock className="w-3.5 h-3.5" style={{ color: 'var(--zg-warning)' }} />
              <span>Pending verification</span>
            </div>
            <p className="text-[26px] font-extrabold mt-2">{data.workforce.pendingVerification}</p>
          </button>

          <button
            type="button"
            onClick={() => can('workers') && navigate('/workers?status=approved')}
            className="text-left px-4 py-2 hover:opacity-85 transition-opacity"
            style={{ borderColor: 'var(--zg-line)' }}
          >
            <div className="flex items-center gap-1.5 text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
              <UserCheck className="w-3.5 h-3.5" style={{ color: 'var(--zg-red)' }} />
              <span>Active workers</span>
            </div>
            <p className="text-[26px] font-extrabold mt-2">{data.workforce.active}</p>
          </button>
        </div>
      </section>

      {/* Customers + Jobs & orders */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <section className="zg-card p-5 lg:col-span-5">
          <h2 className="text-[14px] font-extrabold mb-4">Customers</h2>
          <div className="grid grid-cols-2 divide-x" style={{ borderColor: 'var(--zg-line)' }}>
            <button
              type="button"
              onClick={() => can('customers') && navigate('/customers')}
              className="text-left pr-4 py-1 hover:opacity-85"
            >
              <div className="flex items-center gap-1.5 text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
                <Users className="w-3.5 h-3.5" style={{ color: 'var(--zg-red)' }} />
                <span>Total customers</span>
              </div>
              <p className="text-[26px] font-extrabold mt-2">{data.customers.total}</p>
            </button>

            <button
              type="button"
              onClick={() => can('customers') && navigate('/customers')}
              className="text-left pl-4 py-1 hover:opacity-85"
              style={{ borderColor: 'var(--zg-line)' }}
            >
              <div className="flex items-center gap-1.5 text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
                <UserCheck className="w-3.5 h-3.5" style={{ color: 'var(--zg-success)' }} />
                <span>Active</span>
              </div>
              <p className="text-[26px] font-extrabold mt-2">{data.customers.active}</p>
              <p className="text-[11px]" style={{ color: 'var(--zg-text-muted)' }}>
                of {data.customers.total} total
              </p>
            </button>
          </div>
        </section>

        <section className="zg-card p-5 lg:col-span-7">
          <h2 className="text-[14px] font-extrabold mb-4">Jobs &amp; orders</h2>
          <div className="grid grid-cols-2 sm:grid-cols-4 divide-x" style={{ borderColor: 'var(--zg-line)' }}>
            <button
              type="button"
              onClick={() => navigate('/orders')}
              className="text-left px-3 py-1 hover:opacity-85"
            >
              <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
                Total jobs
              </p>
              <p className="text-[26px] font-extrabold mt-2">{data.rawOrderCounts.total}</p>
            </button>
            <button
              type="button"
              onClick={() => navigate('/orders?status=completed')}
              className="text-left px-3 py-1 hover:opacity-85"
              style={{ borderColor: 'var(--zg-line)' }}
            >
              <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
                Completed
              </p>
              <p className="text-[26px] font-extrabold mt-2">{data.rawOrderCounts.completed}</p>
            </button>
            <button
              type="button"
              onClick={() => navigate('/orders?status=in_progress')}
              className="text-left px-3 py-1 hover:opacity-85"
              style={{ borderColor: 'var(--zg-line)' }}
            >
              <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
                In progress
              </p>
              <p className="text-[26px] font-extrabold mt-2">{data.rawOrderCounts.inProgress}</p>
            </button>
            <button
              type="button"
              onClick={() => navigate('/orders?status=pending_assignment')}
              className="text-left px-3 py-1 hover:opacity-85"
              style={{ borderColor: 'var(--zg-line)' }}
            >
              <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>
                Pending assignment
              </p>
              <p className="text-[26px] font-extrabold mt-2">{data.rawOrderCounts.pendingAssignment}</p>
            </button>
          </div>
        </section>
      </div>

      {/* Bottom 2 columns: Pending verification queue + Recent orders */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-5">
        <section className="zg-card p-5">
          <div className="flex items-center justify-between mb-3">
            <h2 className="text-[14px] font-extrabold">Pending verification queue</h2>
            {can('workers') && (
              <Link to="/workers?status=pending" className="text-[12px] font-bold" style={{ color: 'var(--zg-red-accent)' }}>
                View all
              </Link>
            )}
          </div>
          <div className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {data.verificationQueue.map((w) => (
              <div key={w.id} className="py-3 flex items-center justify-between gap-3" style={{ borderColor: 'var(--zg-line)' }}>
                <div className="flex items-center gap-3 min-w-0">
                  <span
                    className="w-9 h-9 rounded-full flex items-center justify-center text-white text-[12px] font-extrabold shrink-0"
                    style={{ backgroundColor: '#0E2E66' }}
                  >
                    {getInitials(w.name)}
                  </span>
                  <div className="min-w-0">
                    <p className="text-[13.5px] font-bold truncate">{w.name}</p>
                    <p className="text-[12px] truncate" style={{ color: 'var(--zg-text-muted)' }}>
                      {w.primarySkill} · {w.city}
                    </p>
                  </div>
                </div>
                <div className="flex items-center gap-3 shrink-0">
                  <span className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
                    {w.appliedLabel}
                  </span>
                  {can('workers') && (
                    <Link
                      to={`/workers/${w.id}/review`}
                      className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center"
                      style={{ minHeight: 32 }}
                    >
                      Review
                    </Link>
                  )}
                </div>
              </div>
            ))}
          </div>
        </section>

        <section className="zg-card p-5">
          <div className="flex items-center justify-between mb-3">
            <h2 className="text-[14px] font-extrabold">Recent orders</h2>
            <Link to="/orders" className="text-[12px] font-bold" style={{ color: 'var(--zg-red-accent)' }}>
              View all
            </Link>
          </div>
          <div className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {data.recentOrders.map((o) => (
              <Link
                key={o.id}
                to={`/orders/${o.id}`}
                className="py-3.5 flex items-center justify-between gap-3 hover:opacity-80 transition-opacity"
                style={{ borderColor: 'var(--zg-line)' }}
              >
                <div className="flex items-center gap-4 min-w-0">
                  <span className="text-[13px] font-extrabold shrink-0">{o.id}</span>
                  <span className="text-[13px] truncate" style={{ color: 'var(--zg-text-secondary)' }}>
                    {o.customerName} · {o.serviceName}
                  </span>
                </div>
                <div className="flex items-center gap-3 shrink-0">
                  <span className="text-[13px] font-extrabold">{formatInr(o.totalPaise)}</span>
                  <StatusBadge label={orderBucketLabel(o.uiBucket)} tone={orderTone(o.uiBucket)} />
                </div>
              </Link>
            ))}
          </div>
        </section>
      </div>
    </div>
  );
}
