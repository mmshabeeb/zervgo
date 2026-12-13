import { HttpStatus, Injectable } from '@nestjs/common';
import crypto from 'crypto';
import { BusinessRuleException } from '../../common/errors';
import { computeBayesianRating, computeBookingPrice, haversineKm, sha256 } from '../../common/validation';
import { StoreService } from '../../database/store.service';
import { OrderEntity, OrderStatus } from '../../database/types';
import { RealtimeGateway } from '../realtime/realtime.gateway';

@Injectable()
export class OrdersService {
  constructor(
    private readonly store: StoreService,
    private readonly realtime: RealtimeGateway
  ) {}

  createDraft(
    customerId: string,
    body: {
      partner_id: string;
      category_id: string;
      mode: 'hourly' | 'half_day' | 'single_day' | 'multi_day' | 'weekly' | 'fixed' | 'per_sqft' | 'per_work';
      date: string;
      start_time: string;
      hours?: number;
      days_count?: number;
      quoted_amount_paise?: number;
      notes?: string;
    }
  ) {
    const partner = this.store.partners.get(body.partner_id);
    if (!partner || partner.verification_status !== 'approved') {
      throw new BusinessRuleException('PARTNER_UNAVAILABLE', 'Partner not available for booking', HttpStatus.UNPROCESSABLE_ENTITY);
    }
    const rates = partner.pricing[body.category_id] ?? Object.values(partner.pricing)[0];
    if (!rates) {
      throw new BusinessRuleException('NO_PRICING', 'Partner has not configured pricing for category', HttpStatus.UNPROCESSABLE_ENTITY);
    }

    const price = computeBookingPrice({
      mode: body.mode,
      hours: body.hours,
      daysCount: body.days_count,
      quotedAmountPaise: body.quoted_amount_paise,
      rates,
    });

    const draft = {
      id: `d_${crypto.randomBytes(4).toString('hex')}`,
      customer_id: customerId,
      partner_id: body.partner_id,
      category_id: body.category_id,
      mode: body.mode,
      date: body.date,
      start_time: body.start_time,
      hours: body.hours ?? (body.mode === 'half_day' ? 4 : 8),
      days_count: body.days_count ?? 1,
      notes: body.notes ?? '',
      price,
      slot_valid_until: new Date(Date.now() + 10 * 60_000).toISOString(),
    };
    this.store.drafts.set(draft.id, draft);
    return { draft_id: draft.id, price: draft.price, slot_valid_until: draft.slot_valid_until };
  }

  validatePromo(codeRaw: string, subtotalPaise: number) {
    const code = codeRaw.trim().toUpperCase();
    const promo = this.store.promos.get(code);
    if (!promo || !promo.is_active) {
      throw new BusinessRuleException('INVALID_PROMO', 'Promo code is invalid or inactive', HttpStatus.UNPROCESSABLE_ENTITY);
    }
    if (new Date(promo.valid_until).getTime() < Date.now()) {
      throw new BusinessRuleException('PROMO_EXPIRED', 'Promo code has expired (BR-PRICE-02)', HttpStatus.UNPROCESSABLE_ENTITY);
    }
    if (promo.used_count >= promo.usage_limit) {
      throw new BusinessRuleException('PROMO_LIMIT', 'Promo usage limit reached', HttpStatus.UNPROCESSABLE_ENTITY);
    }
    if (subtotalPaise < promo.min_order) {
      throw new BusinessRuleException('MIN_ORDER_NOT_MET', `Minimum order is ${promo.min_order} paise`, HttpStatus.UNPROCESSABLE_ENTITY);
    }
    const discount =
      promo.type === 'flat'
        ? promo.value
        : Math.min(promo.max_cap ?? Number.MAX_SAFE_INTEGER, Math.round((subtotalPaise * promo.value) / 100));
    return { valid: true, code: promo.code, discount_paise: discount };
  }

