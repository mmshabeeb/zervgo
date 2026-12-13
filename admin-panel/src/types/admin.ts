export type AdminRole = 'owner' | 'admin' | 'support' | 'finance';

export type OrderStatus =
  | 'payment_pending'
  | 'requested'
  | 'confirmed'
  | 'on_the_way'
  | 'arrived'
  | 'in_progress'
  | 'completed'
  | 'invoiced'
  | 'declined'
  | 'expired'
  | 'cancelled';

export type WorkerVerificationStatus =
  | 'draft'
  | 'submitted'
  | 'in_review'
  | 'approved'
  | 'reupload'
  | 'rejected'
  | 'suspended';

export interface OrderStageEvent {
  stage: number;
  title: string;
  subtitle: string;
  at?: string;
  state: 'done' | 'current' | 'pending';
}

export interface AdminOrder {
  id: string;
  customerId: string;
  customerName: string;
  customerPhone: string;
  customerTotalOrders: number;
  workerId: string | null;
  workerName: string | null;
  workerCategoryLabel?: string;
  workerRating?: number;
  workerVerified?: boolean;
  categoryId: string;
  serviceName: string;
  scheduleLabel: string;
  durationLabel: string;
  status: OrderStatus;
  uiBucket: 'pending_assignment' | 'in_progress' | 'completed' | 'cancelled';
  stage: number;
  city: string;
  address: string;
  notes: string;
  units: number;
  unitRatePaise: number;
  subtotalPaise: number;
  promoCode?: string;
  promoDiscountPaise: number;
  totalPaise: number;
  paymentMethod: 'upi' | 'card' | 'pay_after_service';
  paymentStatus: 'paid' | 'pending' | 'refunded';
  otpVerified: boolean;
  events: OrderStageEvent[];
  createdAt: string;
}

export interface KycChecklist {
  aadhaarReadable: boolean;
  nameMatches: boolean;
  photoMatches: boolean;
  backgroundClear: boolean;
  bankVerified: boolean;
}

export interface AdminWorker {
  id: string;
  name: string;
  phone: string;
  categories: string[];
  primarySkill: string;
  city: string;
  area: string;
  radiusKm: number;
  rating: number | null;
  jobsCompleted: number;
  experienceYears: number;
  completeness: number;
  verificationStatus: WorkerVerificationStatus;
  kycBadgeLabel: 'Approved' | 'Pending' | 'Incomplete' | 'Rejected' | 'Suspended' | 'Re-upload';
  isFeatured: boolean;
  isAvailableNow: boolean;
  hourlyPaise: number;
  halfDayPaise: number;
  dailyPaise: number;
  weeklyPaise: number;
  contractTypes: ('fixed' | 'per_hour' | 'per_sqft' | 'per_work')[];
  workingDays: string;
  preferences: string[];
  aadhaarLast4: string;
  appliedLabel: string;
  backgroundCheckResult: 'clear' | 'consider' | 'pending';
  checklist: KycChecklist;
  rejectionReason?: string;
  auditTrail: { at: string; summary: string }[];
}

export interface AdminCustomer {
  id: string;
  name: string;
  phone: string;
  email?: string;
  city: string;
  ordersCount: number;
  totalSpentPaise: number;
  joinedLabel: string;
  status: 'active' | 'blocked';
  blockReason?: string;
  addresses: string[];
  notes: string;
}

export interface JobCategory {
  id: string;
  name: string;
  icon: string;
  description: string;
  workersCount: number;
  minHourlyPaise: number;
  maxHourlyPaise: number;
  contractTypesAllowed: ('fixed' | 'per_hour' | 'per_sqft' | 'per_work')[];
  requiredDocuments: string[];
  isActive: boolean;
  sortOrder: number;
}

export interface ServiceCity {
  id: string;
  name: string;
  state: string;
  areasCount: number;
  workersCount: number;
  isLive: boolean;
  areas: string[];
}

export interface ServiceRules {
  maxTravelRadiusKm: number;
  autoAssignNearest: boolean;
}

export interface PromoCodeItem {
  code: string;
  type: 'flat' | 'percent';
  value: number;
  maxCapPaise?: number;
  appliesTo: string;
  minOrderPaise: number;
  validUntil: string;
  usedCount: number;
  usageLimit: number;
  isActive: boolean;
}

export interface PayoutBatch {
  id: string;
  dateLabel: string;
  workersCount: number;
  amountPaise: number;
  status: 'scheduled' | 'processing' | 'paid' | 'failed';
}

export interface ReviewItem {
  id: string;
  orderId: string;
  customerName: string;
  workerId: string;
  workerName: string;
  rating: number;
  text: string;
  status: 'published' | 'flagged' | 'reported_by_worker' | 'hidden';
  createdAt: string;
}

export interface SupportMessage {
  id: string;
  sender: 'requester' | 'agent';
  body: string;
  at: string;
}

export interface SupportTicket {
  id: string;
  orderId?: string;
  requesterName: string;
  requesterType: 'Customer' | 'Worker';
  subject: string;
  priority: 'High' | 'Medium' | 'Low';
  status: 'Open' | 'In progress' | 'Resolved';
  slaRemainingLabel: string;
  messages: SupportMessage[];
}

export interface TeamMember {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: AdminRole;
  lastActive: string;
  status: 'Active' | 'Invited' | 'Disabled';
  twoFactorEnabled: boolean;
}

export interface AuditLogEntry {
  id: string;
  actor: string;
  actorRole: AdminRole;
  action: string;
  entity: string;
  before: string;
  after: string;
  at: string;
}
