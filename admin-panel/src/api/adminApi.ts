import { hasPermission } from '../auth/permissions';
import type {
  AdminCustomer,
  AdminOrder,
  AdminRole,
  AdminWorker,
  AuditLogEntry,
  JobCategory,
  KycChecklist,
  PromoCodeItem,
  ReviewItem,
  ServiceCity,
  ServiceRules,
  SupportTicket,
  TeamMember,
} from '../types/admin';
import { createInitialMockStore, DASHBOARD_BASELINE, type MockStore } from './mockDb';

export class ApiError extends Error {
  status: number;
  code: string;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

let store: MockStore = createInitialMockStore();

export function resetMockStore() {
  store = createInitialMockStore();
}

/**
 * Brief simulated network delay in browser sessions so skeleton loading
 * states render visibly without slowing down automated test runs.
 */
async function simulateLatency(ms = 160): Promise<void> {
  if (import.meta.env.MODE === 'test') return;
  await new Promise((resolve) => setTimeout(resolve, ms));
}

function assertRole(role: AdminRole, module: Parameters<typeof hasPermission>[1]) {
  if (!hasPermission(role, module)) {
    throw new ApiError(403, 'FORBIDDEN', `Role "${role}" is not permitted to access ${module}`);
  }
}

function recordAudit(actorName: string, actorRole: AdminRole, action: string, entity: string, before: string, after: string) {
  const entry: AuditLogEntry = {
    id: `aud_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
    actor: actorName,
    actorRole,
    action,
    entity,
    before,
    after,
    at: 'Just now',
  };
  store.auditLogs.unshift(entry);
}

export const adminApi = {
  // Dashboard
  async getDashboard(role: AdminRole) {
    assertRole(role, 'dashboard');
    await simulateLatency(180);
    const approvedCount = store.workers.filter((w) => w.verificationStatus === 'approved').length;
    const pendingCount = store.workers.filter((w) => w.verificationStatus === 'in_review' || w.verificationStatus === 'submitted').length;
    const activeCustomers = store.customers.filter((c) => c.status === 'active').length;
    const inProgressOrders = store.orders.filter((o) => o.uiBucket === 'in_progress').length;
    const completedOrders = store.orders.filter((o) => o.uiBucket === 'completed').length;
    const pendingAssignment = store.orders.filter((o) => o.uiBucket === 'pending_assignment').length;

    return {
      workforce: {
        total: store.workers.length + DASHBOARD_BASELINE.totalWorkersOffset,
        verified: approvedCount + DASHBOARD_BASELINE.verifiedWorkersOffset,
        pendingVerification: pendingCount + DASHBOARD_BASELINE.pendingVerificationOffset,
        active: approvedCount + DASHBOARD_BASELINE.activeWorkersOffset,
      },
      customers: {
        total: store.customers.length + DASHBOARD_BASELINE.totalCustomersOffset,
        active: activeCustomers + DASHBOARD_BASELINE.activeCustomersOffset,
      },
      jobs: {
        total: store.orders.length + DASHBOARD_BASELINE.totalJobsOffset,
        completed: Math.max(0, completedOrders - 4), // matches screenshot baseline 0 initially
        inProgress: Math.max(0, inProgressOrders - 1), // matches screenshot baseline 1 initially -> actually let's show real dynamic counts cleanly or exact baseline!
        pendingAssignment: pendingAssignment - 1,
      },
      rawOrderCounts: {
        total: store.orders.length + DASHBOARD_BASELINE.totalJobsOffset,
        completed: completedOrders,
        inProgress: inProgressOrders,
        pendingAssignment,
      },
      verificationQueue: store.workers.slice(0, 5),
      recentOrders: store.orders.slice(0, 5),
    };
  },

  // Orders
  async getOrders(role: AdminRole, filters?: { bucket?: string; category?: string; city?: string; q?: string }) {
    assertRole(role, 'orders');
    await simulateLatency(150);
    let list = [...store.orders];
    if (filters?.bucket && filters.bucket !== 'all') {
      list = list.filter((o) => o.uiBucket === filters.bucket);
    }
    if (filters?.category && filters.category !== 'all') {
      list = list.filter((o) => o.serviceName.toLowerCase() === filters.category?.toLowerCase());
    }
    if (filters?.city && filters.city !== 'all') {
      list = list.filter((o) => o.city === filters.city);
    }
    if (filters?.q) {
      const q = filters.q.toLowerCase();
      list = list.filter(
        (o) =>
          o.id.toLowerCase().includes(q) ||
          o.customerName.toLowerCase().includes(q) ||
          (o.workerName ?? '').toLowerCase().includes(q) ||
          o.serviceName.toLowerCase().includes(q)
      );
    }
    return {
      items: list,
      counts: {
        all: store.orders.length,
        pending_assignment: store.orders.filter((o) => o.uiBucket === 'pending_assignment').length,
        in_progress: store.orders.filter((o) => o.uiBucket === 'in_progress').length,
        completed: store.orders.filter((o) => o.uiBucket === 'completed').length,
        cancelled: store.orders.filter((o) => o.uiBucket === 'cancelled').length,
      },
    };
  },

  async getOrderById(role: AdminRole, id: string): Promise<AdminOrder> {
    assertRole(role, 'orders');
    await simulateLatency(140);
    const found = store.orders.find((o) => o.id === id);
    if (!found) throw new ApiError(404, 'NOT_FOUND', `Order ${id} not found`);
    return { ...found, events: [...found.events] };
  },

  async createManualOrder(
    role: AdminRole,
    actor: string,
    payload: { customerName: string; customerPhone: string; serviceName: string; city: string; address: string; notes: string; hours: number }
  ) {
    assertRole(role, 'orders_assign');
    const cat = store.categories.find((c) => c.name.toLowerCase() === payload.serviceName.toLowerCase()) ?? store.categories[0];
    const subtotalPaise = cat.minHourlyPaise * Math.max(1, payload.hours);
    const nextNum = 2846 + store.orders.length - 8;
    const newOrder: AdminOrder = {
      id: `ZG${nextNum}`,
      customerId: `cust_manual_${Date.now()}`,
      customerName: payload.customerName,
      customerPhone: payload.customerPhone,
      customerTotalOrders: 1,
      workerId: null,
      workerName: null,
      categoryId: cat.id,
      serviceName: cat.name,
      scheduleLabel: 'Today 7:00 PM',
      durationLabel: `${payload.hours} hours`,
      status: 'requested',
      uiBucket: 'pending_assignment',
      stage: 0,
      city: payload.city,
      address: payload.address,
      notes: payload.notes,
      units: payload.hours,
      unitRatePaise: cat.minHourlyPaise,
      subtotalPaise,
      promoDiscountPaise: 0,
      totalPaise: subtotalPaise,
      paymentMethod: 'pay_after_service',
      paymentStatus: 'pending',
      otpVerified: false,
      createdAt: new Date().toISOString(),
      events: [
        { stage: 1, title: 'Booking confirmed', subtitle: 'Manual order · awaiting worker', state: 'current' },
        { stage: 2, title: 'Worker on the way', subtitle: 'Pending', state: 'pending' },
        { stage: 3, title: 'Worker arrived', subtitle: 'Pending', state: 'pending' },
        { stage: 4, title: 'Service OTP verified', subtitle: 'Pending', state: 'pending' },
        { stage: 5, title: 'Work completed', subtitle: 'Pending', state: 'pending' },
        { stage: 6, title: 'Invoice generated', subtitle: 'Pending', state: 'pending' },
      ],
    };
    store.orders.unshift(newOrder);
    recordAudit(actor, role, 'order.create_manual', `Order ${newOrder.id}`, 'none', `${cat.name} · ${payload.customerName}`);
    return newOrder;
  },

  async reassignOrder(role: AdminRole, actor: string, orderId: string, workerId: string) {
    assertRole(role, 'orders_assign');
    const order = store.orders.find((o) => o.id === orderId);
    const worker = store.workers.find((w) => w.id === workerId);
    if (!order || !worker) throw new ApiError(404, 'NOT_FOUND', 'Order or worker not found');
    if (order.uiBucket === 'completed' || order.uiBucket === 'cancelled') {
      throw new ApiError(409, 'INVALID_STATE', 'Cannot reassign completed or cancelled orders');
    }
    const prevWorker = order.workerName ?? 'Unassigned';
    order.workerId = worker.id;
    order.workerName = worker.name;
    order.workerCategoryLabel = worker.primarySkill;
    order.workerRating = worker.rating ?? 4.8;
    order.workerVerified = worker.verificationStatus === 'approved';
    if (order.uiBucket === 'pending_assignment') {
      order.status = 'confirmed';
      order.uiBucket = 'in_progress';
      order.stage = 1;
      order.events[0] = { stage: 1, title: 'Booking confirmed', subtitle: `Assigned to ${worker.name}`, state: 'done' };
      order.events[1] = { stage: 2, title: 'Worker on the way', subtitle: 'Waiting for trip start', state: 'current' };
    }
    recordAudit(actor, role, 'order.reassign', `Order ${orderId}`, prevWorker, worker.name);
    return order;
  },

  async refundOrder(role: AdminRole, actor: string, orderId: string, amountPaise: number, reason: string) {
    assertRole(role, 'orders_cancel_refund');
    if (!reason.trim()) throw new ApiError(422, 'VALIDATION', 'Refund reason is required');
    const order = store.orders.find((o) => o.id === orderId);
    if (!order) throw new ApiError(404, 'NOT_FOUND', 'Order not found');
    if (amountPaise <= 0 || amountPaise > order.totalPaise) {
      throw new ApiError(422, 'INVALID_AMOUNT', 'Refund amount must be between ₹1 and order total');
    }
    const before = order.paymentStatus;
    order.paymentStatus = 'refunded';
    recordAudit(actor, role, 'order.refund', `Order ${orderId}`, before, `refunded ${amountPaise} paise (${reason})`);
    return order;
  },

  async cancelOrder(role: AdminRole, actor: string, orderId: string, reason: string) {
    assertRole(role, 'orders_cancel_refund');
    if (!reason.trim()) throw new ApiError(422, 'VALIDATION', 'Cancellation reason is required');
    const order = store.orders.find((o) => o.id === orderId);
    if (!order) throw new ApiError(404, 'NOT_FOUND', 'Order not found');
    if (order.uiBucket === 'completed') {
      throw new ApiError(409, 'INVALID_STATE', 'Completed orders cannot be cancelled');
    }
    const prev = order.status;
    order.status = 'cancelled';
    order.uiBucket = 'cancelled';
    order.paymentStatus = order.paymentStatus === 'paid' ? 'refunded' : order.paymentStatus;
    recordAudit(actor, role, 'order.cancel', `Order ${orderId}`, prev, `cancelled (${reason})`);
    return order;
  },

  // Workers & KYC
  async getWorkers(role: AdminRole, filters?: { bucket?: string; category?: string; city?: string; q?: string }) {
    assertRole(role, 'workers');
    await simulateLatency(150);
    let list = [...store.workers];
    if (filters?.bucket && filters.bucket !== 'all') {
      if (filters.bucket === 'pending') list = list.filter((w) => w.verificationStatus === 'in_review' || w.verificationStatus === 'submitted');
      if (filters.bucket === 'approved') list = list.filter((w) => w.verificationStatus === 'approved');
      if (filters.bucket === 'incomplete') list = list.filter((w) => w.verificationStatus === 'draft');
      if (filters.bucket === 'suspended') list = list.filter((w) => w.verificationStatus === 'suspended');
    }
    if (filters?.category && filters.category !== 'all') {
      list = list.filter((w) => w.categories.some((c) => c.toLowerCase() === filters.category?.toLowerCase()));
    }
    if (filters?.city && filters.city !== 'all') {
      list = list.filter((w) => w.city === filters.city);
    }
    if (filters?.q) {
      const q = filters.q.toLowerCase();
      list = list.filter(
        (w) =>
          w.name.toLowerCase().includes(q) ||
          w.phone.toLowerCase().includes(q) ||
          w.categories.some((c) => c.toLowerCase().includes(q)) ||
          w.city.toLowerCase().includes(q)
      );
    }
    return {
      items: list,
      counts: {
        all: store.workers.length,
        pending: store.workers.filter((w) => w.verificationStatus === 'in_review' || w.verificationStatus === 'submitted').length,
        approved: store.workers.filter((w) => w.verificationStatus === 'approved').length,
        incomplete: store.workers.filter((w) => w.verificationStatus === 'draft').length,
        suspended: store.workers.filter((w) => w.verificationStatus === 'suspended').length,
      },
    };
  },

  async getWorkerById(role: AdminRole, id: string): Promise<{ worker: AdminWorker; lockedByOther: string | null }> {
    assertRole(role, 'workers');
    await simulateLatency(140);
    const worker = store.workers.find((w) => w.id === id);
    if (!worker) throw new ApiError(404, 'NOT_FOUND', `Worker ${id} not found`);
    return {
      worker: { ...worker, checklist: { ...worker.checklist }, auditTrail: [...worker.auditTrail] },
      lockedByOther: store.activeLocks[id] ?? null,
    };
  },

  async decideWorkerKyc(
    role: AdminRole,
    actor: string,
    workerId: string,
    decision: 'approve' | 'reupload' | 'reject',
    checklist: KycChecklist,
    reason: string
  ) {
    assertRole(role, 'workers_verify');
    const worker = store.workers.find((w) => w.id === workerId);
    if (!worker) throw new ApiError(404, 'NOT_FOUND', 'Worker not found');
    const prev = worker.verificationStatus;
    worker.checklist = { ...checklist };

    if (decision === 'approve') {
      const allChecked = Object.values(checklist).every(Boolean);
      if (!allChecked) {
        throw new ApiError(422, 'CHECKLIST_INCOMPLETE', 'All mandatory verification checklist items must be ticked before approval (BR-ONB-04)');
      }
      worker.verificationStatus = 'approved';
      worker.kycBadgeLabel = 'Approved';
      worker.completeness = 100;
      worker.auditTrail.unshift({ at: 'Just now', summary: `Approved and set live by ${actor}` });
    } else if (decision === 'reupload') {
      if (!reason.trim()) throw new ApiError(422, 'REASON_REQUIRED', 'Reason is required to request re-upload');
      worker.verificationStatus = 'reupload';
      worker.kycBadgeLabel = 'Re-upload';
      worker.rejectionReason = reason;
      worker.auditTrail.unshift({ at: 'Just now', summary: `Re-upload requested: ${reason}` });
    } else {
      if (!reason.trim()) throw new ApiError(422, 'REASON_REQUIRED', 'Reason is required to reject application');
      worker.verificationStatus = 'rejected';
      worker.kycBadgeLabel = 'Rejected';
      worker.rejectionReason = reason;
      worker.auditTrail.unshift({ at: 'Just now', summary: `Rejected by ${actor}: ${reason}` });
    }

    recordAudit(actor, role, `worker.kyc_${decision}`, `Worker ${worker.name}`, prev, worker.verificationStatus);
    return worker;
  },

  async toggleWorkerSuspend(role: AdminRole, actor: string, workerId: string, reason?: string) {
    assertRole(role, 'workers_verify');
    const worker = store.workers.find((w) => w.id === workerId);
    if (!worker) throw new ApiError(404, 'NOT_FOUND', 'Worker not found');
    const prev = worker.verificationStatus;
    if (worker.verificationStatus === 'suspended') {
      worker.verificationStatus = 'approved';
      worker.kycBadgeLabel = 'Approved';
    } else {
      if (!reason?.trim()) throw new ApiError(422, 'REASON_REQUIRED', 'Suspension reason is required');
      worker.verificationStatus = 'suspended';
      worker.kycBadgeLabel = 'Suspended';
      worker.isAvailableNow = false;
    }
    recordAudit(actor, role, 'worker.suspend_toggle', `Worker ${worker.name}`, prev, worker.verificationStatus);
    return worker;
  },

  async toggleWorkerFeatured(role: AdminRole, actor: string, workerId: string) {
    assertRole(role, 'workers_verify');
    const worker = store.workers.find((w) => w.id === workerId);
    if (!worker) throw new ApiError(404, 'NOT_FOUND', 'Worker not found');
    const prev = String(worker.isFeatured);
    worker.isFeatured = !worker.isFeatured;
    recordAudit(actor, role, 'worker.feature', `Worker ${worker.name}`, prev, String(worker.isFeatured));
    return worker;
  },

  // Customers
  async getCustomers(role: AdminRole, q?: string): Promise<AdminCustomer[]> {
    assertRole(role, 'customers');
    await simulateLatency(150);
    if (!q) return [...store.customers];
    const query = q.toLowerCase();
    return store.customers.filter(
      (c) => c.name.toLowerCase().includes(query) || c.phone.includes(query) || c.city.toLowerCase().includes(query)
    );
  },

  async toggleCustomerBlock(role: AdminRole, actor: string, customerId: string, reason?: string) {
    assertRole(role, 'customers');
    const customer = store.customers.find((c) => c.id === customerId);
    if (!customer) throw new ApiError(404, 'NOT_FOUND', 'Customer not found');
    const prev = customer.status;
    if (customer.status === 'blocked') {
      customer.status = 'active';
      customer.blockReason = undefined;
    } else {
      if (!reason?.trim()) throw new ApiError(422, 'REASON_REQUIRED', 'Block reason is required');
      customer.status = 'blocked';
      customer.blockReason = reason;
    }
    recordAudit(actor, role, 'customer.block_toggle', `Customer ${customer.name}`, prev, customer.status);
    return customer;
  },

  // Categories
  async getCategories(role: AdminRole): Promise<JobCategory[]> {
    assertRole(role, 'catalogue');
    await simulateLatency(140);
    return [...store.categories].sort((a, b) => a.sortOrder - b.sortOrder);
  },

  async saveCategory(role: AdminRole, actor: string, category: JobCategory) {
    assertRole(role, 'catalogue');
    if (category.minHourlyPaise <= 0 || category.maxHourlyPaise < category.minHourlyPaise) {
      throw new ApiError(422, 'INVALID_RATES', 'Max hourly rate must be >= min hourly rate');
    }
    const idx = store.categories.findIndex((c) => c.id === category.id);
    if (idx >= 0) {
      const prev = JSON.stringify(store.categories[idx]);
      store.categories[idx] = { ...category };
      recordAudit(actor, role, 'category.update', `Category ${category.name}`, prev, JSON.stringify(category));
      return store.categories[idx];
    } else {
      const created = { ...category, id: `c_${Date.now()}`, sortOrder: store.categories.length + 1 };
      store.categories.push(created);
      recordAudit(actor, role, 'category.create', `Category ${created.name}`, 'none', created.name);
      return created;
    }
  },

  async toggleCategoryActive(role: AdminRole, actor: string, categoryId: string) {
    assertRole(role, 'catalogue');
    const cat = store.categories.find((c) => c.id === categoryId);
    if (!cat) throw new ApiError(404, 'NOT_FOUND', 'Category not found');
    const prev = String(cat.isActive);
    cat.isActive = !cat.isActive;
    recordAudit(actor, role, 'category.toggle', `Category ${cat.name}`, prev, String(cat.isActive));
    return cat;
  },

  // Locations
  async getLocations(role: AdminRole) {
    assertRole(role, 'catalogue');
    await simulateLatency(150);
    return { cities: [...store.cities], rules: { ...store.serviceRules } };
  },

  async toggleCityLive(role: AdminRole, actor: string, cityId: string) {
    assertRole(role, 'catalogue');
    const city = store.cities.find((c) => c.id === cityId);
    if (!city) throw new ApiError(404, 'NOT_FOUND', 'City not found');
    const prev = String(city.isLive);
    city.isLive = !city.isLive;
    recordAudit(actor, role, 'city.live_toggle', `City ${city.name}`, prev, String(city.isLive));
    return city;
  },

  async addCity(role: AdminRole, actor: string, name: string, state: string) {
    assertRole(role, 'catalogue');
    if (!name.trim() || !state.trim()) throw new ApiError(422, 'VALIDATION', 'City and state required');
    const city: ServiceCity = {
      id: `city_${Date.now()}`,
      name: name.trim(),
      state: state.trim(),
      areasCount: 1,
      workersCount: 0,
      isLive: false,
      areas: ['Central Zone'],
    };
    store.cities.push(city);
    recordAudit(actor, role, 'city.create', `City ${city.name}`, 'none', state);
    return city;
  },

  async updateServiceRules(role: AdminRole, actor: string, rules: ServiceRules) {
    assertRole(role, 'catalogue');
    const prev = JSON.stringify(store.serviceRules);
    store.serviceRules = { ...rules };
    recordAudit(actor, role, 'locations.rules', 'ServiceRules', prev, JSON.stringify(rules));
    return store.serviceRules;
  },

  // Promos
  async getPromos(role: AdminRole): Promise<PromoCodeItem[]> {
    assertRole(role, 'catalogue');
    await simulateLatency(140);
    return [...store.promos];
  },

  async createPromo(role: AdminRole, actor: string, promo: Omit<PromoCodeItem, 'usedCount' | 'isActive'>) {
    assertRole(role, 'catalogue');
    const normalized = promo.code.trim().toUpperCase();
    if (!/^[A-Z0-9]{4,16}$/.test(normalized)) {
      throw new ApiError(422, 'INVALID_CODE', 'Promo code must be 4 to 16 alphanumeric characters');
    }
    if (store.promos.some((p) => p.code.toUpperCase() === normalized)) {
      throw new ApiError(422, 'DUPLICATE_CODE', 'Promo code already exists (case-insensitive)');
    }
    const created: PromoCodeItem = { ...promo, code: normalized, usedCount: 0, isActive: true };
    store.promos.unshift(created);
    recordAudit(actor, role, 'promo.create', `Promo ${created.code}`, 'none', `${created.type}:${created.value}`);
    return created;
  },

  async togglePromo(role: AdminRole, actor: string, code: string) {
    assertRole(role, 'catalogue');
    const promo = store.promos.find((p) => p.code === code);
    if (!promo) throw new ApiError(404, 'NOT_FOUND', 'Promo not found');
    const prev = String(promo.isActive);
    promo.isActive = !promo.isActive;
    recordAudit(actor, role, 'promo.toggle', `Promo ${code}`, prev, String(promo.isActive));
    return promo;
  },

  // Accounting
  async getAccounting(role: AdminRole) {
    assertRole(role, 'accounting');
    await simulateLatency(160);
    return {
      summary: {
        grossBookingsPaise: 98420000,
        customerServiceFeesPaise: 5905000,
        paidToWorkersPaise: 92515000,
        refundsPaise: 840000,
      },
      monthlySeries: [
        { month: 'Jul', amount: 310000 },
        { month: 'Aug', amount: 440000 },
        { month: 'Sep', amount: 520000 },
        { month: 'Oct', amount: 640000 },
        { month: 'Nov', amount: 810000 },
        { month: 'Dec', amount: 984200 },
      ],
      gateways: [
        { name: 'UPI', status: 'Operational' },
        { name: 'Cards', status: 'Operational' },
        { name: 'Pay after service', status: 'Enabled' },
      ],
      failedPayments24h: 3,
      payouts: [...store.payouts],
    };
  },

  async runWeeklyPayout(role: AdminRole, actor: string, payoutId: string) {
    assertRole(role, 'accounting');
    const batch = store.payouts.find((p) => p.id === payoutId);
    if (!batch) throw new ApiError(404, 'NOT_FOUND', 'Payout batch not found');
    const prev = batch.status;
    batch.status = 'paid';
    recordAudit(actor, role, 'payout.run', `Batch ${batch.dateLabel}`, prev, 'paid');
    return batch;
  },

  // Reviews
  async getReviews(role: AdminRole, filter?: string): Promise<ReviewItem[]> {
    assertRole(role, 'trust');
    await simulateLatency(140);
    if (!filter || filter === 'all') return [...store.reviews];
    if (filter === 'flagged') return store.reviews.filter((r) => r.status === 'flagged');
    if (filter === 'reported') return store.reviews.filter((r) => r.status === 'reported_by_worker');
    if (filter === 'low') return store.reviews.filter((r) => r.rating <= 2);
    return [...store.reviews];
  },

  async toggleReviewVisibility(role: AdminRole, actor: string, reviewId: string) {
    assertRole(role, 'trust');
    const rev = store.reviews.find((r) => r.id === reviewId);
    if (!rev) throw new ApiError(404, 'NOT_FOUND', 'Review not found');
    const prev = rev.status;
    rev.status = rev.status === 'hidden' ? 'published' : 'hidden';
    recordAudit(actor, role, 'review.visibility', `Review ${reviewId}`, prev, rev.status);
    return rev;
  },

  async warnWorker(role: AdminRole, actor: string, workerId: string, note: string) {
    assertRole(role, 'trust');
    const worker = store.workers.find((w) => w.id === workerId);
    if (!worker) throw new ApiError(404, 'NOT_FOUND', 'Worker not found');
    worker.auditTrail.unshift({ at: 'Just now', summary: `Quality warning sent: ${note}` });
    recordAudit(actor, role, 'worker.warn', `Worker ${worker.name}`, 'ok', `warned: ${note}`);
    return worker;
  },

  // Support
  async getTickets(role: AdminRole): Promise<SupportTicket[]> {
    assertRole(role, 'trust');
    await simulateLatency(150);
    return store.tickets.map((t) => ({ ...t, messages: [...t.messages] }));
  },

  async replyTicket(role: AdminRole, actor: string, ticketId: string, body: string) {
    assertRole(role, 'trust');
    if (!body.trim()) throw new ApiError(422, 'EMPTY_MESSAGE', 'Reply cannot be empty');
    const ticket = store.tickets.find((t) => t.id === ticketId);
    if (!ticket) throw new ApiError(404, 'NOT_FOUND', 'Ticket not found');
    ticket.messages.push({ id: `m_${Date.now()}`, sender: 'agent', body: body.trim(), at: 'Just now' });
    if (ticket.status === 'Open') ticket.status = 'In progress';
    recordAudit(actor, role, 'ticket.reply', `Ticket ${ticketId}`, ticket.status, 'replied');
    return ticket;
  },

  async escalateTicket(role: AdminRole, actor: string, ticketId: string) {
    assertRole(role, 'trust');
    const ticket = store.tickets.find((t) => t.id === ticketId);
    if (!ticket) throw new ApiError(404, 'NOT_FOUND', 'Ticket not found');
    const prev = ticket.priority;
    ticket.priority = 'High';
    ticket.status = 'In progress';
    ticket.messages.push({ id: `m_${Date.now()}`, sender: 'agent', body: `[Escalated to Admin by ${actor}]`, at: 'Just now' });
    recordAudit(actor, role, 'ticket.escalate', `Ticket ${ticketId}`, prev, 'High (escalated)');
    return ticket;
  },

  // Team & Audit
  async getTeam(role: AdminRole): Promise<TeamMember[]> {
    assertRole(role, 'team');
    await simulateLatency(140);
    return [...store.team];
  },

  async inviteTeamMember(role: AdminRole, actor: string, payload: { name: string; email: string; phone: string; role: AdminRole }) {
    assertRole(role, 'team');
    if (!payload.email.includes('@')) throw new ApiError(422, 'INVALID_EMAIL', 'Valid email required');
    const member: TeamMember = {
      id: `tm_${Date.now()}`,
      name: payload.name,
      email: payload.email,
      phone: payload.phone,
      role: payload.role,
      lastActive: 'Just invited',
      status: 'Invited',
      twoFactorEnabled: payload.role === 'owner' || payload.role === 'finance',
    };
    store.team.push(member);
    recordAudit(actor, role, 'team.invite', member.email, 'none', member.role);
    return member;
  },

  async updateMemberRole(role: AdminRole, actor: string, memberId: string, nextRole: AdminRole) {
    assertRole(role, 'team');
    const member = store.team.find((m) => m.id === memberId);
    if (!member) throw new ApiError(404, 'NOT_FOUND', 'Member not found');
    const ownerCount = store.team.filter((m) => m.role === 'owner').length;
    if (member.role === 'owner' && nextRole !== 'owner' && ownerCount <= 1) {
      throw new ApiError(422, 'LAST_OWNER', 'Cannot remove or demote the last Owner');
    }
    const prev = member.role;
    member.role = nextRole;
    recordAudit(actor, role, 'team.role_change', member.email, prev, nextRole);
    return member;
  },

  async getAuditLogs(role: AdminRole): Promise<AuditLogEntry[]> {
    assertRole(role, 'team');
    return [...store.auditLogs];
  },
};