  createOrder(
    customerId: string,
    idempotencyKey: string | undefined,
    body: { draft_id: string; address_id: string; promo_code?: string; payment_method: 'upi' | 'card' | 'pay_after_service' }
  ) {
    if (!idempotencyKey) {
      throw new BusinessRuleException('IDEMPOTENCY_REQUIRED', 'Idempotency-Key header is required', HttpStatus.BAD_REQUEST);
    }
    const existing = this.store.idempotencyKeys.get(idempotencyKey);
    if (existing) return { order: existing };

    const draft = this.store.drafts.get(body.draft_id);
    if (!draft || draft.customer_id !== customerId) {
      throw new BusinessRuleException('DRAFT_NOT_FOUND', 'Booking draft not found', HttpStatus.NOT_FOUND);
    }
    const addr = this.store.addresses.get(body.address_id);
    if (!addr) throw new BusinessRuleException('ADDRESS_NOT_FOUND', 'Address not found', HttpStatus.NOT_FOUND);

    const partner = this.store.partners.get(draft.partner_id);
    if (partner?.service_area) {
      const dist = haversineKm(addr.lat, addr.lng, partner.service_area.lat, partner.service_area.lng);
      if (dist > partner.service_area.radius_km) {
        throw new BusinessRuleException('OUTSIDE_SERVICE_AREA', 'Outside service area', HttpStatus.UNPROCESSABLE_ENTITY);
      }
    }

    let promoDiscount = 0;
    let appliedCode: string | undefined;
    if (body.promo_code) {
      const promoRes = this.validatePromo(body.promo_code, draft.price.subtotal);
      promoDiscount = promoRes.discount_paise;
      appliedCode = promoRes.code;
    }

    const total = Math.max(0, draft.price.subtotal - promoDiscount);
    const nextNum = 2850 + this.store.orders.size;
    const orderId = `ZG${nextNum}`;
    const isPayLater = body.payment_method === 'pay_after_service';
    const initialStatus: OrderStatus = isPayLater ? 'requested' : 'payment_pending';

    const order: OrderEntity = {
      id: orderId,
      customer_id: customerId,
      partner_id: draft.partner_id,
      category_id: draft.category_id,
      mode: draft.mode,
      start_at: `${draft.date}T${draft.start_time}:00Z`,
      hours: draft.hours,
      address_snapshot: {
        id: addr.id,
        label: addr.label,
        address: `${addr.flat}, ${addr.street}, ${addr.area}, ${addr.city} ${addr.pincode}`,
        lat: addr.lat,
        lng: addr.lng,
        city: addr.city,
      },
      price: { subtotal: draft.price.subtotal, promo: promoDiscount, total },
      promo_code: appliedCode,
      payment_method: body.payment_method,
      payment_status: 'pending',
      gateway_intent_id: isPayLater ? undefined : `pay_${crypto.randomBytes(4).toString('hex')}`,
      status: initialStatus,
      stage: 0,
      otp_attempts: 0,
      events: [],
      created_at: new Date().toISOString(),
    };

    this.store.orders.set(order.id, order);
    this.store.idempotencyKeys.set(idempotencyKey, order);

    if (isPayLater && order.partner_id) {
      this.realtime.emitPartnerRequest(order.partner_id, { order_id: order.id, timer_seconds: 150 });
    }

    return {
      order: {
        id: order.id,
        status: order.status,
        stage: order.stage,
        partner: { id: partner?.user_id, name: partner?.display_name },
        price: order.price,
        payment: order.gateway_intent_id
          ? { gateway: 'razorpay', intent_id: order.gateway_intent_id, amount: order.price.total }
          : null,
      },
    };
  }

  handlePaymentWebhook(webhookId: string, orderId: string, event: 'payment.captured' | 'payment.failed') {
    if (this.store.processedWebhooks.has(webhookId)) {
      return { idempotent: true };
    }
    this.store.processedWebhooks.add(webhookId);
    const order = this.store.orders.get(orderId);
    if (!order) throw new BusinessRuleException('NOT_FOUND', 'Order not found', HttpStatus.NOT_FOUND);

    if (event === 'payment.captured' && order.status === 'payment_pending') {
      order.payment_status = 'paid';
      order.status = 'requested';
      if (order.partner_id) {
        this.realtime.emitPartnerRequest(order.partner_id, { order_id: order.id, timer_seconds: 150 });
      }
    }
    return { ok: true, status: order.status };
  }

  getCustomerOrder(customerId: string, orderId: string) {
    const order = this.store.orders.get(orderId);
    if (!order || order.customer_id !== customerId) {
      throw new BusinessRuleException('NOT_FOUND', 'Order not found', HttpStatus.NOT_FOUND);
    }
    // BR-OTP-01: Service OTP shown to customer only from stage >= 3
    return {
      ...order,
      otp_hash: undefined,
      otp_plain_dev: undefined,
      service_otp: order.stage >= 3 ? order.otp_plain_dev ?? null : null,
      actions: ['cancel', 'call', 'chat'],
    };
  }

