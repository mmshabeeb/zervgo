import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Send } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { StatusBadge } from '../../components/StatusBadge';

export function SupportPage() {
  const { user, can } = useAuth();
  const qc = useQueryClient();

  const { data: tickets = [] } = useQuery({
    queryKey: ['admin-tickets', user?.role],
    queryFn: () => adminApi.getTickets(user!.role),
    enabled: Boolean(user),
  });

  const [selectedId, setSelectedId] = useState<string>('');
  const [reply, setReply] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    if (!selectedId && tickets.length > 0) setSelectedId(tickets[0].id);
  }, [tickets, selectedId]);

  const activeTicket = tickets.find((t) => t.id === selectedId) ?? tickets[0];

  const replyMut = useMutation({
    mutationFn: () => adminApi.replyTicket(user!.role, user!.name, activeTicket!.id, reply),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-tickets'] });
      setReply('');
    },
  });

  const escalateMut = useMutation({
    mutationFn: () => adminApi.escalateTicket(user!.role, user!.name, activeTicket!.id),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-tickets'] });
      setNotice('Ticket escalated to Admin role.');
    },
  });

  const handleSend = (e: React.FormEvent) => {
    e.preventDefault();
    if (!reply.trim() || !activeTicket) return;
    replyMut.mutate();
  };

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-[24px] font-extrabold">Support</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            24/7 tickets from customers and workers.
          </p>
        </div>
      </div>

      {notice && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-info)', color: 'var(--zg-info)' }}>
          <span>{notice}</span>
          <button type="button" onClick={() => setNotice('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        {/* Left Queue */}
        <div className="lg:col-span-4 space-y-2.5">
          {tickets.map((t) => {
            const isSelected = activeTicket?.id === t.id;
            return (
              <button
                key={t.id}
                type="button"
                onClick={() => setSelectedId(t.id)}
                className="zg-card w-full text-left p-4 transition-colors"
                style={{
                  borderColor: isSelected ? 'var(--zg-red)' : 'var(--zg-line)',
                }}
              >
                <div className="flex items-center justify-between gap-2 mb-1">
                  <span className="text-[12.5px] font-extrabold">{t.id}</span>
                  <StatusBadge
                    label={t.status}
                    tone={t.status === 'Open' ? 'danger' : t.status === 'In progress' ? 'warning' : 'success'}
                  />
                </div>
                <p className="text-[13.5px] font-bold">{t.subject}</p>
                <p className="text-[12px] mt-0.5" style={{ color: 'var(--zg-text-muted)' }}>
                  {t.requesterType} · {t.priority} priority · {t.slaRemainingLabel}
                </p>
              </button>
            );
          })}
        </div>

        {/* Right Conversation */}
        {activeTicket && (
          <section className="lg:col-span-8 zg-card p-5 flex flex-col min-h-[460px]">
            <div className="flex flex-wrap items-center justify-between gap-3 pb-4 border-b" style={{ borderColor: 'var(--zg-line)' }}>
              <div>
                <h2 className="text-[15.5px] font-extrabold">
                  {activeTicket.id} · {activeTicket.subject}
                </h2>
                <p className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
                  {activeTicket.requesterName} {activeTicket.orderId ? `· Order ${activeTicket.orderId}` : ''}
                </p>
              </div>
              <div className="flex items-center gap-2">
                {can('orders_cancel_refund') && activeTicket.orderId && (
                  <button
                    type="button"
                    onClick={() => setNotice(`Issued ₹500 quick refund for ${activeTicket.orderId} (within support limit).`)}
                    className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                    style={{ minHeight: 32 }}
                  >
                    Issue refund
                  </button>
                )}
                <button
                  type="button"
                  onClick={() => escalateMut.mutate()}
                  className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                  style={{ minHeight: 32 }}
                >
                  Escalate
                </button>
              </div>
            </div>

            <div className="flex-1 py-4 space-y-3 overflow-y-auto">
              {activeTicket.messages.map((m) => (
                <div
                  key={m.id}
                  className={`flex ${m.sender === 'agent' ? 'justify-end' : 'justify-start'}`}
                >
                  <div
                    className="max-w-md px-4 py-2.5 rounded-2xl text-[13px]"
                    style={{
                      backgroundColor: m.sender === 'agent' ? 'var(--zg-red)' : 'var(--zg-surface-muted)',
                      color: m.sender === 'agent' ? '#FFFFFF' : 'var(--zg-text)',
                    }}
                  >
                    <p>{m.body}</p>
                    <p className="text-[10.5px] opacity-75 mt-1">{m.at}</p>
                  </div>
                </div>
              ))}
            </div>

            <form onSubmit={handleSend} className="pt-3 border-t flex items-center gap-2.5" style={{ borderColor: 'var(--zg-line)' }}>
              <input
                value={reply}
                onChange={(e) => setReply(e.target.value)}
                placeholder="Write a reply"
                className="zg-input flex-1 px-3.5 py-2.5 text-[13.5px]"
              />
              <button type="submit" disabled={!reply.trim()} className="zg-btn-primary px-4 py-2.5 text-[13px] inline-flex items-center gap-1.5">
                <Send className="w-3.5 h-3.5" /> Send
              </button>
            </form>
          </section>
        )}
      </div>
    </div>
  );
}
