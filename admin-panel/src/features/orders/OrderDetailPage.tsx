import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { Check, MessageSquare, Phone, ShieldAlert } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { Modal } from '../../components/Modal';
import { orderBucketLabel, orderTone, StatusBadge } from '../../components/StatusBadge';
import { formatInr, getInitials } from '../../utils/format';

export function OrderDetailPage() {
  const { id = '' } = useParams();
  const { user, can } = useAuth();
  const qc = useQueryClient();

  const [reassignOpen, setReassignOpen] = useState(false);
  const [refundOpen, setRefundOpen] = useState(false);
  const [cancelOpen, setCancelOpen] = useState(false);
  const [selectedWorkerId, setSelectedWorkerId] = useState('');
  const [refundRupees, setRefundRupees] = useState('947');
  const [reason, setReason] = useState('');
  const [feedback, setFeedback] = useState('');

  const { data: order, isLoading } = useQuery({
    queryKey: ['admin-order', id, user?.role],
    queryFn: () => adminApi.getOrderById(user!.role, id),
    enabled: Boolean(user && id),
  });

  const { data: workersData } = useQuery({
    queryKey: ['admin-workers-approved', user?.role],
    queryFn: () => adminApi.getWorkers(user!.role, { bucket: 'approved' }),
    enabled: Boolean(user && can('workers')),
  });

  const reassignMut = useMutation({
    mutationFn: () => adminApi.reassignOrder(user!.role, user!.name, id, selectedWorkerId),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-order', id] });
      qc.invalidateQueries({ queryKey: ['admin-orders'] });
      setReassignOpen(false);
      setFeedback('Worker reassigned; both partners and customer notified.');
    },
  });

  const refundMut = useMutation({
    mutationFn: () => adminApi.refundOrder(user!.role, user!.name, id, Math.round(Number(refundRupees) * 100), reason),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-order', id] });
      setRefundOpen(false);
      setReason('');
      setFeedback('Refund issued via gateway and logged in audit trail.');
    },
  });

  const cancelMut = useMutation({
    mutationFn: () => adminApi.cancelOrder(user!.role, user!.name, id, reason),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-order', id] });
      qc.invalidateQueries({ queryKey: ['admin-orders'] });
      setCancelOpen(false);
      setReason('');
      setFeedback('Order cancelled and cancellation policy applied.');
    },
  });

  if (isLoading || !order) {
    return <div className="p-8 text-[14px]" style={{ color: 'var(--zg-text-secondary)' }}>Loading order {id}...</div>;
  }

  const isCompletedOrCancelled = order.uiBucket === 'completed' || order.uiBucket === 'cancelled';

  return (
    <div className="space-y-5">
      {/* Breadcrumb & Header */}
      <div>
        <div className="text-[12.5px] mb-1" style={{ color: 'var(--zg-text-muted)' }}>
          <Link to="/orders" className="hover:underline">Orders</Link> / {order.id}
        </div>
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <h1 className="text-[24px] font-extrabold">Order {order.id}</h1>
            <div className="flex flex-wrap items-center gap-2.5 mt-1 text-[13px]" style={{ color: 'var(--zg-text-secondary)' }}>
              <span>{order.serviceName} · {order.durationLabel} · {order.scheduleLabel}</span>
              <StatusBadge label={orderBucketLabel(order.uiBucket)} tone={orderTone(order.uiBucket)} />
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-2.5">
            {can('orders_assign') && (
              <button
                type="button"
                disabled={isCompletedOrCancelled}
                onClick={() => {
                  setSelectedWorkerId(workersData?.items[0]?.id ?? '');
                  setReassignOpen(true);
                }}
                className="zg-btn-secondary px-4 py-2 text-[13px]"
              >
                Reassign worker
              </button>
            )}
            {can('orders_cancel_refund') && (
              <>
                <button
                  type="button"
                  onClick={() => {
                    setRefundRupees(String(Math.round(order.totalPaise / 100)));
                    setRefundOpen(true);
                  }}
                  className="zg-btn-secondary px-4 py-2 text-[13px]"
                >
                  Issue refund
                </button>
                <button
                  type="button"
                  disabled={isCompletedOrCancelled}
                  onClick={() => setCancelOpen(true)}
                  className="zg-btn-destructive px-4 py-2 text-[13px]"
                >
                  Cancel order
                </button>
              </>
            )}
          </div>
        </div>
      </div>

      {feedback && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-success)', color: 'var(--zg-success)' }}>
          <span>{feedback}</span>
          <button type="button" onClick={() => setFeedback('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        {/* Left: 6-stage timeline + Notes/Address */}
        <div className="lg:col-span-7 space-y-5">
          <section className="zg-card p-5">
            <h2 className="text-[15px] font-extrabold mb-4">Order progress (6 stages)</h2>
            <ol className="space-y-4">
              {order.events.map((ev) => (
                <li key={ev.stage} className="flex items-start gap-3.5">
                  <span
                    className="w-7 h-7 rounded-full flex items-center justify-center shrink-0 text-white text-[12px] font-bold"
                    style={{
                      backgroundColor:
                        ev.state === 'done'
                          ? 'var(--zg-success)'
                          : ev.state === 'current'
                          ? 'var(--zg-red)'
                          : 'var(--zg-line)',
                      color: ev.state === 'pending' ? 'var(--zg-text-muted)' : '#FFFFFF',
                    }}
                  >
                    {ev.state === 'done' ? <Check className="w-4 h-4" /> : ev.stage}
                  </span>
                  <div>
                    <p className="text-[13.5px] font-bold">{ev.title}</p>
                    <p className="text-[12.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
                      {ev.subtitle}
                    </p>
                  </div>
                </li>
              ))}
            </ol>
          </section>

          <section className="zg-card p-5 space-y-3">
            <div>
              <h3 className="text-[13px] font-extrabold">Customer notes</h3>
              <p className="text-[13.5px] mt-1" style={{ color: 'var(--zg-text-secondary)' }}>
                {order.notes || 'No special notes provided.'}
              </p>
            </div>
            <div>
              <h3 className="text-[13px] font-extrabold">Address</h3>
              <p className="text-[13.5px] mt-1" style={{ color: 'var(--zg-text-secondary)' }}>
                {order.address}
              </p>
            </div>
          </section>
        </div>

        {/* Right: Customer, Worker, Payment, Service OTP status */}
        <div className="lg:col-span-5 space-y-4">
          <section className="zg-card p-4">
            <p className="text-[11px] font-bold uppercase tracking-wider mb-3" style={{ color: 'var(--zg-text-muted)' }}>
              CUSTOMER
            </p>
            <div className="flex items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <span className="w-10 h-10 rounded-full flex items-center justify-center text-white text-[12.5px] font-extrabold" style={{ backgroundColor: '#0E2E66' }}>
                  {getInitials(order.customerName)}
                </span>
                <div>
                  <p className="text-[13.5px] font-bold">{order.customerName}</p>
                  <p className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
                    {order.customerPhone} · {order.customerTotalOrders} orders
                  </p>
                </div>
              </div>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setFeedback(`Initiated masked call to ${order.customerName}.`)}
                  className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center gap-1"
                  style={{ minHeight: 32 }}
                >
                  <Phone className="w-3.5 h-3.5" /> Call
                </button>
                <button
                  type="button"
                  onClick={() => setFeedback(`Opened masked support chat with ${order.customerName}.`)}
                  className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center gap-1"
                  style={{ minHeight: 32 }}
                >
                  <MessageSquare className="w-3.5 h-3.5" /> Chat
                </button>
              </div>
            </div>
          </section>

          <section className="zg-card p-4">
            <p className="text-[11px] font-bold uppercase tracking-wider mb-3" style={{ color: 'var(--zg-text-muted)' }}>
              WORKER
            </p>
            {order.workerName ? (
              <div className="flex items-center justify-between gap-3">
                <div className="flex items-center gap-3">
                  <span className="w-10 h-10 rounded-full flex items-center justify-center text-white text-[12.5px] font-extrabold" style={{ backgroundColor: '#072048' }}>
                    {getInitials(order.workerName)}
                  </span>
                  <div>
                    <p className="text-[13.5px] font-bold">{order.workerName}</p>
                    <p className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
                      {order.workerCategoryLabel ?? order.serviceName} · {order.workerRating ?? 4.8} · ID Verified
                    </p>
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => setFeedback(`Initiated masked call to ${order.workerName}.`)}
                    className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center gap-1"
                    style={{ minHeight: 32 }}
                  >
                    <Phone className="w-3.5 h-3.5" /> Call
                  </button>
                  <button
                    type="button"
                    onClick={() => setFeedback(`Opened chat with ${order.workerName}.`)}
                    className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center gap-1"
                    style={{ minHeight: 32 }}
                  >
                    <MessageSquare className="w-3.5 h-3.5" /> Chat
                  </button>
                </div>
              </div>
            ) : (
              <div className="flex items-center justify-between">
                <StatusBadge label="Unassigned" tone="warning" />
                {can('orders_assign') && (
                  <button type="button" onClick={() => setReassignOpen(true)} className="zg-btn-primary px-3 py-1.5 text-[12px]" style={{ minHeight: 32 }}>
                    Assign worker
                  </button>
                )}
              </div>
            )}
          </section>

          <section className="zg-card p-5 space-y-2.5">
            <h3 className="text-[14px] font-extrabold">Payment</h3>
            <div className="flex justify-between text-[13px]" style={{ color: 'var(--zg-text-secondary)' }}>
              <span>{order.units} hrs × {formatInr(order.unitRatePaise)}</span>
              <span>{formatInr(order.subtotalPaise)}</span>
            </div>
            {order.promoDiscountPaise > 0 && (
              <div className="flex justify-between text-[13px]" style={{ color: 'var(--zg-text-secondary)' }}>
                <span>Promo {order.promoCode}</span>
                <span>−{formatInr(order.promoDiscountPaise)}</span>
              </div>
            )}
            <hr style={{ borderColor: 'var(--zg-line)' }} />
            <div className="flex justify-between text-[14.5px] font-extrabold">
              <span>Total {order.paymentStatus === 'paid' ? 'paid' : 'due'}</span>
              <span>{formatInr(order.totalPaise)}</span>
            </div>
            <div className="pt-1">
              <StatusBadge
                label={`${order.paymentStatus === 'refunded' ? 'Refunded' : order.paymentStatus === 'paid' ? 'Paid' : 'Pending'} · ${order.paymentMethod.toUpperCase().replace(/_/g, ' ')}`}
                tone={order.paymentStatus === 'paid' ? 'success' : order.paymentStatus === 'refunded' ? 'danger' : 'warning'}
              />
            </div>
          </section>

          <section className="zg-card p-4 flex items-center justify-between gap-3">
            <div>
              <h3 className="text-[13.5px] font-extrabold flex items-center gap-1.5">
                <ShieldAlert className="w-4 h-4" style={{ color: 'var(--zg-warning)' }} />
                Service OTP
              </h3>
              <p className="text-[12px] mt-0.5" style={{ color: 'var(--zg-text-muted)' }}>
                Customer shares it on arrival to start work (value hidden from admin)
              </p>
            </div>
            <StatusBadge label={order.otpVerified ? 'Verified' : 'Not yet verified'} tone={order.otpVerified ? 'success' : 'warning'} />
          </section>
        </div>
      </div>

      {/* Reassign Modal */}
      <Modal open={reassignOpen} onClose={() => setReassignOpen(false)} title="Reassign worker" subtitle="Old partner receives no strike when reassigned by admin (BR-ADM-02).">
        <div className="space-y-4">
          <select
            value={selectedWorkerId}
            onChange={(e) => setSelectedWorkerId(e.target.value)}
            className="zg-input w-full px-3.5 py-2.5 text-[13.5px]"
          >
            {workersData?.items.map((w) => (
              <option key={w.id} value={w.id}>
                {w.name} · {w.primarySkill} ({w.city})
              </option>
            ))}
          </select>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setReassignOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button type="button" onClick={() => reassignMut.mutate()} disabled={!selectedWorkerId} className="zg-btn-primary px-4 py-2 text-[13px]">Confirm reassign</button>
          </div>
        </div>
      </Modal>

      {/* Refund Modal */}
      <Modal open={refundOpen} onClose={() => setRefundOpen(false)} title="Issue refund" subtitle="Refunds are processed back to the original payment method.">
        <div className="space-y-3">
          <div>
            <label className="block text-[12px] font-bold mb-1">Amount (INR)</label>
            <input type="number" min={1} value={refundRupees} onChange={(e) => setRefundRupees(e.target.value)} className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Reason (required)</label>
            <input value={reason} onChange={(e) => setReason(e.target.value)} placeholder="e.g. Service quality issue" className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setRefundOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button type="button" disabled={!reason.trim()} onClick={() => refundMut.mutate()} className="zg-btn-primary px-4 py-2 text-[13px]">Process refund</button>
          </div>
        </div>
      </Modal>

      {/* Cancel Modal */}
      <Modal open={cancelOpen} onClose={() => setCancelOpen(false)} title="Cancel order" subtitle="Applies cancellation and refund policy.">
        <div className="space-y-3">
          <div>
            <label className="block text-[12px] font-bold mb-1">Reason (required)</label>
            <input value={reason} onChange={(e) => setReason(e.target.value)} placeholder="e.g. Customer requested cancellation" className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setCancelOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Keep order</button>
            <button type="button" disabled={!reason.trim()} onClick={() => cancelMut.mutate()} className="zg-btn-destructive px-4 py-2 text-[13px]">Confirm cancel</button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
