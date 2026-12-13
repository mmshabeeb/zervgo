import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Check, Minus, Plus } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { PERMISSION_MATRIX_ROWS, roleLabel } from '../../auth/permissions';
import { Modal } from '../../components/Modal';
import { TablePageSkeleton } from '../../components/Skeleton';
import { StatusBadge } from '../../components/StatusBadge';
import { useToast } from '../../components/ToastProvider';
import type { AdminRole, TeamMember } from '../../types/admin';
import { getInitials } from '../../utils/format';

export function TeamPage() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const toast = useToast();

  const [inviteOpen, setInviteOpen] = useState(false);
  const [editTarget, setEditTarget] = useState<TeamMember | null>(null);
  const [editRole, setEditRole] = useState<AdminRole>('admin');
  const [inviteForm, setInviteForm] = useState({ name: '', email: '', phone: '+91 ', role: 'support' as AdminRole });
  const [error, setError] = useState('');

  const { data: team = [], isLoading } = useQuery({
    queryKey: ['admin-team', user?.role],
    queryFn: () => adminApi.getTeam(user!.role),
    enabled: Boolean(user),
  });

  const { data: auditLogs = [] } = useQuery({
    queryKey: ['admin-audit', user?.role],
    queryFn: () => adminApi.getAuditLogs(user!.role),
    enabled: Boolean(user),
  });

  const inviteMut = useMutation({
    mutationFn: () => adminApi.inviteTeamMember(user!.role, user!.name, inviteForm),
    onSuccess: (member) => {
      qc.invalidateQueries({ queryKey: ['admin-team'] });
      qc.invalidateQueries({ queryKey: ['admin-audit'] });
      setInviteOpen(false);
      setInviteForm({ name: '', email: '', phone: '+91 ', role: 'support' });
      setError('');
      toast.success(`Invitation sent to ${member.email}.`);
    },
    onError: (err: Error) => setError(err.message),
  });

  const roleMut = useMutation({
    mutationFn: () => adminApi.updateMemberRole(user!.role, user!.name, editTarget!.id, editRole),
    onSuccess: (member) => {
      qc.invalidateQueries({ queryKey: ['admin-team'] });
      qc.invalidateQueries({ queryKey: ['admin-audit'] });
      setEditTarget(null);
      setError('');
      toast.success(`Updated ${member.name}'s role to ${roleLabel(member.role)}.`);
    },
    onError: (err: Error) => setError(err.message),
  });

  if (isLoading && team.length === 0) {
    return <TablePageSkeleton rows={4} />;
  }

  const handleInvite = (e: React.FormEvent) => {
    e.preventDefault();
    inviteMut.mutate();
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Team</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Admin users and what each role can do.
          </p>
        </div>
        <button type="button" onClick={() => setInviteOpen(true)} className="zg-btn-primary px-4 py-2 text-[13px] inline-flex items-center gap-2 self-start">
          <Plus className="w-4 h-4" /> Invite member
        </button>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        {/* Members Table */}
        <div className="lg:col-span-7 zg-card overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                <th className="py-3.5 px-4">Member</th>
                <th className="py-3.5 px-4">Role</th>
                <th className="py-3.5 px-4">Last active</th>
                <th className="py-3.5 px-4">Status</th>
                <th className="py-3.5 px-4 text-right">Edit</th>
              </tr>
            </thead>
            <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
              {team.map((m) => (
                <tr key={m.id} style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-3.5 px-4">
                    <div className="flex items-center gap-3">
                      <span className="w-9 h-9 rounded-full flex items-center justify-center text-white text-[12px] font-extrabold shrink-0" style={{ backgroundColor: '#072048' }}>
                        {getInitials(m.name)}
                      </span>
                      <div>
                        <p className="font-bold">{m.name}</p>
                        <p className="text-[11.5px]" style={{ color: 'var(--zg-text-muted)' }}>{m.email}</p>
                      </div>
                    </div>
                  </td>
                  <td className="py-3.5 px-4 font-semibold">{roleLabel(m.role)}</td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>{m.lastActive}</td>
                  <td className="py-3.5 px-4">
                    <StatusBadge label={m.status} tone={m.status === 'Active' ? 'success' : 'warning'} />
                  </td>
                  <td className="py-3.5 px-4 text-right">
                    <button
                      type="button"
                      onClick={() => {
                        setEditTarget(m);
                        setEditRole(m.role);
                        setError('');
                      }}
                      className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                      style={{ minHeight: 32 }}
                    >
                      Edit
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Roles & Permissions Matrix */}
        <section className="lg:col-span-5 zg-card p-5 overflow-x-auto">
          <h2 className="text-[15px] font-extrabold mb-3">Roles and permissions</h2>
          <table className="w-full text-left border-collapse text-[12.5px]">
            <thead>
              <tr className="border-b" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                <th className="py-2 pr-2 font-bold">Module</th>
                <th className="py-2 px-2 text-center font-bold">Owner</th>
                <th className="py-2 px-2 text-center font-bold">Admin</th>
                <th className="py-2 px-2 text-center font-bold">Support</th>
                <th className="py-2 px-2 text-center font-bold">Finance</th>
              </tr>
            </thead>
            <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
              {PERMISSION_MATRIX_ROWS.map((row) => (
                <tr key={row.label} style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-2.5 pr-2 font-semibold">{row.label}</td>
                  {([row.owner, row.admin, row.support, row.finance] as const).map((ok, i) => (
                    <td key={i} className="py-2.5 px-2 text-center">
                      {ok ? (
                        <Check className="w-4 h-4 inline" style={{ color: 'var(--zg-success)' }} />
                      ) : (
                        <Minus className="w-4 h-4 inline" style={{ color: 'var(--zg-text-muted)' }} />
                      )}
                    </td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </section>
      </div>

      {/* Append-only Audit Log (Owner view per BR-ADM-05) */}
      <section className="zg-card overflow-x-auto">
        <div className="px-5 py-4 border-b" style={{ borderColor: 'var(--zg-line)' }}>
          <h2 className="text-[15px] font-extrabold">Audit log (append-only)</h2>
        </div>
        <table className="w-full text-left border-collapse text-[12.5px]">
          <thead>
            <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
              <th className="py-3 px-4">Actor</th>
              <th className="py-3 px-4">Action</th>
              <th className="py-3 px-4">Entity</th>
              <th className="py-3 px-4">Before → After</th>
              <th className="py-3 px-4">Time</th>
            </tr>
          </thead>
          <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {auditLogs.map((a) => (
              <tr key={a.id} style={{ borderColor: 'var(--zg-line)' }}>
                <td className="py-2.5 px-4 font-bold">{a.actor} ({roleLabel(a.actorRole)})</td>
                <td className="py-2.5 px-4 font-mono">{a.action}</td>
                <td className="py-2.5 px-4">{a.entity}</td>
                <td className="py-2.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>
                  {a.before} → <strong className="text-[var(--zg-text)]">{a.after}</strong>
                </td>
                <td className="py-2.5 px-4" style={{ color: 'var(--zg-text-muted)' }}>{a.at}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </section>

      {/* Invite Modal */}
      <Modal open={inviteOpen} onClose={() => setInviteOpen(false)} title="Invite member" subtitle="Invitations are sent by email with a one-time link and require 2FA setup.">
        <form onSubmit={handleInvite} className="space-y-3.5">
          <div>
            <label className="block text-[12px] font-bold mb-1">Full name</label>
            <input required value={inviteForm.name} onChange={(e) => setInviteForm({ ...inviteForm, name: e.target.value })} className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Work email</label>
            <input required type="email" value={inviteForm.email} onChange={(e) => setInviteForm({ ...inviteForm, email: e.target.value })} className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Role</label>
            <select value={inviteForm.role} onChange={(e) => setInviteForm({ ...inviteForm, role: e.target.value as AdminRole })} className="zg-input w-full px-3 py-2 text-[13.5px]">
              <option value="admin">Admin</option>
              <option value="support">Support</option>
              <option value="finance">Finance</option>
              <option value="owner">Owner</option>
            </select>
          </div>
          {error && <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-danger)' }}>{error}</p>}
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setInviteOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button type="submit" className="zg-btn-primary px-4 py-2 text-[13px]">Send invite</button>
          </div>
        </form>
      </Modal>

      {/* Edit Role Modal */}
      <Modal open={Boolean(editTarget)} onClose={() => setEditTarget(null)} title={`Edit ${editTarget?.name}`} subtitle="Cannot remove or demote the last Owner.">
        <div className="space-y-3.5">
          <select value={editRole} onChange={(e) => setEditRole(e.target.value as AdminRole)} className="zg-input w-full px-3 py-2 text-[13.5px]">
            <option value="owner">Owner</option>
            <option value="admin">Admin</option>
            <option value="support">Support</option>
            <option value="finance">Finance</option>
          </select>
          {error && <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-danger)' }}>{error}</p>}
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setEditTarget(null)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button type="button" onClick={() => roleMut.mutate()} className="zg-btn-primary px-4 py-2 text-[13px]">Save role</button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