  acceptRequest(partnerId: string, orderId: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.partner_id !== partnerId) {
      throw new BusinessRuleException('FORBIDDEN', 'Not assigned to this partner', HttpStatus.FORBIDDEN);
    }
    if (order.status !== 'requested') {
      throw new BusinessRuleException('INVALID_STATE', `Cannot accept order in state ${order.status}`, HttpStatus.CONFLICT);
    }
    const partner = this.store.partners.get(partnerId);
    if (!partner || !partner.is_available || partner.verification_status !== 'approved') {
      throw new BusinessRuleException('PARTNER_OFFLINE', 'Partner must be online and approved to accept', HttpStatus.CONFLICT);
    }

    order.status = 'confirmed';
    order.stage = 1;
    order.events.push({ stage: 1, status: 'confirmed', at: new Date().toISOString(), actor: 'partner' });

    const convId = `conv_${order.id}`;
    this.store.conversations.set(convId, {
      id: convId,
      order_id: order.id,
      participants: [order.customer_id, partnerId],
      read_only: false,
      messages: [],
    });

    this.realtime.emitOrderStage(order.id, order.customer_id, partnerId, { stage: 1, status: 'confirmed' });
    return order;
  }

  declineRequest(partnerId: string, orderId: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.partner_id !== partnerId || order.status !== 'requested') {
      throw new BusinessRuleException('INVALID_STATE', 'Cannot decline order', HttpStatus.CONFLICT);
    }
    order.status = 'declined';
    if (order.payment_status === 'paid') {
      order.payment_status = 'refunded';
    }
    return order;
  }

  startTrip(partnerId: string, orderId: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.partner_id !== partnerId || order.status !== 'confirmed') {
      throw new BusinessRuleException('INVALID_STATE', 'Order must be confirmed before starting trip', HttpStatus.CONFLICT);
    }
    // BR-OTP-01: Generate 4-digit Service OTP on trip start, store hashed
    const otp = process.env.NODE_ENV === 'production'
      ? String(Math.floor(1000 + Math.random() * 9000))
      : '4827';
    order.otp_hash = sha256(otp);
    order.otp_plain_dev = otp;
    order.status = 'on_the_way';
    order.stage = 2;
    order.partner_location = { lat: order.address_snapshot.lat, lng: order.address_snapshot.lng, eta_min: 12 };
    order.events.push({ stage: 2, status: 'on_the_way', at: new Date().toISOString(), actor: 'partner' });

    this.realtime.emitOrderStage(order.id, order.customer_id, partnerId, { stage: 2, status: 'on_the_way' });
    return { id: order.id, status: order.status, stage: order.stage };
  }

  arrive(partnerId: string, orderId: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.partner_id !== partnerId || order.status !== 'on_the_way') {
      throw new BusinessRuleException('INVALID_STATE', 'Order must be on_the_way', HttpStatus.CONFLICT);
    }
    // BR-ORD-03: only one active order (arrived or in_progress) per partner at a time
    const hasOtherActive = Array.from(this.store.orders.values()).some(
      (o) => o.id !== orderId && o.partner_id === partnerId && (o.status === 'arrived' || o.status === 'in_progress')
    );
    if (hasOtherActive) {
      throw new BusinessRuleException('ACTIVE_JOB_EXISTS', 'Only one active order allowed per partner (BR-ORD-03)', HttpStatus.CONFLICT);
    }

    order.status = 'arrived';
    order.stage = 3;
    order.events.push({ stage: 3, status: 'arrived', at: new Date().toISOString(), actor: 'partner' });
    this.realtime.emitOrderStage(order.id, order.customer_id, partnerId, { stage: 3, status: 'arrived' });
    return { id: order.id, status: order.status, stage: order.stage };
  }

  verifyServiceOtp(partnerId: string, orderId: string, otp: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.partner_id !== partnerId || order.status !== 'arrived') {
      throw new BusinessRuleException('INVALID_STATE', 'Order must be arrived to verify Service OTP', HttpStatus.CONFLICT);
    }
    if (order.otp_locked_until && order.otp_locked_until > Date.now()) {
      throw new BusinessRuleException('SERVICE_OTP_LOCKED', 'Entry locked for 10 minutes after 5 wrong attempts (BR-OTP-03)', HttpStatus.TOO_MANY_REQUESTS);
    }

    if (sha256(otp.trim()) !== order.otp_hash) {
      order.otp_attempts += 1;
      if (order.otp_attempts >= 5) {
        order.otp_locked_until = Date.now() + 10 * 60_000;
      }
      throw new BusinessRuleException('INVALID_SERVICE_OTP', 'Incorrect Service OTP', HttpStatus.BAD_REQUEST, {
        attempts: order.otp_attempts,
        locked: order.otp_attempts >= 5,
      });
    }

    order.otp_attempts = 0;
    order.status = 'in_progress';
    order.stage = 4;
    order.events.push({ stage: 4, status: 'in_progress', at: new Date().toISOString(), actor: 'partner' });
    this.realtime.emitOrderStage(order.id, order.customer_id, partnerId, { stage: 4, status: 'in_progress' });
    return { id: order.id, status: order.status, stage: order.stage };
  }

  completeJob(partnerId: string, orderId: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.partner_id !== partnerId || order.status !== 'in_progress') {
      throw new BusinessRuleException('INVALID_STATE', 'Order must be in_progress to complete', HttpStatus.CONFLICT);
    }
    order.status = 'invoiced';
    order.stage = 6;
    order.events.push({ stage: 5, status: 'completed', at: new Date().toISOString(), actor: 'partner' });
    order.events.push({ stage: 6, status: 'invoiced', at: new Date().toISOString(), actor: 'system' });
    this.realtime.emitOrderStage(order.id, order.customer_id, partnerId, { stage: 6, status: 'invoiced' });
    return { id: order.id, status: order.status, stage: order.stage };
  }

  cancelByCustomer(customerId: string, orderId: string, reason: string) {
    const order = this.getOrderOrThrow(orderId);
    if (order.customer_id !== customerId) {
      throw new BusinessRuleException('FORBIDDEN', 'Order does not belong to customer', HttpStatus.FORBIDDEN);
    }
    if (order.status === 'completed' || order.status === 'invoiced' || order.status === 'cancelled') {
      throw new BusinessRuleException('INVALID_STATE', 'Cannot cancel completed or already cancelled order', HttpStatus.CONFLICT);
    }
    const afterTripStarted = order.status === 'on_the_way' || order.status === 'arrived';
    // BR-CAN-01 / BR-CAN-02: 20% fee to partner after trip start; rest refunded
    const partnerFee = afterTripStarted ? Math.round(order.price.total * 0.2) : 0;
    const refundAmount = order.price.total - partnerFee;
    order.status = 'cancelled';
    order.payment_status = 'refunded';
    order.events.push({
      stage: order.stage,
      status: 'cancelled',
      at: new Date().toISOString(),
      actor: 'customer',
      meta: { reason, partner_fee: partnerFee, refund_amount: refundAmount },
    });
    return { status: 'cancelled', partner_fee_paise: partnerFee, refund_paise: refundAmount };
  }

  createReview(customerId: string, orderId: string, body: { rating: number; text?: string; photos?: string[] }) {
    const order = this.getOrderOrThrow(orderId);
    if (order.customer_id !== customerId) {
      throw new BusinessRuleException('FORBIDDEN', 'Order does not belong to customer', HttpStatus.FORBIDDEN);
    }
    if (order.status !== 'completed' && order.status !== 'invoiced') {
      throw new BusinessRuleException('INVALID_STATE', 'Only completed/invoiced orders can be reviewed (BR-REV-01)', HttpStatus.CONFLICT);
    }
    const existing = Array.from(this.store.reviews.values()).find((r) => r.order_id === orderId);
    if (existing) {
      throw new BusinessRuleException('ALREADY_REVIEWED', 'Order already reviewed', HttpStatus.CONFLICT);
    }
    const customer = this.store.users.get(customerId);
    const review = {
      id: `rev_${crypto.randomBytes(4).toString('hex')}`,
      order_id: orderId,
      customer_id: customerId,
      customer_name: customer?.name ?? 'Customer',
      partner_id: order.partner_id!,
      rating: Math.min(5, Math.max(1, body.rating)),
      text: (body.text ?? '').slice(0, 500),
      photos: body.photos ?? [],
      status: 'published' as const,
      reported_by_partner: false,
      created_at: new Date().toISOString(),
    };
    this.store.reviews.set(review.id, review);
    this.recomputePartnerRating(order.partner_id!);
    return review;
  }

  recomputePartnerRating(partnerId: string) {
    const partner = this.store.partners.get(partnerId);
    if (!partner) return;
    const published = Array.from(this.store.reviews.values()).filter(
      (r) => r.partner_id === partnerId && r.status !== 'hidden'
    );
    const sum = published.reduce((acc, r) => acc + r.rating, 0);
    partner.rating_count = published.length;
    partner.sum_of_ratings = sum;
    partner.rating_avg = computeBayesianRating(sum, published.length);
  }

  private getOrderOrThrow(id: string): OrderEntity {
    const o = this.store.orders.get(id);
    if (!o) throw new BusinessRuleException('NOT_FOUND', `Order ${id} not found`, HttpStatus.NOT_FOUND);
    return o;
  }
}
